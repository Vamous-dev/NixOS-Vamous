# sierrachart-starten
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
export WINEDEBUG=-all
ORDNER="$WINEPREFIX/drive_c/SierraChart"
EXE=""
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
done
if [[ -z "$EXE" ]]; then
  rot "Sierra Chart ist noch nicht installiert. Bitte zuerst:  sierrachart-installieren"
  exit 1
fi
protokoll "SIERRACHART gestartet"
cd "$ORDNER"
exec wine "$EXE"
