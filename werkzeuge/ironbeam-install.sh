# ironbeam-install   (old name: ironbeam-installieren)
# Installs the Ironbeam Windows app in its OWN Wine environment
# (separate from Sierra Chart, so they never get in each other's way).
spur_an ironbeam-install
export WINEPREFIX="$HOME/.local/share/wine-ironbeam"
export WINEARCH=win64
export WINEDEBUG=-all

if [[ ! -d "$WINEPREFIX" ]]; then
  info "Setting up a Windows environment for Ironbeam (once, 2–5 minutes) ..."
  wineboot --init
  winetricks -q win10 corefonts tahoma || gelb "Fonts/Windows version not set (internet?). Run again later."
  protokoll "IRONBEAM: Wine environment created"
fi

# Official installer (link from ironbeam.com/app, fixed name)
INSTALLER="$WINEPREFIX/Ironbeam.exe"
if ! curl -fsSL --retry 2 --max-time 300 -o "$INSTALLER" "https://secure.ironbeam.com/downloads/Ironbeam.exe"; then
  # Fallback: installer you downloaded yourself into Downloads
  INSTALLER="$( { find "$HOME/Downloads" "$HOME/Dokumente" -maxdepth 2 \( -iname '*ironbeam*.exe' -o -iname '*ironbeam*.msi' \) -printf '%T@ %p\n' 2>/dev/null || true; } | sort -nr | head -n 1 | cut -d' ' -f2-)"
fi
if [[ -z "$INSTALLER" || ! -s "$INSTALLER" ]]; then
  rot "Couldn't download the Ironbeam installer (internet?)."
  notify-send -u critical "Ironbeam" "Download failed. Check the internet and click it in the dock again." || true
  exit 1
fi
notify-send -i office-chart-line "Installing Ironbeam" "Just confirm in the installer window." || true

info "Starting installer: $INSTALLER"
protokoll "IRONBEAM: installer started ($INSTALLER)"
cd "$WINEPREFIX/drive_c" # installers should work on drive C:, not Z:
if [[ "$INSTALLER" == *.msi || "$INSTALLER" == *.MSI ]]; then
  wine msiexec /i "$INSTALLER" || true
else
  wine "$INSTALLER" || true
fi

# (The system provides the menu and dock entry "Ironbeam" itself.)
gruen "✅ Done. Ironbeam is in the start menu."
echo "   Emergency: Ironbeam also runs in the browser (web platform, link on ironbeam.com)."
