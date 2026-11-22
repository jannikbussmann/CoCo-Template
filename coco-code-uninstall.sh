#!/usr/bin/env bash
set -euo pipefail

# CoCo AI Sandbox Deinstallation – macOS
# Macht coco-code-setup.sh rückgängig: entfernt die coco-code-Funktion aus dem
# Shell-Profil, die Sandbox-Konfiguration (inkl. Key-Datei) und optional das
# Docker-Image. Rührt Node.js/Homebrew/OpenCode selbst NICHT an.
#
# Aufruf: ./coco-code-uninstall.sh

MARKER_BEGIN="# >>> coCo AI (sandbox) >>>"
MARKER_END="# <<< coCo AI (sandbox) <<<"
IMAGE="opencode-sandbox"

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  [OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  [!]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m  [x]\033[0m %s\n' "$*" >&2; }

profile_file() {
  case "${SHELL:-/bin/zsh}" in
    *zsh) echo "$HOME/.zshrc" ;;
    *)    echo "$HOME/.bash_profile" ;;
  esac
}
RC_FILE="$(profile_file)"

say "CoCo AI Sandbox Deinstallation (coco-code)"

if [ -f "$RC_FILE" ] && grep -qF "$MARKER_BEGIN" "$RC_FILE"; then
  if ! grep -qF "$MARKER_END" "$RC_FILE"; then
    err "Start-Marker ohne End-Marker in $RC_FILE gefunden (Datei von Hand bearbeitet?)."
    err "Breche ab, ohne etwas zu löschen, um den Rest deiner $RC_FILE nicht zu beschädigen."
    echo "Entferne den Block zwischen \"$MARKER_BEGIN\" und \"$MARKER_END\" bitte von Hand aus $RC_FILE."
    exit 1
  fi
  # Backup ist nur ein kurzzeitiges Sicherheitsnetz fuer diesen Lauf (die rc-Datei
  # kann an anderer Stelle den SAIA-Key enthalten) - danach wieder loeschen.
  cp "$RC_FILE" "$RC_FILE.coco-backup" 2>/dev/null && chmod 600 "$RC_FILE.coco-backup" 2>/dev/null || true
  tmp="$(mktemp)"
  awk -v b="$MARKER_BEGIN" -v e="$MARKER_END" \
    '$0==b {skip=1; next} $0==e {skip=0; next} !skip' "$RC_FILE" > "$tmp"
  mv "$tmp" "$RC_FILE"
  chmod 600 "$RC_FILE"
  rm -f "$RC_FILE.coco-backup"
  ok "coco-code-Funktion aus $RC_FILE entfernt"
else
  ok "Keine coco-code-Funktion in $RC_FILE gefunden"
fi

CONFIG_DIR="$HOME/.config/coco-code"
if [ -d "$CONFIG_DIR" ]; then
  rm -rf "$CONFIG_DIR"
  ok "$CONFIG_DIR entfernt (inkl. Key-Datei)"
else
  ok "Keine Sandbox-Konfiguration gefunden"
fi

if command -v docker >/dev/null 2>&1 && docker image inspect "$IMAGE" >/dev/null 2>&1; then
  read -r -p "  Docker-Image '$IMAGE' (ca. 685MB) auch löschen? [j/N] " REMOVE_IMAGE || true
  case "${REMOVE_IMAGE:-}" in
    j|J|y|Y)
      docker rmi "$IMAGE" && ok "Image entfernt"
      ;;
    *)
      ok "Image bleibt erhalten"
      ;;
  esac
fi

echo
say "Fertig. Neues Terminal öffnen, damit die Änderung wirkt."
echo "Node.js, Homebrew, OpenCode und Docker selbst wurden NICHT entfernt."
