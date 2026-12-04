# ironbeam-installieren
# Installiert die Ironbeam-Windows-App in einer EIGENEN Wine-Umgebung
# (getrennt von Sierra Chart, damit sich beide nie gegenseitig stören).
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEARCH=win64
export WINEDEBUG=-all

if [[ ! -d "$WINEPREFIX" ]]; then
  info "Richte eigene Windows-Umgebung für Ironbeam ein (einmalig, 2–5 Minuten) ..."
  wineboot --init
  winetricks -q win10 corefonts tahoma || gelb "Schriften/Windows-Version nicht gesetzt (Internet?). Später nochmal ausführen."
  protokoll "IRONBEAM: Wine-Umgebung angelegt"
fi

INSTALLER="$(find "$HOME/Downloads" "$HOME/Download" -maxdepth 1 \( -iname '*ironbeam*.exe' -o -iname '*ironbeam*.msi' \) -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2-)"
if [[ -z "$INSTALLER" ]]; then
  gelb "Kein Ironbeam-Installer im Ordner Downloads gefunden."
  echo "Ich öffne die Ironbeam-Webseite. Dort den Windows-Download speichern"
  echo "(in 'Downloads') und diesen Befehl nochmal ausführen."
  xdg-open "https://www.ironbeam.com/" >/dev/null 2>&1 || true
  exit 1
fi

info "Starte Installer: $INSTALLER"
protokoll "IRONBEAM: Installer gestartet ($INSTALLER)"
if [[ "$INSTALLER" == *.msi || "$INSTALLER" == *.MSI ]]; then
  wine msiexec /i "$INSTALLER" || true
else
  wine "$INSTALLER" || true
fi

mkdir -p "$HOME/.local/share/applications"
cat >"$HOME/.local/share/applications/ironbeam.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Ironbeam
Comment=Ironbeam Trading (läuft über Wine)
Exec=ironbeam-starten
Icon=office-chart-line
Categories=Office;Finance;
DESKTOP
gruen "✅ Fertig. Ironbeam steht im Startmenü."
echo "   Notfall: Ironbeam gibt es auch im Browser (Web-Plattform, Link auf ironbeam.com)."
