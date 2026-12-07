# trading-icons: takes the real program icons out of the installed Sierra Chart and
# Ironbeam .exe files (as on Windows) and puts them on the dock icons, without starting
# the programs. Runs by itself with dock-reset and after system-apply.
spur_an trading-icons
info "Dock-Symbole für Sierra Chart und Ironbeam"
gefunden=0
ordner="$HOME/.local/share/wine-sierrachart/drive_c/SierraChart"
for kandidat in SierraChart_64.exe SierraChart.exe; do
  if [[ -f "$ordner/$kandidat" ]]; then
    gefunden=1
    symbol_holen "$ordner/$kandidat" sierrachart || true
    sierra_nummern || true
    if grep -qs 'icons/trading/sierrachart' "$HOME/.local/share/applications/sierrachart.desktop"; then
      gruen "Sierra Chart: echtes Symbol (Weltkugel) aktiv"
    else
      gelb "Sierra Chart: kein Symbol in $kandidat gefunden, Ersatz-Weltkugel bleibt"
    fi
    break
  fi
done
ironbeam_exe="$(find "$HOME/.local/share/wine-ironbeam/drive_c" -iname 'Ironbeam.exe' -not -path '*/Update*' 2>/dev/null | head -n 1 || true)"
if [[ -n "$ironbeam_exe" ]]; then
  gefunden=1
  symbol_holen "$ironbeam_exe" ironbeam || true
  if grep -qs 'icons/trading/ironbeam' "$HOME/.local/share/applications/ironbeam.desktop"; then
    gruen "Ironbeam: echtes Symbol aktiv"
  else
    gelb "Ironbeam: kein Symbol in der .exe gefunden, Ersatz-Symbol bleibt"
  fi
fi
if (( gefunden == 0 )); then
  gelb "Sierra Chart und Ironbeam sind noch nicht installiert (der erste Klick im Dock installiert sie)."
fi
