# sierrachart-start [N]   (old name: sierrachart-starten)
#   N = instance number (1 = folder SierraChart, 2 = the next SierraChart… folder, ...).
#   Each instance gets its own dock icon with its number (sierraInstanzen).
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/sierrachart.log") 2>&1
NR="${1:-1}"
[[ "$NR" =~ ^[0-9]+$ ]] || NR=1
echo "=== sierrachart-start $NR $(date '+%d.%m.%Y %H:%M:%S') ==="
spur_an sierrachart-start
echo "Wine: $(wine --version 2>&1 || echo missing)"
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
# Only real Wine errors go into the log (sierrachart.log → trading-log), no noise
export WINEDEBUG=-all,err+all
ORDNER="$WINEPREFIX/drive_c/SierraChart"
if (( NR > 1 )); then
  # Instance N: the N-th Sierra Chart folder in drive_c (SierraChart, SierraChart2, ...)
  ORDNER=""
  # Sierra's own "New Instance" folders (SierraChart/SierraChartInstance_2 ...) and
  # separate installations (drive_c/SierraChart2 ...)
  mapfile -t alle < <( { find "$WINEPREFIX/drive_c" -maxdepth 1 -mindepth 1 -type d -iname 'SierraChart*' 2>/dev/null | sort -V
    find "$WINEPREFIX/drive_c/SierraChart" -maxdepth 1 -mindepth 1 -type d -iname 'SierraChartInstance*' 2>/dev/null | sort -V; } || true)
  liste=()
  for o in "${alle[@]}"; do
    if [[ -f "$o/SierraChart_64.exe" || -f "$o/SierraChart.exe" ]]; then liste+=("$o"); fi
  done
  # the main folder always counts as number 1
  geordnet=()
  for o in "${liste[@]}"; do if [[ "$(basename "$o")" == "SierraChart" ]]; then geordnet+=("$o"); fi; done
  for o in "${liste[@]}"; do if [[ "$(basename "$o")" != "SierraChart" ]]; then geordnet+=("$o"); fi; done
  if (( ${#geordnet[@]} >= NR )); then ORDNER="${geordnet[NR-1]}"; fi
  if [[ -z "$ORDNER" ]]; then
    notify-send -u critical "Sierra Chart $NR" \
      "Instance $NR does not exist yet. Create it once in Sierra Chart 1: File → New Instance. Then click this icon again." || true
    echo "Instance $NR: no folder. Found: ${geordnet[*]:-none}"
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
if [[ -z "$EXE" ]]; then
  notify-send -u critical "Sierra Chart $NR" "No SierraChart_64.exe in $ORDNER." || true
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
  notify-send -i office-chart-line "Sierra Chart is already running" \
    "No window visible? Run 'sierrachart-stop' in the terminal, then click Sierra Chart again." || true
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
  notify-send -t 30000 -i office-chart-line "First log in to Ironbeam" \
    "Ironbeam is opening. Log in there first, then connect in Sierra Chart (File → Connect to Data Feed)." || true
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
