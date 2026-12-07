# sierrachart-install [FOLDER]   (old name: sierrachart-installieren)
#
#   sierrachart-install
#       → downloads the newest official Sierra Chart zip and unpacks it into
#         C:\SierraChart (no installer window, nothing to click).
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

# Older versions (4.69–4.80) pointed drive Z: at drive C: as an installer workaround.
# It did not help (the installer still could not create its folders) and two drives on
# one folder confuse Wine. Put Z: back to the Wine default (the Linux root "/").
if [[ "$(readlink "$WINEPREFIX/dosdevices/z:" 2>/dev/null)" == "../drive_c" ]]; then
  wineserver -k 2>/dev/null || true
  ln -sfn / "$WINEPREFIX/dosdevices/z:"
  protokoll "SIERRACHART: drive Z: back to default (/)"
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
  # Install WITHOUT the graphical installer: Sierra Chart's own "Zip Installer"
  # (sierrachart.com → Software Download → Zip Installer). Sierra Chart recommends it
  # for Wine/Crossover because its normal installer often fails there with
  # "Failed to open the file ... Windows error code 3" – exactly what happened here.
  # The zip is simply unpacked into C:\SierraChart, then SierraChart_64.exe is started.
  ZIP="$WINEPREFIX/drive_c/SierraChart-download.zip"
  geladen=0
  info "Looking up the newest Sierra Chart version ..."
  version="$(curl -fsSL --retry 2 --max-time 60 \
      "https://www.sierrachart.com/index.php?page=doc/SCZipInstallerList.php" 2>/dev/null \
    | grep -oE 'SierraChart[0-9]{4}\.zip' | grep -oE '[0-9]{4}' | sort -n | tail -n 1 || true)"
  if [[ -n "$version" ]]; then
    info "Downloading Sierra Chart $version (about 50 MB) ..."
    for server in download2 download1; do
      if curl -fSL --retry 2 --max-time 900 -o "$ZIP" \
        "https://$server.sierrachart.com//downloads/ZipFiles/SierraChart$version.zip" \
        && unzip -tq "$ZIP" >/dev/null 2>&1; then
        geladen=1; break
      fi
    done
  fi
  if [[ "$geladen" != 1 ]]; then
    # Fallback: a Sierra Chart zip you downloaded yourself (Downloads or Dokumente)
    ZIP="$( { find "$HOME/Downloads" "$HOME/Dokumente" -maxdepth 2 -iname 'SierraChart*.zip' -printf '%T@ %p\n' 2>/dev/null || true; } | sort -nr | head -n 1 | cut -d' ' -f2-)"
    if [[ -n "$ZIP" ]] && unzip -tq "$ZIP" >/dev/null 2>&1; then
      geladen=1
      info "Using your downloaded zip: $ZIP"
    fi
  fi
  if [[ "$geladen" != 1 ]]; then
    rot "Couldn't download Sierra Chart."
    echo "   The Zip Installer page opens in the browser: download the TOP zip file"
    echo "   (SierraChartXXXX.zip) into Downloads, then click Sierra Chart in the dock again."
    notify-send -u critical "Sierra Chart" "Download failed. Download the top zip on the page that opens (into Downloads), then click Sierra Chart again." || true
    xdg-open "https://www.sierrachart.com/index.php?page=doc/SCZipInstallerList.php" >/dev/null 2>&1 || true
    exit 1
  fi
  protokoll "SIERRACHART: zip ready ($ZIP, version ${version:-own download})"

  info "Unpacking Sierra Chart into C:\\SierraChart ..."
  ENTPACKT="$WINEPREFIX/drive_c/SierraChart-entpacken"
  rm -rf "$ENTPACKT"
  mkdir -p "$ENTPACKT"
  unzip -q -o "$ZIP" -d "$ENTPACKT"
  # The program folder is the one containing SierraChart_64.exe (zip with or without subfolder)
  quelle="$(find "$ENTPACKT" -maxdepth 3 \( -iname SierraChart_64.exe -o -iname SierraChart.exe \) -printf '%h\n' | head -n 1 || true)"
  if [[ -z "$quelle" ]]; then
    rot "The zip contains no SierraChart_64.exe – unexpected. Run 'trading-log' and send it to Claude."
    protokoll "SIERRACHART: zip without program file"
    exit 1
  fi
  mkdir -p "$ZIEL"
  cp -a "$quelle"/. "$ZIEL"/
  rm -rf "$ENTPACKT"
  [[ "$ZIP" == "$WINEPREFIX"/* ]] && rm -f "$ZIP"
  protokoll "SIERRACHART: installed from zip into $ZIEL"

  if [[ ! -f "$ZIEL/SierraChart_64.exe" && ! -f "$ZIEL/SierraChart.exe" ]]; then
    rot "Sierra Chart is not fully installed yet."
    echo "   Just click Sierra Chart in the dock again, it starts cleanly from scratch."
    exit 1
  fi
  gelb "Once in Sierra Chart (required for Linux by Sierra Chart):"
  echo "   Global Settings → Sierra Chart Server Settings → General → Special →"
  echo "   'Use Single Network Receive Buffer for Linux Compatibility' = Yes"
  notify-send -t 0 -i office-chart-line "Sierra Chart installed – one setting once" \
    "Global Settings → Sierra Chart Server Settings → General → Special → 'Use Single Network Receive Buffer for Linux Compatibility' = Yes" || true
fi

# (The system provides the menu and dock entry "Sierra Chart" itself.)
gruen "✅ Done. Sierra Chart is in the start menu (search: 'Sierra')."
echo "   More tips: ~/nixos-config/anleitung/06-sierra-chart.md"
