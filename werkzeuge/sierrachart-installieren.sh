# sierrachart-installieren [ORDNER]
#
#   sierrachart-installieren
#       → installiert Sierra Chart neu aus dem Installer im Ordner "Downloads".
#   sierrachart-installieren "/run/media/nutzer/Windows/SierraChart"
#       → übernimmt deinen KOMPLETTEN Sierra-Chart-Ordner von Windows
#         (Chartbooks, Einstellungen, Tastenkürzel, Daten).
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
export WINEARCH=win64
export WINEDEBUG=-all
ZIEL="$WINEPREFIX/drive_c/SierraChart"

if [[ ! -d "$WINEPREFIX" ]]; then
  info "Richte eine eigene Windows-Umgebung für Sierra Chart ein (einmalig, ca. 2–5 Minuten) ..."
  protokoll "SIERRACHART: Wine-Umgebung angelegt"
  wineboot --init
  winetricks -q win10 || gelb "Windows-Version konnte nicht gesetzt werden (meist unkritisch)."
  winetricks -q corefonts tahoma || gelb "Schriften konnten nicht geladen werden (Internet?). Später nochmal ausführen."
fi

if [[ $# -ge 1 ]]; then
  QUELLE="$1"
  if [[ ! -d "$QUELLE" ]]; then
    rot "Den Ordner '$QUELLE' gibt es nicht."
    echo "Tipp: Windows-Laufwerk im Dateimanager (Dolphin) links anklicken, dann den"
    echo "Ordner SierraChart ins Terminal ziehen – der Pfad wird automatisch eingefügt."
    exit 1
  fi
  if [[ -d "$ZIEL" ]]; then
    gelb "Es gibt schon eine Sierra-Chart-Installation. Sie wird gesichert nach:"
    echo "   $ZIEL.alt-$(date +%Y%m%d-%H%M)"
    frage "Weitermachen?" || exit 0
    mv "$ZIEL" "$ZIEL.alt-$(date +%Y%m%d-%H%M)"
  fi
  info "Kopiere Sierra Chart von '$QUELLE' ... (kann bei vielen Daten dauern)"
  cp -a "$QUELLE" "$ZIEL"
  protokoll "SIERRACHART: Ordner übernommen aus $QUELLE"
else
  INSTALLER="$(find "$HOME/Downloads" "$HOME/Download" -maxdepth 1 -iname '*sierra*.exe' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2-)"
  if [[ -z "$INSTALLER" ]]; then
    gelb "Ich finde keinen Sierra-Chart-Installer im Ordner Downloads."
    echo "Ich öffne jetzt die Sierra-Chart-Webseite. Dort oben auf 'Download' klicken,"
    echo "die .exe-Datei in 'Downloads' speichern und diesen Befehl nochmal ausführen."
    xdg-open "https://www.sierrachart.com/" >/dev/null 2>&1 || true
    exit 1
  fi
  info "Starte Installer: $INSTALLER"
  echo "Im Installer einfach den vorgeschlagenen Ordner C:\\SierraChart lassen."
  protokoll "SIERRACHART: Installer gestartet ($INSTALLER)"
  wine "$INSTALLER" || true
fi

# Startmenü-Eintrag anlegen
mkdir -p "$HOME/.local/share/applications"
cat >"$HOME/.local/share/applications/sierrachart.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Sierra Chart
Comment=Trading-Plattform (läuft über Wine)
Exec=sierrachart-starten
Icon=office-chart-line
Categories=Office;Finance;
StartupWMClass=sierrachart_64.exe
DESKTOP

gruen "✅ Fertig. Sierra Chart findest du im Startmenü (Suche: 'Sierra')."
echo "   Mehr Tipps: ~/nixos-config/anleitung/06-sierra-chart.md"
