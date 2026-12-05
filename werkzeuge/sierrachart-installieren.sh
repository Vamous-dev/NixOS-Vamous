# sierrachart-installieren [ORDNER]
#
#   sierrachart-installieren
#       → lädt den offiziellen Sierra-Chart-Installer selbst und startet ihn.
#         (Passiert auch automatisch beim ersten Klick auf Sierra Chart im Dock.)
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
  # Halbfertige Installation (ohne Programmdatei) beiseite legen, damit neu begonnen wird
  if [[ -d "$ZIEL" && ! -f "$ZIEL/SierraChart_64.exe" && ! -f "$ZIEL/SierraChart.exe" ]]; then
    mv "$ZIEL" "$ZIEL.unvollstaendig-$(date +%Y%m%d-%H%M)"
  fi
  # Offizieller Installer von sierrachart.com (fester Name, immer die neueste Version).
  # WICHTIG: Er liegt IN Laufwerk C:. Der Installer schlägt als Ziel "<Laufwerk>:\SierraChart"
  # vor, und zwar auf dem Laufwerk, von dem er gestartet wurde. Lag er außerhalb,
  # war das Z:\SierraChart (= Linux-Wurzel, nicht beschreibbar) → Abbruch bei 14 %.
  INSTALLER="$WINEPREFIX/drive_c/SierraChartFileDownloader.exe"
  geladen=0
  for server in download2 download1 download3 www; do
    if curl -fsSL --retry 2 --max-time 300 -o "$INSTALLER" \
      "https://$server.sierrachart.com/downloads/SierraChartFileDownloader.exe"; then
      geladen=1; break
    fi
  done
  if [[ "$geladen" != 1 ]]; then
    # Notlösung: selbst geladener Installer im Ordner Downloads
    INSTALLER="$(find "$HOME/Downloads" "$HOME/Download" -maxdepth 1 -iname '*sierra*.exe' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2-)"
  fi
  if [[ -z "$INSTALLER" || ! -s "$INSTALLER" ]]; then
    rot "Der Sierra-Chart-Installer ließ sich nicht laden (Internet?)."
    notify-send -u critical "Sierra Chart" "Download ging nicht. Internet prüfen und nochmal im Dock anklicken." || true
    exit 1
  fi
  info "Starte Installer: $INSTALLER"
  echo "Im Installer einfach den vorgeschlagenen Ordner C:\\SierraChart lassen."
  notify-send -i office-chart-line "Sierra Chart wird installiert" \
    "Im Fenster des Installers den Ordner C:\\SierraChart lassen und bestätigen." || true
  protokoll "SIERRACHART: Installer gestartet ($INSTALLER)"
  cd "$WINEPREFIX/drive_c"
  wine 'C:\SierraChartFileDownloader.exe' || true
  # Falls doch ein anderer Ordner gewählt wurde: dorthin verknüpfen, damit der Start klappt
  if [[ ! -f "$ZIEL/SierraChart_64.exe" && ! -f "$ZIEL/SierraChart.exe" ]]; then
    gefunden="$(find "$WINEPREFIX/drive_c" -maxdepth 4 \( -name SierraChart_64.exe -o -name SierraChart.exe \) -printf '%h\n' 2>/dev/null | head -n 1)"
    if [[ -n "$gefunden" && "$gefunden" != "$ZIEL" ]]; then
      rm -rf "$ZIEL"; ln -s "$gefunden" "$ZIEL"
    fi
  fi
  if [[ ! -f "$ZIEL/SierraChart_64.exe" && ! -f "$ZIEL/SierraChart.exe" ]]; then
    rot "Sierra Chart ist noch nicht vollständig installiert."
    echo "   Einfach nochmal im Dock auf Sierra Chart klicken, es beginnt sauber von vorn."
    exit 1
  fi
fi

# (Startmenü- und Dock-Eintrag "Sierra Chart" liefert das System selbst.)
gruen "✅ Fertig. Sierra Chart findest du im Startmenü (Suche: 'Sierra')."
echo "   Mehr Tipps: ~/nixos-config/anleitung/06-sierra-chart.md"
