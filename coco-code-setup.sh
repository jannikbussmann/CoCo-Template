#!/usr/bin/env bash
set -euo pipefail

# CoCo AI Sandbox Setup – macOS (optionaler Zusatz zu setup.sh)
# Richtet die "coco-code"-Shell-Funktion ein: startet opencode in einem
# gehärteten Docker-Container, der nur den jeweils aktuellen Ordner anfassen
# kann, nicht den Rest des Rechners.
#
# Der SAIA-Key wird bewusst NICHT aus der global exportierten Shell-Variable
# genommen (die ist für den normalen, ungesandboxten "opencode"-Aufruf da),
# sondern in einer eigenen chmod-600-Datei gespeichert. Sonst würde jedes
# andere Programm in derselben Terminal-Session den Key genauso leicht lesen
# können wie der gesandboxte Container – das würde den Zweck der Sandbox
# untergraben.
#
# Voraussetzung: Docker ist installiert UND das Image "opencode-sandbox"
# existiert bereits lokal. Dieses Skript baut das Image NICHT selbst (kein
# Dockerfile im Template enthalten) – es muss vorher auf andere Weise gebaut
# oder geladen worden sein.
#
# Aufruf: ./coco-code-setup.sh

MARKER_BEGIN="# >>> coCo AI (sandbox) >>>"
MARKER_END="# <<< coCo AI (sandbox) <<<"
IMAGE="opencode-sandbox"
KEY_BOOKING_URL="https://kisski.gwdg.de/en/leistungen/2-02-llm-service"

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  [OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  [!]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m  [x]\033[0m %s\n' "$*" >&2; }

cd "$(dirname "$0")"

say "CoCo AI Sandbox Setup (coco-code)"

if ! command -v docker >/dev/null 2>&1; then
  err "Docker wurde nicht gefunden. Bitte zuerst Docker Desktop installieren:"
  echo "  https://www.docker.com/products/docker-desktop/"
  exit 1
fi
ok "Docker gefunden"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  err "Docker-Image '$IMAGE' existiert nicht lokal."
  cat <<EOF
Dieses Skript baut das Image nicht selbst (kein Dockerfile im Template
enthalten). Das Image muss vorher auf anderem Weg gebaut oder geladen
werden, bevor coco-code funktioniert.
EOF
  exit 1
fi
ok "Docker-Image '$IMAGE' vorhanden"

CONFIG_DIR="$HOME/.config/coco-code"
(umask 077; mkdir -p "$CONFIG_DIR")
cp "opencode.json" "$CONFIG_DIR/opencode.json"
ok "SAIA-Konfiguration nach $CONFIG_DIR/opencode.json kopiert"

# --- Key: eigene Datei, unabhängig von der global exportierten Shell-Variable ---
KEY_FILE="$CONFIG_DIR/key"
sanitize_key() {
  local k
  k="$(printf '%s' "$1" | tr -d '[:space:]')"
  case "$k" in
    *[!A-Za-z0-9._-]*) return 1 ;;
  esac
  printf '%s' "$k"
}

if [ -f "$KEY_FILE" ]; then
  ok "Key bereits in $KEY_FILE gespeichert"
else
  KEY="${SAIA_API_KEY:-}"
  if [ -z "$KEY" ]; then
    echo
    say "SAIA API Key wird benötigt (für die Sandbox, unabhängig vom normalen Setup)."
    echo "  Key beantragen unter: $KEY_BOOKING_URL"
    RAW_KEY=""
    read -r -s -p "  Key hier einfügen: " RAW_KEY || true
    echo
    KEY="$(sanitize_key "$RAW_KEY")" || {
      err "Der Key enthält unerwartete Zeichen."
      exit 1
    }
  fi
  if [ -z "$KEY" ]; then
    err "Kein Key verfügbar. Bitte ./coco-code-setup.sh erneut ausführen."
    exit 1
  fi
  (umask 077; printf '%s' "$KEY" > "$KEY_FILE")
  chmod 600 "$KEY_FILE"
  ok "Key gespeichert in $KEY_FILE (chmod 600, nur für die Sandbox)"
fi

profile_file() {
  case "${SHELL:-/bin/zsh}" in
    *zsh) echo "$HOME/.zshrc" ;;
    *)    echo "$HOME/.bash_profile" ;; # macOS liest .bash_profile in Login-Shells, nicht .bashrc
  esac
}
RC_FILE="$(profile_file)"

FUNCTION_BLOCK='# Sandboxed opencode (CoCo AI / SAIA) - agent can only touch $PWD
# Key comes from ~/.config/coco-code/key (chmod 600), NOT from the ambient
# shell environment - so using coco-code does not require exporting the SAIA
# key into every terminal session. ~/.config/coco-code/opencode.json is
# mounted at the containers global config path so the SAIA provider is
# available regardless of $PWD. Hardened container: no extra caps/privileges,
# capped process/memory/CPU, read-only root filesystem (tmpfs for /tmp).
# Managed by coco-code-setup.sh / coco-code-uninstall.sh - do not edit by hand.
coco-code() {
  (
    export SAIA_API_KEY="${SAIA_API_KEY:-}"
    if [ -f "$HOME/.config/coco-code/key" ]; then
      export SAIA_API_KEY="$(cat "$HOME/.config/coco-code/key")"
    fi
    docker run -it --rm \
      --user "$(id -u):$(id -g)" \
      --cap-drop=ALL \
      --security-opt no-new-privileges:true \
      --pids-limit 256 \
      --memory=4g --cpus=2 \
      --read-only --tmpfs /tmp:rw,size=512m \
      -e HOME=/tmp \
      -e SAIA_API_KEY \
      -v "$HOME/.config/coco-code/opencode.json":/tmp/.config/opencode/opencode.json:ro \
      -v "$PWD":/workspace \
      -w /workspace \
      opencode-sandbox
  )
}'

if [ -f "$RC_FILE" ] && grep -qF "$MARKER_BEGIN" "$RC_FILE"; then
  cp "$RC_FILE" "$RC_FILE.coco-backup" 2>/dev/null && ok "Backup von $RC_FILE unter $RC_FILE.coco-backup angelegt" || true
  tmp="$(mktemp)"
  awk -v b="$MARKER_BEGIN" -v e="$MARKER_END" \
    '$0==b {skip=1; next} $0==e {skip=0; next} !skip' "$RC_FILE" > "$tmp"
  mv "$tmp" "$RC_FILE"
elif [ -f "$RC_FILE" ]; then
  cp "$RC_FILE" "$RC_FILE.coco-backup" 2>/dev/null && ok "Backup von $RC_FILE unter $RC_FILE.coco-backup angelegt" || true
fi

{
  echo ""
  echo "$MARKER_BEGIN"
  echo "$FUNCTION_BLOCK"
  echo "$MARKER_END"
} >> "$RC_FILE"
chmod 600 "$RC_FILE"

ok "coco-code-Funktion in $RC_FILE eingerichtet"
echo
say "Fertig! Neues Terminal öffnen und 'coco-code' in einem beliebigen Projektordner ausprobieren."
echo "Rückgängig machen: ./coco-code-uninstall.sh"
echo
warn "Bekannte Einschränkungen (siehe README): Der Container hat vollen Internetzugang"
warn "(kein Egress-Filter) und das Image kann mangels Dockerfile nicht neu gebaut/geprüft werden."
