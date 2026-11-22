#!/usr/bin/env bash
set -euo pipefail

# CoCo AI Setup – macOS
# Prüft Abhängigkeiten (Homebrew, Node.js, OpenCode), legt den SAIA API Key an.
#
# Aufruf:  ./setup.sh            (Setup, danach manuell "opencode" starten)
#          ./setup.sh --no-start (Alias für den Normalfall, siehe oben – kein Auto-Start mehr)

MARKER_BEGIN="# >>> coCo AI (SAIA) >>>"
MARKER_END="# <<< coCo AI (SAIA) <<<"
SAIA_URL="https://chat-ai.academiccloud.de/v1/models"
KEY_BOOKING_URL="https://kisski.gwdg.de/en/leistungen/2-02-llm-service"
OPENCODE_VERSION="1.18.32"

say()     { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()      { printf '\033[1;32m  [OK]\033[0m %s\n' "$*"; }
warn()    { printf '\033[1;33m  [!]\033[0m %s\n' "$*"; }
err()     { printf '\033[1;31m  [x]\033[0m %s\n' "$*" >&2; }
explain() { printf '\033[2m      %s\033[0m\n' "$*"; }   # gedimmter Text: WARUM dieser Schritt, nicht nur WAS passiert

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      echo "Aufruf: ./setup.sh"
      exit 0
      ;;
    *)
      err "Unbekannte Option: $arg"
      exit 1
      ;;
  esac
done

cd "$(dirname "$0")"

say "CoCo AI Setup (GWDG SAIA + OpenCode)"
echo
explain "Dieses Skript macht drei Dinge, der Reihe nach:"
explain "  1. Node.js installieren, falls es fehlt (Laufzeitumgebung, die OpenCode braucht --"
explain "     dieselbe Rolle wie Java im Hintergrund von Processing, nur siehst du's hier einmal direkt)."
explain "  2. OpenCode installieren -- das eigentliche Programm, das du gleich im Terminal startest."
explain "  3. Deinen SAIA-Key abfragen und sicher speichern, damit er in jedem Terminal verfuegbar ist."
explain "Nichts davon ist destruktiv: ./uninstall.sh macht alles wieder rueckgaengig."
echo
read -r -p "  Weiter mit Enter, abbrechen mit Strg+C ... " _ || true
echo

# --- 1. Node.js >= 20 (via Homebrew, falls nicht schon vorhanden) --------------
node_ok() {
  command -v node >/dev/null 2>&1 || return 1
  local major
  major="$(node -v | sed 's/^v//' | cut -d. -f1)"
  [[ "$major" =~ ^[0-9]+$ ]] && [ "$major" -ge 20 ]
}

say "Schritt 1 von 3: Node.js"
explain "Node.js ist die Laufzeitumgebung, auf der OpenCode läuft -- du benutzt es nicht direkt,"
explain "genau wie du beim Processing-Sketch auch nie direkt mit Java redest."
if node_ok; then
  ok "Node.js $(node -v)"
else
  if ! command -v brew >/dev/null 2>&1; then
    err "Node.js >= 20 wurde nicht gefunden, Homebrew auch nicht."
    cat <<EOF
Zum automatischen Installieren von Node.js wird Homebrew benötigt
(braucht dein Admin-Passwort). Das ist der offizielle Installer von
brew.sh – führe solche "curl | bash"-Befehle grundsätzlich nur von
offiziellen Projektseiten aus:

  /bin/bash -c "\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

Danach die angezeigten "Next steps" ausführen (z. B. /opt/homebrew/bin in den
PATH aufnehmen), ein NEUES Terminal öffnen und ./setup.sh erneut ausführen.
Alternativ Node.js >= 20 manuell installieren und ./setup.sh erneut ausführen.
EOF
    exit 1
  fi
  say "Installiere Node.js über Homebrew ..."
  brew install node
  node_ok || { err "Node.js konnte nicht installiert werden."; exit 1; }
  ok "Node.js $(node -v)"
fi

# --- 2. OpenCode (Version gepinnt, damit nicht jeder Lauf "latest" von npm holt) ---
echo
say "Schritt 2 von 3: OpenCode"
explain "Das ist das eigentliche Programm: ein KI-Assistent, der im Terminal läuft, Code lesen,"
explain "erklären und (im Build-Modus) auch selbst ändern kann. Mehr dazu gleich am Ende."
if command -v opencode >/dev/null 2>&1; then
  ok "OpenCode installiert ($(opencode --version 2>/dev/null | head -n1))"
else
  say "Installiere OpenCode@$OPENCODE_VERSION über npm ..."
  npm install -g "opencode-ai@$OPENCODE_VERSION" || {
    err "npm-Installation fehlgeschlagen (evtl. keine Schreibrechte im npm-Ordner)."
    echo "Versuche: sudo npm install -g opencode-ai@$OPENCODE_VERSION"
    echo "Oder Node.js über Homebrew neu installieren (brew install node), das vermeidet root-eigene npm-Ordner."
    exit 1
  }
  command -v opencode >/dev/null 2>&1 || { err "OpenCode konnte nicht installiert werden."; exit 1; }
  ok "OpenCode installiert"
fi

# --- 3. SAIA API Key -------------------------------------------------------------
# Der Key wird NICHT in einer Projektdatei gespeichert (Gefahr: landet später aus
# Versehen in einem Git-Repo), sondern nur in der Shell-Profildatei – dort steht er
# danach in jedem Projektordner zur Verfügung.
profile_file() {
  case "${SHELL:-/bin/zsh}" in
    *zsh) echo "$HOME/.zshrc" ;;
    *)    echo "$HOME/.bash_profile" ;; # macOS liest .bash_profile in Login-Shells, nicht .bashrc
  esac
}
RC_FILE="$(profile_file)"

# Entfernt Whitespace (Copy-Paste-Reste) und lehnt Zeichen ab, die die Shell-Profildatei
# beim nächsten Terminalstart falsch interpretieren würden (z. B. ", $, \, Backtick).
sanitize_key() {
  local k
  k="$(printf '%s' "$1" | tr -d '[:space:]')"
  case "$k" in
    *[!A-Za-z0-9._-]*) return 1 ;;
  esac
  printf '%s' "$k"
}

get_existing_key() {
  if [ -n "${SAIA_API_KEY:-}" ]; then
    printf '%s' "$SAIA_API_KEY"
    return 0
  fi
  [ -f "$RC_FILE" ] || return 0
  awk -v b="$MARKER_BEGIN" -v e="$MARKER_END" \
    '$0==b {f=1; next} $0==e {f=0} f' "$RC_FILE" \
    | sed -n "s/^export SAIA_API_KEY='\\(.*\\)'\$/\\1/p" \
    | tail -n 1
}

echo
say "Schritt 3 von 3: dein SAIA-Key"
explain "Der Key meldet dich beim KI-Dienst der GWDG an (SAIA, läuft auf dem HPC-Cluster"
explain "des GWDG -- deine Prompts/Code-Schnipsel bleiben damit auf dem Campus, nicht bei einem"
explain "fremden US-Anbieter). Er wird gleich als Umgebungsvariable gespeichert: so etwas wie eine"
explain "Variable in Processing, nur nicht nur in deinem Sketch gueltig, sondern in jedem Programm,"
explain "das du ab jetzt aus dem Terminal startest."
KEY="$(get_existing_key)"
if [ -n "$KEY" ]; then
  KEY="$(sanitize_key "$KEY")" || {
    err "Der bestehende SAIA_API_KEY (Umgebungsvariable oder $RC_FILE) enthält unerwartete Zeichen."
    err "Bitte die Umgebungsvariable korrigieren/neu setzen und ./setup.sh erneut ausführen."
    exit 1
  }
fi
if [ -z "$KEY" ]; then
  echo
  say "SAIA API Key wird benötigt."
  echo "  Key beantragen unter: $KEY_BOOKING_URL"
  echo "  (gleiche E-Mail-Adresse wie dein Academic-Cloud-Konto verwenden)"
  RAW_KEY=""
  read -r -s -p "  Key hier einfügen: " RAW_KEY || true
  echo
  if [ -z "$RAW_KEY" ]; then
    err "Kein Key eingegeben. Bitte ./setup.sh erneut ausführen."
    exit 1
  fi
  KEY="$(sanitize_key "$RAW_KEY")" || {
    err "Der Key enthält unerwartete Zeichen – bitte sauber (ohne Leerzeichen/Sonderzeichen) einfügen und ./setup.sh erneut ausführen."
    exit 1
  }
fi

# Übergibt den Key per curl-Config statt als Kommandozeilen-Argument, damit er auf
# geteilten Rechnern nicht kurzzeitig über "ps aux" für andere Nutzer sichtbar ist.
validate_key() {
  local key="$1" response cfg code
  response="$(mktemp)"
  cfg="$(mktemp)"
  trap 'rm -f "$response" "$cfg"' RETURN
  printf 'header = "Authorization: Bearer %s"\nheader = "Accept: application/json"\n' "$key" > "$cfg"
  code="$(curl -s -o "$response" -w '%{http_code}' --config "$cfg" --max-time 30 "$SAIA_URL" 2>/dev/null)" || code=000
  case "$code" in
    200) return 0 ;;
    401|403) return 1 ;;
    *) warn "Key konnte nicht geprüft werden (HTTP $code – kein Netzwerk?). Gehe weiter."
       return 0 ;;
  esac
}

say "Prüfe Key gegen die SAIA-API ..."
while ! validate_key "$KEY"; do
  err "Key wurde von SAIA abgelehnt (401/403)."
  read -r -p "  Neu versuchen? [j/N] " RETRY || true
  case "${RETRY:-}" in
    j|J|y|Y)
      RAW_KEY=""
      read -r -s -p "  Key hier einfügen: " RAW_KEY || true
      echo
      if [ -z "$RAW_KEY" ]; then
        err "Kein Key eingegeben."
        exit 1
      fi
      KEY="$(sanitize_key "$RAW_KEY")" || {
        err "Der Key enthält unerwartete Zeichen."
        exit 1
      }
      ;;
    *)
      exit 1
      ;;
  esac
done
ok "Key ist gültig"

# --- 4. Globale OpenCode-Konfiguration (für alle Projekte) ----------------------
GLOBAL_DIR="$HOME/.config/opencode"
GLOBAL_CONFIG="$GLOBAL_DIR/opencode.json"
if [ ! -f "$GLOBAL_CONFIG" ]; then
  mkdir -p "$GLOBAL_DIR"
  cp "opencode.json" "$GLOBAL_CONFIG"
  ok "Globale Konfiguration angelegt: $GLOBAL_CONFIG (SAIA in jedem Projekt)"
else
  ok "Globale Konfiguration vorhanden: $GLOBAL_CONFIG (bleibt unverändert)"
  grep -q '"saia"' "$GLOBAL_CONFIG" || warn "$GLOBAL_CONFIG enthält keinen SAIA-Provider – opencode findet die SAIA-Modelle sonst nicht. Bitte Inhalt von opencode.json manuell in diese Datei übernehmen."
fi

# --- 5. Umgebungsvariable persistieren -------------------------------------------
persist_env_var() {
  local rc="$1"

  if [ -f "$rc" ]; then
    cp "$rc" "$rc.coco-backup" 2>/dev/null && chmod 600 "$rc.coco-backup" 2>/dev/null || true
    ok "Backup von $rc unter $rc.coco-backup angelegt (enthält ebenfalls den Key, chmod 600)"
  fi

  if [ -f "$rc" ] && grep -qF "$MARKER_BEGIN" "$rc"; then
    if grep -qF "export SAIA_API_KEY='$KEY'" "$rc"; then
      ok "Key bereits in $rc gesetzt"
      return 0
    fi
    if ! grep -qF "$MARKER_END" "$rc"; then
      err "Start-Marker ohne End-Marker in $rc gefunden (Datei von Hand bearbeitet?)."
      err "Breche ab, ohne etwas zu löschen. Entferne den alten Block von Hand und starte ./setup.sh erneut."
      exit 1
    fi
    local tmp
    tmp="$(mktemp)"
    awk -v b="$MARKER_BEGIN" -v e="$MARKER_END" \
      '$0==b {skip=1; next} $0==e {skip=0; next} !skip' "$rc" > "$tmp"
    mv "$tmp" "$rc"
  fi

  {
    echo ""
    echo "$MARKER_BEGIN"
    echo "export SAIA_API_KEY='$KEY'"
    echo "$MARKER_END"
  } >> "$rc"
  chmod 600 "$rc"
  ok "Key gespeichert in $rc (gilt ab neuen Terminals)"
}

persist_env_var "$RC_FILE"
export SAIA_API_KEY="$KEY"

# --- 6. Zusammenfassung -----------------------------------------------------------
echo
say "Setup fertig!"
echo "  Node.js:   $(node -v)"
echo "  OpenCode:  $(opencode --version 2>/dev/null | head -n1 || echo 'installiert')"
echo "  Key:       gesetzt in $RC_FILE (gilt ab neuen Terminals, oder direkt in diesem)"
echo
echo "OpenCode darf im Build-Modus Dateien ändern und Befehle in deinem Terminal"
echo "ausführen – Plan-Modus liest nur. Starte im Zweifel im Plan-Modus (Tab wechselt)."
echo
echo "Zum Ausprobieren: opencode starten, dann z. B. \"Erklaere mir, was dieses Projekt macht\" eintippen."
echo "Alles rückgängig machen: ./uninstall.sh (entfernt nur den Key/die Konfiguration, nicht Node.js selbst)."
echo "Irgendwas unklar oder kaputt? Frag in der Praktikumssitzung -- das hier ist neu für alle."
echo
echo "Starte jetzt mit: opencode"
echo
