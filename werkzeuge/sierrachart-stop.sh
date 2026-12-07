# sierrachart-stop
# Closes Sierra Chart completely, including hanging invisible parts in Wine.
# Use it when Sierra Chart doesn't show a window or doesn't react, then click it in the dock again.
spur_an sierrachart-stop
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
if pgrep -f -i 'SierraChart_64\.exe|SierraChart\.exe' >/dev/null 2>&1; then
  gelb "Sierra Chart is running – it will be closed now (unsaved chartbook changes are lost)."
  frage "Continue?" || exit 0
fi
wineserver -k 2>/dev/null || true
protokoll "SIERRACHART: stopped with sierrachart-stop"
gruen "✅ Sierra Chart closed. Click it in the dock to start it again."
