# sierrachart-starten
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
export WINEDEBUG=-all
ORDNER="$WINEPREFIX/drive_c/SierraChart"
EXE=""
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
done
if [[ -z "$EXE" ]]; then
  # Erster Klick: Sierra Chart selbst laden und installieren, danach starten
  notify-send -i office-chart-line "Sierra Chart wird eingerichtet" \
    "Einmalig, dauert ein paar Minuten. Danach startet es von selbst." || true
  sierrachart-installieren || exit 1
  for kandidat in SierraChart_64.exe SierraChart.exe; do
    if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
  done
  if [[ -z "$EXE" ]]; then
    notify-send -u critical "Sierra Chart" "Installation nicht abgeschlossen. Nochmal im Dock anklicken." || true
    exit 1
  fi
fi
protokoll "SIERRACHART gestartet"
cd "$ORDNER"
exec wine "$EXE"
