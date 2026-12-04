# ironbeam-starten
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEDEBUG=-all
EXE="$(find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' -not -iname '*update*' 2>/dev/null | head -n 1)"
if [[ -z "$EXE" ]]; then
  # Erster Klick: Ironbeam selbst laden und installieren, danach starten
  notify-send -i office-chart-line "Ironbeam wird eingerichtet" \
    "Einmalig, dauert ein paar Minuten. Danach startet es von selbst." || true
  ironbeam-installieren || exit 1
  EXE="$(find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' -not -iname '*update*' 2>/dev/null | head -n 1)"
  if [[ -z "$EXE" ]]; then
    notify-send -u critical "Ironbeam" "Installation nicht abgeschlossen. Nochmal im Dock anklicken." || true
    exit 1
  fi
fi
protokoll "IRONBEAM gestartet"
cd "$(dirname "$EXE")"
exec wine "$EXE"
