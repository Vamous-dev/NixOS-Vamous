# sierrachart-start   (old name: sierrachart-starten)
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
export WINEDEBUG=-all
ORDNER="$WINEPREFIX/drive_c/SierraChart"
EXE=""
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
done
if [[ -z "$EXE" ]]; then
  # First click: download and install Sierra Chart, then start it
  notify-send -i office-chart-line "Setting up Sierra Chart" \
    "Only once, takes a few minutes. Then it starts by itself." || true
  sierrachart-install || exit 1
  for kandidat in SierraChart_64.exe SierraChart.exe; do
    if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
  done
  if [[ -z "$EXE" ]]; then
    notify-send -u critical "Sierra Chart" "Installation not finished. Click it in the dock again." || true
    exit 1
  fi
fi
protokoll "SIERRACHART started"
cd "$ORDNER"
exec wine "$EXE"
