#!/usr/bin/env bash
set -euo pipefail

# CoCo AI Uninstall – macOS
# Macht setup.sh rückgängig: entfernt den SAIA-Key aus dem Shell-Profil und
# (optional) die globale OpenCode-Konfiguration. Rührt Node.js, Homebrew und
# OpenCode selbst NICHT an – die werden möglicherweise von anderen Projekten
# gebraucht.
#
# Für die optionale Docker-Sandbox (coco-code) siehe: ./coco-code-uninstall.sh
#
# Aufruf: ./uninstall.sh

MARKER_BEGIN="# >>> coCo AI (SAIA) >>>"
MARKER_END="# <<< coCo AI (SAIA) <<<"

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

say "CoCo AI Uninstall"

if [ -f "$RC_FILE" ] && grep -qF "$MARKER_BEGIN" "$RC_FILE"; then
  if ! grep -qF "$MARKER_END" "$RC_FILE"; then
    err "Start-Marker ohne End-Marker in $RC_FILE gefunden (Datei von Hand bearbeitet?)."
    err "Breche ab, ohne etwas zu löschen, um den Rest deiner $RC_FILE nicht zu beschädigen."
    echo "Entferne den Block zwischen \"$MARKER_BEGIN\" und \"$MARKER_END\" bitte von Hand aus $RC_FILE."
    exit 1
  fi
  # Backup ist nur ein kurzzeitiges Sicherheitsnetz für diesen Lauf - es enthält
  # den Key im Klartext und wird danach wieder gelöscht (sonst bleibt der Key
  # trotz Deinstallation auf dem Rechner liegen, z. B. auf einem Leih-PC).
  cp "$RC_FILE" "$RC_FILE.coco-backup" 2>/dev/null && chmod 600 "$RC_FILE.coco-backup" 2>/dev/null || true
  tmp="$(mktemp)"
  awk -v b="$MARKER_BEGIN" -v e="$MARKER_END" \
    '$0==b {skip=1; next} $0==e {skip=0; next} !skip' "$RC_FILE" > "$tmp"
  mv "$tmp" "$RC_FILE"
  chmod 600 "$RC_FILE"
  rm -f "$RC_FILE.coco-backup"
  ok "SAIA-Key aus $RC_FILE entfernt (kein Backup mit Klartext-Key zurückgelassen)"
else
  ok "Kein SAIA-Key-Block in $RC_FILE gefunden"
fi

GLOBAL_CONFIG="$HOME/.config/opencode/opencode.json"
if [ -f "$GLOBAL_CONFIG" ]; then
  read -r -p "  Globale OpenCode-Konfiguration ($GLOBAL_CONFIG) auch löschen? [j/N] " REMOVE_CFG || true
  case "${REMOVE_CFG:-}" in
    j|J|y|Y)
      rm -f "$GLOBAL_CONFIG"
      ok "Entfernt: $GLOBAL_CONFIG"
      ;;
    *)
      ok "Globale Konfiguration bleibt erhalten (opencode nutzt sonst wieder eigene Standardmodelle statt SAIA)"
      ;;
  esac
fi

echo
say "Fertig."
echo "Node.js, Homebrew und OpenCode selbst wurden NICHT entfernt."
echo "Neues Terminal öffnen, damit die Änderung wirkt."
echo
echo "Docker-Sandbox (coco-code) eingerichtet? Zusätzlich ausführen: ./coco-code-uninstall.sh"
