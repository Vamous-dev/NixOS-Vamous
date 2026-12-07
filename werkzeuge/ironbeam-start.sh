# ironbeam-start   (old name: ironbeam-starten)
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/ironbeam.log") 2>&1
echo "=== ironbeam-start $(date '+%d.%m.%Y %H:%M:%S') ==="
spur_an ironbeam-start
echo "Wine: $(wine --version 2>&1 || echo missing)"
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEDEBUG=-all
# Program file of Ironbeam (empty if not installed yet; never aborts)
finde_exe() {
  [[ -d "$WINEPREFIX/drive_c" ]] || return 0
  find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' \
    -not -iname '*update*' -not -path "$WINEPREFIX/Ironbeam.exe" 2>/dev/null | head -n 1 || true
}
EXE="$(finde_exe)"
if [[ -z "$EXE" ]]; then
  # First click: download and install Ironbeam, then start it
  notify-send -i office-chart-line "Setting up Ironbeam" \
    "Only once, takes a few minutes. Then it starts by itself." || true
  ironbeam-install || exit 1
  EXE="$(finde_exe)"
  if [[ -z "$EXE" ]]; then
    notify-send -u critical "Ironbeam" "Installation not finished. Click it in the dock again." || true
    exit 1
  fi
fi
# Already running? Don't start a second copy (it would only show an error).
if pgrep -f -i 'ironbeam[^ ]*\.exe' >/dev/null 2>&1; then
  echo "Ironbeam is already running."
  notify-send -i office-chart-line "Ironbeam is already running" \
    "Look in the taskbar. Hanging? Run 'ironbeam-stop' in the terminal, then click Ironbeam again." || true
  exit 0
fi
# Is Ironbeam open on another PC in the home network? (ironbeam-nachbar service)
stand="${XDG_RUNTIME_DIR:-/tmp}/ironbeam-nachbar.json"
if [[ -f "$stand" ]] && (( $(date +%s) - $(stat -c %Y "$stand") < 30 )) \
  && sed 's/.*"andere": //' "$stand" | grep -q '"verbunden": true'; then
  notify-send -u critical -i office-chart-line "Ironbeam is still open on your other PC" \
    "Close it there first, otherwise the login here can break the session." || true
  echo "WARNING: Ironbeam is still connected on another PC."
fi
protokoll "IRONBEAM started"
symbol_holen "$EXE" ironbeam || true
cd "$(dirname "$EXE")"
# IMPORTANT: Ironbeam is an Electron app. Under Wine it crashes with
# "A JavaScript error occurred in the main process: Error: open EBADF ... getStderr"
# when its output goes into a pipe (like our log). Wine hands it a broken handle.
# Known Wine workaround: input and output to /dev/null.
rc=0
wine "$EXE" </dev/null >/dev/null 2>&1 || rc=$?
echo "Ironbeam ended (exit code $rc)."
protokoll "IRONBEAM ended (code $rc)"
