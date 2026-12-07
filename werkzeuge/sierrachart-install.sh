# sierrachart-install [FOLDER]   (old name: sierrachart-installieren)
#
#   sierrachart-install
#       → downloads the official Sierra Chart installer and starts it.
#         (Also happens automatically on the first click on Sierra Chart in the dock.)
#   sierrachart-install "/run/media/nutzer/Windows/SierraChart"
#       → takes over your COMPLETE Sierra Chart folder from Windows
#         (chartbooks, settings, hotkeys, data).
spur_an sierrachart-install
export WINEPREFIX="$HOME/.local/share/wine-sierrachart"
export WINEARCH=win64
export WINEDEBUG=-all
ZIEL="$WINEPREFIX/drive_c/SierraChart"

if [[ ! -d "$WINEPREFIX" ]]; then
  info "Setting up a Windows environment for Sierra Chart (once, about 2–5 minutes) ..."
  protokoll "SIERRACHART: Wine environment created"
  wineboot --init
  winetricks -q win10 || gelb "Couldn't set the Windows version (usually harmless)."
  winetricks -q corefonts tahoma || gelb "Couldn't download fonts (internet?). Run again later."
fi

# The Sierra installer insists on Z:\SierraChart (greyed out, can't be changed).
# In Wine, Z: is the Linux root "/", which is read-only → "Failed to open the file".
# So in THIS Wine environment, Z: points to drive C: instead. Z:\SierraChart and
# C:\SierraChart are then the same writable folder. (Sierra Chart doesn't need
# access to the Linux root; your files stay reachable via "My Documents".)
if [[ "$(readlink "$WINEPREFIX/dosdevices/z:" 2>/dev/null)" != "../drive_c" ]]; then
  wineserver -k 2>/dev/null || true
  mkdir -p "$WINEPREFIX/dosdevices"
  ln -sfn ../drive_c "$WINEPREFIX/dosdevices/z:"
  protokoll "SIERRACHART: drive Z: now points to C: (installer fix)"
fi

if [[ $# -ge 1 ]]; then
  QUELLE="$1"
  if [[ ! -d "$QUELLE" ]]; then
    rot "The folder '$QUELLE' doesn't exist."
    echo "Tip: click the Windows drive on the left in the file manager (Dolphin), then drag"
    echo "the SierraChart folder into the terminal – the path is pasted automatically."
    exit 1
  fi
  if [[ -d "$ZIEL" ]]; then
    gelb "There is already a Sierra Chart installation. It will be saved to:"
    echo "   $ZIEL.alt-$(date +%Y%m%d-%H%M)"
    frage "Continue?" || exit 0
    mv "$ZIEL" "$ZIEL.alt-$(date +%Y%m%d-%H%M)"
  fi
  info "Copying Sierra Chart from '$QUELLE' ... (can take a while with lots of data)"
  cp -a "$QUELLE" "$ZIEL"
  protokoll "SIERRACHART: folder taken over from $QUELLE"
else
  # Move a half-finished install (no program file) aside so it starts fresh
  if [[ -d "$ZIEL" && ! -f "$ZIEL/SierraChart_64.exe" && ! -f "$ZIEL/SierraChart.exe" ]]; then
    mv "$ZIEL" "$ZIEL.unvollstaendig-$(date +%Y%m%d-%H%M)"
  fi
  # Offizieller Installer von sierrachart.com (fester Name, immer die neueste Version).
  # Er liegt in Laufwerk C:. Ziel ist C:\SierraChart (= Z:\SierraChart, siehe oben).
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
    INSTALLER="$( { find "$HOME/Downloads" "$HOME/Dokumente" -maxdepth 2 -iname '*sierra*.exe' -printf '%T@ %p\n' 2>/dev/null || true; } | sort -nr | head -n 1 | cut -d' ' -f2-)"
  fi
  if [[ -z "$INSTALLER" || ! -s "$INSTALLER" ]]; then
    rot "Couldn't download the Sierra Chart installer."
    echo "   The download page opens in the browser: download the installer into Downloads,"
    echo "   then click Sierra Chart in the dock again."
    notify-send -u critical "Sierra Chart" "Download failed. Download the installer on the page that opens (into Downloads), then click Sierra Chart again." || true
    xdg-open "https://www.sierrachart.com/index.php?page=doc/SierraChartDownload.php" >/dev/null 2>&1 || true
    exit 1
  fi
  info "Starting installer: $INSTALLER"
  echo "In the installer just click Install and wait until it says done."
  notify-send -i office-chart-line "Installing Sierra Chart" \
    "In the installer window click Install and wait." || true
  protokoll "SIERRACHART: installer started ($INSTALLER)"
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
    rot "Sierra Chart is not fully installed yet."
    echo "   Just click Sierra Chart in the dock again, it starts cleanly from scratch."
    exit 1
  fi
fi

# (The system provides the menu and dock entry "Sierra Chart" itself.)
gruen "✅ Done. Sierra Chart is in the start menu (search: 'Sierra')."
echo "   More tips: ~/nixos-config/anleitung/06-sierra-chart.md"
