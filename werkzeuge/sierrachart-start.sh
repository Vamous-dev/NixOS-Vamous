# sierrachart-start   (old name: sierrachart-starten)
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/sierrachart.log") 2>&1
echo "=== sierrachart-start $(date '+%d.%m.%Y %H:%M:%S') ==="
spur_an sierrachart-start
echo "Wine: $(wine --version 2>&1 || echo missing)"
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
# Only real Wine errors go into the log (sierrachart.log → trading-log), no noise
export WINEDEBUG=-all,err+all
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
# Already running (maybe hidden or still loading)? Don't start a second copy.
if pgrep -f -i 'SierraChart_64\.exe|SierraChart\.exe' >/dev/null 2>&1; then
  echo "Sierra Chart is already running (processes: $(pgrep -f -i -c 'SierraChart_64\.exe|SierraChart\.exe' || true))."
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
protokoll "SIERRACHART started"
# Own Sierra Chart icon from the config (the icon inside the .exe is only a globe).
# Remove the copy that older versions took from the .exe, so the dock shows ours.
if grep -qs 'icons/trading/sierrachart.png' "$HOME/.local/share/applications/sierrachart.desktop"; then
  rm -f "$HOME/.local/share/applications/sierrachart.desktop" "$HOME/.local/share/icons/trading/sierrachart.png"
fi
cd "$ORDNER"
echo "Starting: $EXE"
rc=0
wine "$EXE" || rc=$?
echo "Sierra Chart ended (exit code $rc)."
protokoll "SIERRACHART ended (code $rc)"
