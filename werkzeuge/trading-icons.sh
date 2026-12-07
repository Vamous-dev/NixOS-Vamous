# trading-icons: takes the real program icons out of the installed Sierra Chart and
# Ironbeam .exe files (as on Windows) and puts them on the dock icons, without starting
# the programs. Runs by itself with dock-reset and after system-apply.
spur_an trading-icons
info "Dock icons for Sierra Chart and Ironbeam"
gefunden=0
ordner="$HOME/.local/share/wine-sierrachart/drive_c/SierraChart"
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ordner/$kandidat" ]]; then
    gefunden=1
    symbol_holen "$ordner/$kandidat" sierrachart || true
    sierra_nummern || true
    if [[ -s "$HOME/.local/share/icons/trading/sierrachart-v2.png" ]]; then
      gruen "Sierra Chart: real icon in use"
    else
      gelb "Sierra Chart: no icon found in $kandidat"
    fi
    break
  fi
done
ironbeam_exe="$(find "$HOME/.local/share/wine-ironbeam/drive_c" -iname 'Ironbeam.exe' -not -path '*/Update*' 2>/dev/null | head -n 1 || true)"
if [[ -n "$ironbeam_exe" ]]; then
  gefunden=1
  symbol_holen "$ironbeam_exe" ironbeam || true
  if [[ -s "$HOME/.local/share/icons/trading/ironbeam-v2.png" ]]; then
    gruen "Ironbeam: real icon in use"
  else
    gelb "Ironbeam: no icon found"
  fi
fi
if (( gefunden == 0 )); then
  rot "Neither Sierra Chart nor Ironbeam is installed yet (first click in the dock installs them)."
fi
