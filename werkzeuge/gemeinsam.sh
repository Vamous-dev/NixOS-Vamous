# ── Gemeinsame Hilfsfunktionen für alle system-* Befehle ──
KONFIG="${NIXOS_KONFIG:-$HOME/nixos-config}"
PROTOKOLL_ORDNER="$HOME/.local/state/nixos-config"
PROTOKOLL="$PROTOKOLL_ORDNER/protokoll.log"
# Welches Gerät ist das? (nuc, nitropad, latitude)
GERAET="$(cat /etc/nixos-geraet 2>/dev/null || echo unbekannt)"
mkdir -p "$PROTOKOLL_ORDNER"

gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }
info() { printf '\033[1;34m▶ %s\033[0m\n' "$*"; }

# Schreibt eine Zeile mit Datum ins Protokoll.
protokoll() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$PROTOKOLL"; }

# Fragt Ja/Nein. Standard ist Nein.
frage() {
  local antwort
  read -r -p "$1 [j/N] " antwort
  [[ "$antwort" =~ ^[jJyY]$ ]]
}

zum_ordner() {
  if [[ ! -f "$KONFIG/flake.nix" ]]; then
    rot "Den Konfigurations-Ordner $KONFIG gibt es nicht."
    echo "Siehe anleitung/02-installation.md, Schritt 'Konfiguration holen'."
    exit 1
  fi
  cd "$KONFIG"
}

pruefe_einrichtung() {
  if [[ ! -f "hardware/$GERAET/hardware-configuration.nix" ]]; then
    rot "Unbekanntes Gerät '$GERAET'. Bitte einrichten.sh ausführen."
    exit 1
  fi
  if grep -q "PLATZHALTER-HARDWARE" "hardware/$GERAET/hardware-configuration.nix"; then
    rot "Die Ersteinrichtung fehlt noch. Bitte zuerst ausführen:"
    echo "   cd $KONFIG && ./einrichten.sh"
    exit 1
  fi
}

# Baut das neue System (ohne es einzuschalten) und zeigt, was sich ändert.
# Ergebnis liegt danach in $NEUES_SYSTEM. Gibt 0 bei Erfolg zurück.
baue_nur() {
  # Nix sieht nur Dateien, die git kennt → alles VOR dem Bauen vormerken.
  git add -A
  # SCHUTZ: Dein Anmeldename muss in der Konfiguration stehen. Sonst würde das neue
  # System dich als Benutzer entfernen und du kämst nicht mehr rein.
  if [[ ! -f persoenlich.nix ]]; then
    rot "❌ STOPP: persoenlich.nix fehlt in $(pwd). Ohne sie würde die Beispiel-Datei benutzt."
    echo "   Lege sie wieder hin (aus der ZIP) und starte erneut."
    return 1
  fi
  local ich soll
  ich="$(id -un)"
  soll="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' einstellungen.nix)"
  if [[ "$ich" != "root" && "$soll" != "$ich" ]]; then
    rot "❌ STOPP: In einstellungen.nix steht  benutzername = \"$soll\"  , du bist aber als  $ich  angemeldet."
    echo "   Das würde deine Anmeldung kaputt machen. Ich repariere das jetzt automatisch."
    sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$ich\";/" einstellungen.nix
    soll="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' einstellungen.nix)"
    [[ "$soll" == "$ich" ]] || { rot "❌ Konnte es nicht reparieren. Bitte Claude fragen."; return 1; }
    gruen "✓ benutzername = \"$ich\" eingetragen."
    git add -A
  fi
  local log="$PROTOKOLL_ORDNER/letzter-lauf.log"
  NEUES_SYSTEM="$PROTOKOLL_ORDNER/neues-system"
  info "Baue neues System (das kann ein paar Minuten dauern) ..."
  # nom = übersichtliche Fortschrittsanzeige statt Textwand
  if ! nom build "path:$KONFIG#nixosConfigurations.$GERAET.config.system.build.toplevel" \
    -o "$NEUES_SYSTEM" 2>&1 | tee "$log"; then
    return 1
  fi
  echo
  info "Diese Programme ändern sich:"
  nvd diff /run/current-system "$NEUES_SYSTEM" 2>&1 | tee -a "$log" | tee -a "$PROTOKOLL" || true
  return 0
}

# Fragt das Passwort GLEICH AM ANFANG ab und hält es gültig, solange der
# Befehl läuft. So kannst du während des Bauens weggehen.
passwort_vorab() {
  [[ -n "${PASSWORT_HALTER:-}" ]] && return 0
  info "Einmal dein Passwort, dann kannst du weggehen (Umschalten passiert am Ende von selbst):"
  if ! sudo -v; then
    rot "❌ Passwort nicht angenommen. Bitte nochmal starten."
    return 1
  fi
  # alle 60 Sekunden auffrischen, endet automatisch mit diesem Befehl
  ( while kill -0 "$$" 2>/dev/null; do sudo -n -v 2>/dev/null || exit 0; sleep 60; done ) &
  PASSWORT_HALTER=$!
  trap 'kill "$PASSWORT_HALTER" 2>/dev/null || true' EXIT
}

# Lädt den AKTUELLEN Stand auf GitHub (nur die Dateien, die git kennt; persoenlich.nix
# bleibt privat). Es wird nie der lokale Verlauf hochgeladen, sondern immer ein neuer
# Stand oben auf den von GitHub gesetzt. So kommt nichts Altes/Privates nach oben.
auf_github_laden() {
  git remote get-url origin >/dev/null 2>&1 || return 2
  git rm -q --cached --ignore-unmatch persoenlich.nix >/dev/null 2>&1 || true
  git add -A
  local baum eltern="" neu
  baum="$(git write-tree)"
  if git fetch -q origin main 2>/dev/null; then
    [[ "$(git rev-parse "FETCH_HEAD^{tree}")" == "$baum" ]] && return 0
    eltern="-p FETCH_HEAD"
  fi
  # shellcheck disable=SC2086
  neu="$(git -c user.name=nixos -c user.email=nixos@localhost commit-tree "$baum" $eltern -m "${1:-Sicherung} ($(date '+%d.%m.%Y %H:%M'))")"
  git push -q origin "$neu:refs/heads/main"
}

# Baut und aktiviert das System. Gibt 0 bei Erfolg zurück.
baue_und_aktiviere() {
  passwort_vorab || return 1
  baue_nur || return 1
  local log="$PROTOKOLL_ORDNER/letzter-lauf.log"
  info "Schalte auf das neue System um ..."
  # Das eben gebaute System direkt einschalten (kein zweites Bauen als root)
  local ziel
  ziel="$(readlink -f "$NEUES_SYSTEM")"
  if sudo nix-env -p /nix/var/nix/profiles/system --set "$ziel" 2>&1 | tee -a "$log" \
    && sudo "$ziel/bin/switch-to-configuration" switch 2>&1 | tee -a "$log"; then
    return 0
  fi
  return 1
}

fehler_hilfe() {
  echo
  rot "══════════════════════════════════════════════════════════════"
  rot " Das hat nicht geklappt. Dein laufendes System ist UNVERÄNDERT."
  rot "══════════════════════════════════════════════════════════════"
  echo
  echo "Die wichtigste Fehlermeldung steht meistens oben mit ❌ oder 'error:'."
  echo "Komplette Ausgabe:  $PROTOKOLL_ORDNER/letzter-lauf.log"
  echo
  echo "Was du jetzt tun kannst:"
  echo "  • Tippfehler in einstellungen.nix / geraete/$GERAET.nix beheben, dann  system-anwenden"
  echo "  • Deine letzte Änderung wegwerfen:                     system-verwerfen"
  if grep -qE '^[[:space:]]*kernel[[:space:]]*=[[:space:]]*"cachyos"' "$KONFIG/geraete/$GERAET.nix" 2>/dev/null \
    && grep -qi "cachyos" "$PROTOKOLL_ORDNER/letzter-lauf.log" 2>/dev/null; then
    echo
    gelb "  ⚠ Der Fehler hat mit dem CachyOS-Kernel zu tun. Plan B:"
    echo "    In geraete/$GERAET.nix  kernel = \"zen\";  und  cpuScheduler = \"lavd\";  setzen,"
    echo "    dann erneut  system-anwenden  (bzw. system-update)."
  fi
  echo "  • Hilfe:  anleitung/05-probleme-loesen.md"
}
