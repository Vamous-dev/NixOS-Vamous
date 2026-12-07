# sierrachart-start   (old name: sierrachart-starten)
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/sierrachart.log") 2>&1
echo "=== sierrachart-start $(date '+%d.%m.%Y %H:%M:%S') ==="
spur_an sierrachart-start
echo "Wine: $(wine --version 2>&1 || echo missing)"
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
symbol_holen "$EXE" sierrachart || true
cd "$ORDNER"
exec wine "$EXE"
