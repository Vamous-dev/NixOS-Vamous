# ironbeam-start   (old name: ironbeam-starten)
# Everything this command prints also goes to a log file (for trading-log)
exec > >(tee -a "$PROTOKOLL_ORDNER/ironbeam.log") 2>&1
echo "=== ironbeam-start $(date '+%d.%m.%Y %H:%M:%S') ==="
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEDEBUG=-all
EXE="$(find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' -not -iname '*update*' 2>/dev/null | head -n 1)"
if [[ -z "$EXE" ]]; then
  # First click: download and install Ironbeam, then start it
  notify-send -i office-chart-line "Setting up Ironbeam" \
    "Only once, takes a few minutes. Then it starts by itself." || true
  ironbeam-install || exit 1
  EXE="$(find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' -not -iname '*update*' 2>/dev/null | head -n 1)"
  if [[ -z "$EXE" ]]; then
    notify-send -u critical "Ironbeam" "Installation not finished. Click it in the dock again." || true
    exit 1
  fi
fi
protokoll "IRONBEAM started"
cd "$(dirname "$EXE")"
exec wine "$EXE"
