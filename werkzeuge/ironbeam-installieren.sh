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

# Offizieller Installer (Link von ironbeam.com/app, fester Name)
INSTALLER="$WINEPREFIX/Ironbeam.exe"
if ! curl -fsSL --retry 2 --max-time 300 -o "$INSTALLER" "https://secure.ironbeam.com/downloads/Ironbeam.exe"; then
  # Notlösung: selbst geladener Installer im Ordner Downloads
  INSTALLER="$(find "$HOME/Downloads" "$HOME/Download" -maxdepth 1 \( -iname '*ironbeam*.exe' -o -iname '*ironbeam*.msi' \) -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2-)"
fi
if [[ -z "$INSTALLER" || ! -s "$INSTALLER" ]]; then
  rot "Der Ironbeam-Installer ließ sich nicht laden (Internet?)."
  notify-send -u critical "Ironbeam" "Download ging nicht. Internet prüfen und nochmal im Dock anklicken." || true
  exit 1
fi
notify-send -i office-chart-line "Ironbeam wird installiert" "Im Fenster des Installers einfach bestätigen." || true

info "Starte Installer: $INSTALLER"
protokoll "IRONBEAM: Installer gestartet ($INSTALLER)"
cd "$WINEPREFIX/drive_c" # Installer sollen auf Laufwerk C: arbeiten, nicht Z:
if [[ "$INSTALLER" == *.msi || "$INSTALLER" == *.MSI ]]; then
  wine msiexec /i "$INSTALLER" || true
else
  wine "$INSTALLER" || true
fi

# (Startmenü- und Dock-Eintrag "Ironbeam" liefert das System selbst.)
gruen "✅ Fertig. Ironbeam steht im Startmenü."
echo "   Notfall: Ironbeam gibt es auch im Browser (Web-Plattform, Link auf ironbeam.com)."
