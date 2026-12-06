# config-update
# Takes a new config version from Claude in one step:
# finds the newest nixos-config*.zip (Documents/NixOS-Configs, Documents, Downloads),
# unpacks it, imports it (hardware and username stay) and applies it.
# Old name: config-uebernehmen
dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
[[ -n "$dok" && "$dok" != "$HOME" ]] || dok="$HOME/Dokumente"
zip="$(find "$dok/NixOS-Configs" "$dok" "$HOME/Downloads" -maxdepth 1 -type f -iname 'nixos-config*.zip' \
        ! -iname '*github*' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -n 1 | cut -d' ' -f2-)"
if [[ -z "$zip" ]]; then
  rot "❌ No nixos-config.zip found."
  echo "   Save Claude's ZIP in  $dok/NixOS-Configs  and run this again."
  exit 1
fi
info "Found: $zip  ($(date -r "$zip" '+%d.%m. %H:%M'))"
rm -rf /tmp/neu && mkdir -p /tmp/neu
unzip -q "$zip" -d /tmp/neu
if [[ ! -f /tmp/neu/nixos-config/zip-import.sh && ! -f /tmp/neu/nixos-config/zip-uebernehmen.sh ]]; then
  rot "❌ That ZIP doesn't look like a config."; exit 1
fi
neu_version="$(sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' /tmp/neu/nixos-config/CHANGELOG.md | head -n 1)"
echo "   Installed now: $(config_version)   →   in the ZIP: ${neu_version:-?}"
frage "Import and apply this version?" || exit 0
if [[ -f /tmp/neu/nixos-config/zip-import.sh ]]; then
  bash /tmp/neu/nixos-config/zip-import.sh || exit 1
else
  bash /tmp/neu/nixos-config/zip-uebernehmen.sh || exit 1
fi
exec /run/current-system/sw/bin/system-apply "Import config ${neu_version:-from ZIP}"
