# ironbeam-stop
# Closes Ironbeam completely, including hanging invisible parts in Wine.
# Use it when Ironbeam hangs or shows an error, then click Ironbeam in the dock again.
spur_an ironbeam-stop
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
wineserver -k 2>/dev/null || true
protokoll "IRONBEAM: stopped with ironbeam-stop"
gruen "✅ Ironbeam closed. Click it in the dock to start it again."
