# ironbeam-starten
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEDEBUG=-all
EXE="$(find "$WINEPREFIX/drive_c" -iname '*ironbeam*.exe' -not -iname '*unins*' -not -iname '*setup*' -not -iname '*update*' 2>/dev/null | head -n 1)"
if [[ -z "$EXE" ]]; then
  rot "Ironbeam ist noch nicht installiert. Bitte zuerst:  ironbeam-installieren"
  exit 1
fi
protokoll "IRONBEAM gestartet"
cd "$(dirname "$EXE")"
exec wine "$EXE"
