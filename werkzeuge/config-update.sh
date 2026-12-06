# config-update   (also: nixos-config-update, old name: config-uebernehmen)
# ONE command for a new config version from Claude. Just save the ZIP somewhere
# in Documents (or Downloads), then type  config-update . It does everything:
#   1. finds the newest nixos-config*.zip (also in subfolders, also "nixos-config (2).zip")
#   2. imports it (hardware, login name and your own changes stay)
#   3. builds and switches to the new system (system-apply)
#   4. uploads every new commit to GitHub (system-backup)
dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
[[ -n "$dok" && "$dok" != "$HOME" ]] || dok="$HOME/Dokumente"
orte=()
for o in "$dok" "$HOME/Dokumente" "$HOME/Documents" "$HOME/Downloads"; do
  [[ -d "$o" ]] && orte+=("$o")
done
zip=""
if [[ ${#orte[@]} -gt 0 ]]; then
  zip="$(find "${orte[@]}" -maxdepth 4 -type f -iname 'nixos-config*.zip' ! -iname '*github*' \
          -printf '%T@\t%p\n' 2>/dev/null | sort -rn | head -n 1 | cut -f2-)"
fi
if [[ -z "$zip" ]]; then
  rot "❌ No nixos-config.zip found in Documents or Downloads."
  echo "   Save Claude's ZIP in  $dok  and run this again."
  exit 1
fi
info "Newest config ZIP: $zip  ($(date -r "$zip" '+%d.%m. %H:%M'))"
rm -rf /tmp/neu && mkdir -p /tmp/neu
if ! unzip -q "$zip" -d /tmp/neu; then
  rot "❌ The ZIP is damaged (download not finished?). Download it again."; exit 1
fi
if [[ ! -f /tmp/neu/nixos-config/zip-import.sh && ! -f /tmp/neu/nixos-config/zip-uebernehmen.sh ]]; then
  rot "❌ That ZIP doesn't look like a config."; exit 1
fi
alt_version="$(config_version)"
neu_version="$(sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' /tmp/neu/nixos-config/CHANGELOG.md | head -n 1)"
info "Installed: $alt_version   →   ZIP: ${neu_version:-?}"
# Only ask if the ZIP is OLDER than what is installed (e.g. an old download)
if [[ -n "$neu_version" && "$alt_version" != "?" ]] \
  && [[ "$(printf '%s\n%s\n' "$neu_version" "$alt_version" | sort -V | head -n 1)" == "$neu_version" ]] \
  && [[ "$neu_version" != "$alt_version" ]]; then
  gelb "⚠ The ZIP is OLDER than your system."
  frage "Install the older version anyway?" || exit 0
fi
protokoll "CONFIG-UPDATE: $zip (${neu_version:-?})"
export CONFIG_UPDATE=1
if [[ -f /tmp/neu/nixos-config/zip-import.sh ]]; then
  bash /tmp/neu/nixos-config/zip-import.sh || { rot "❌ Import failed. Nothing was changed on your system."; exit 1; }
else
  bash /tmp/neu/nixos-config/zip-uebernehmen.sh || { rot "❌ Import failed. Nothing was changed on your system."; exit 1; }
fi
echo
# Build, switch and upload (system-apply ends with the GitHub line)
exec /run/current-system/sw/bin/system-apply "Import config ${neu_version:-from ZIP}"
