# sierrachart-start [N]   (old name: sierrachart-starten)
#   sierrachart-start next = the first existing instance that is not running
#   N = instance number (1 = folder SierraChart, N = SierraChart/SierraChartInstance_N
#   or drive_c/SierraChartN).
#   Each instance gets its own dock icon with its number (sierraInstanzen).
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/sierrachart.log") 2>&1
NR="${1:-1}"
if [[ "$NR" == next ]]; then
  # "Weitere Instanz öffnen" (Rechtsklick auf Sierra Chart): die erste vorhandene
  # Instanz 2, 3 ..., die gerade nicht läuft
  NR=""
  for n in $(sierra_instanzen); do
    if ! pgrep -f -i "SierraChart_64_$n\.exe" >/dev/null 2>&1; then NR="$n"; break; fi
  done
  if [[ -z "$NR" ]]; then
    notify-send -a "Sierra Chart" -i office-chart-line "Keine weitere Sierra-Instanz frei" \
      "Alle Instanzen laufen schon, oder es gibt noch keine. Neue anlegen in Sierra Chart: File → New Instance." || true
    exit 0
  fi
fi
[[ "$NR" =~ ^[0-9]+$ ]] || NR=1
echo "=== sierrachart-start $NR $(date '+%d.%m.%Y %H:%M:%S') ==="
spur_an sierrachart-start
echo "Wine: $(wine --version 2>&1 || echo missing)"
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
# Only real Wine errors go into the log (sierrachart.log → trading-log), no noise
export WINEDEBUG=-all,err+all
ORDNER="$WINEPREFIX/drive_c/SierraChart"
if (( NR > 1 )); then
  # Instance N: first Sierra's own numbering (File → New Instance creates
  # SierraChart/SierraChartInstance_N), then separate installations drive_c/SierraChartN.
  ORDNER=""
  hat_exe() { [[ -f "$1/SierraChart_64.exe" || -f "$1/SierraChart.exe" ]]; }
  for o in "$WINEPREFIX/drive_c/SierraChart/SierraChartInstance_$NR" \
           "$WINEPREFIX/drive_c/SierraChart/SierraChartInstance$NR" \
           "$WINEPREFIX/drive_c/SierraChart$NR" "$WINEPREFIX/drive_c/SierraChart_$NR"; do
    if hat_exe "$o"; then ORDNER="$o"; break; fi
  done
  if [[ -z "$ORDNER" ]]; then
    notify-send -a "Sierra Chart" -i office-chart-line -u critical "Sierra Chart $NR gibt es noch nicht" \
      "Lege sie einmal in Sierra Chart an: File → New Instance. Danach öffnest du sie per Rechtsklick auf Sierra Chart → Weitere Instanz öffnen." || true
    echo "Instance $NR: no folder SierraChart/SierraChartInstance_$NR or drive_c/SierraChart$NR"
    exit 1
  fi
  echo "Instance $NR: $ORDNER"
fi
EXE=""
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
done
if [[ -z "$EXE" && "$NR" == 1 ]]; then
  # First click: download and install Sierra Chart, then start it
  notify-send -a "Sierra Chart" -i office-chart-line "Sierra Chart wird eingerichtet" \
    "Nur einmal, dauert ein paar Minuten. Danach startet es von selbst." || true
  sierrachart-install || exit 1
  for kandidat in SierraChart_64.exe SierraChart.exe; do
    if [[ -f "$ORDNER/$kandidat" ]]; then EXE="$ORDNER/$kandidat"; break; fi
  done
  if [[ -z "$EXE" ]]; then
    notify-send -a "Sierra Chart" -i office-chart-line -u critical "Sierra Chart" "Installation nicht fertig geworden. Bitte im Dock noch einmal anklicken." || true
    exit 1
  fi
fi
if [[ -z "$EXE" ]]; then
  notify-send -a "Sierra Chart" -i office-chart-line -u critical "Sierra Chart $NR" "Im Ordner $ORDNER fehlt SierraChart_64.exe." || true
  exit 1
fi
# Instances 2, 3 ... start under their own name (a link to the same program), so the
# dock can tell the windows apart and shows each instance on its own numbered icon.
if (( NR > 1 )); then
  ln -sfn "$(basename "$EXE")" "$ORDNER/SierraChart_64_$NR.exe"
  EXE="$ORDNER/SierraChart_64_$NR.exe"
  MUSTER="SierraChart_64_$NR\.exe"
else
  MUSTER='SierraChart_64\.exe|SierraChart\.exe'
fi
# Already running (maybe hidden or still loading)? Don't start a second copy.
if pgrep -f -i "$MUSTER" >/dev/null 2>&1; then
  echo "Sierra Chart $NR is already running (processes: $(pgrep -f -i -c "$MUSTER" || true))."
  protokoll "SIERRACHART already running, no second start"
  notify-send -a "Sierra Chart" -i office-chart-line "Sierra Chart läuft schon" \
    "Kein Fenster zu sehen? Im Terminal sierrachart-stop eingeben, dann Sierra Chart wieder anklicken." || true
  exit 0
fi
# Ironbeam first: you have to log in to Ironbeam every day before Sierra Chart can
# connect. So if Ironbeam is set up on this PC and not running yet, start it too.
ironbeam_laeuft() { pgrep -f -i 'ironbeam[^ ]*\.exe' >/dev/null 2>&1; }
if [[ -n "${INVOCATION_ID:-}" ]] && command -v ironbeam-start >/dev/null 2>&1 && ! ironbeam_laeuft; then
  # Started by the autostart right after login: Ironbeam's autostart may still be opening.
  sleep 15
fi
if command -v ironbeam-start >/dev/null 2>&1 && ! ironbeam_laeuft; then
  echo "Starting Ironbeam first ..."
  # As its own unit, so Ironbeam keeps running when Sierra Chart is closed
  systemd-run --user --quiet --collect "$(command -v ironbeam-start)" >/dev/null 2>&1 \
    || setsid -f ironbeam-start >/dev/null 2>&1 </dev/null || true
  notify-send -a "Sierra Chart" -t 30000 -i office-chart-line "Zuerst bei Ironbeam anmelden" \
    "Ironbeam öffnet sich. Dort zuerst anmelden, dann in Sierra Chart verbinden (File → Connect to Data Feed)." || true
fi
protokoll "SIERRACHART $NR started"
# Real Sierra Chart icon from the .exe (as on Windows); the config icon stays as fallback.
# With several instances every icon gets its number.
symbol_holen "$(readlink -f "$EXE")" sierrachart || true
sierra_nummern || true
cd "$ORDNER"
echo "Starting: $EXE"
rc=0
wine "$EXE" || rc=$?
echo "Sierra Chart ended (exit code $rc)."
protokoll "SIERRACHART ended (code $rc)"
