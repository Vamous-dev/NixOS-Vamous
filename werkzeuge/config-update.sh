# config-update   (also: nixos-config-update, old name: config-uebernehmen)
# ONE command for a new config version from Claude. Just save the ZIP somewhere
# in Documents (or Downloads), then type  config-update . It does everything:
#   1. finds the config ZIP with the highest version (also in subfolders,
#      also "nixos-config (2).zip"); old copies are ignored
#   2. imports it (hardware, login name and your own changes stay)
#   3. builds and switches to the new system (system-apply)
#   4. uploads every new commit to GitHub (system-backup)
schutz_vor_fensterende
dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
[[ -n "$dok" && "$dok" != "$HOME" ]] || dok="$HOME/Dokumente"
orte=()
for o in "$dok" "$HOME/Dokumente" "$HOME/Documents" "$HOME/Downloads"; do
  [[ -d "$o" ]] && orte+=("$o")
done
# Every config ZIP with its version; the HIGHEST version wins (an old copy can never
# win just because it was saved later). Same version: the newest file wins.
liste="$(mktemp)"
if [[ ${#orte[@]} -gt 0 ]]; then
  while IFS= read -r -d '' z; do
    v="$(unzip -p "$z" nixos-config/CHANGELOG.md 2>/dev/null | sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' | head -n 1 || true)"
    if [[ -n "$v" ]]; then printf '%s\t%s\t%s\n' "$v" "$(stat -c %Y "$z")" "$z" >>"$liste"; fi
  done < <(find "${orte[@]}" -maxdepth 4 -type f -iname 'nixos-config*.zip' ! -iname '*github*' -print0 2>/dev/null)
fi
zip="$(sort -t $'\t' -k1,1V -k2,2n "$liste" | tail -n 1 | cut -f3-)"
zip_version="$(sort -t $'\t' -k1,1V -k2,2n "$liste" | tail -n 1 | cut -f1)"
rm -f "$liste"
# GitHub can be newer than every ZIP (Claude uploads each version there too).
# If it is, and this PC has no commits of its own, take it straight from GitHub:
# your private files (persoenlich.nix, geraete/, hardware/) are never touched.
gh_version=""
gh_da=""
if git -C "$KONFIG" remote get-url origin >/dev/null 2>&1 \
  && timeout 60 git -C "$KONFIG" fetch -q origin main 2>/dev/null; then
  gh_da=1
fi
# Claude cleaned the GitHub history once (e.g. to remove a personal name): then this PC
# and GitHub have the same files but different commits. If the files of this PC are
# exactly a state that exists on GitHub (no own changes), move onto GitHub's clean
# history. The old local history stays as a branch on this PC and is never uploaded.
if [[ -n "$gh_da" ]] \
  && ! git -C "$KONFIG" merge-base --is-ancestor HEAD origin/main 2>/dev/null \
  && ! git -C "$KONFIG" merge-base --is-ancestor origin/main HEAD 2>/dev/null \
  && [[ -z "$(git -C "$KONFIG" status --porcelain --untracked-files=no 2>/dev/null)" ]]; then
  baum="$(git -C "$KONFIG" rev-parse 'HEAD^{tree}')"
  gleich="$(git -C "$KONFIG" log -n 500 --format='%H %T' origin/main | awk -v t="$baum" '$2 == t { print $1; exit }')"
  if [[ -n "$gleich" ]]; then
    alt="local-before-$(date +%Y%m%d-%H%M)"
    git -C "$KONFIG" branch -f "$alt" HEAD
    git -C "$KONFIG" reset -q --hard "$gleich"
    gruen "✓ GitHub's cleaned history taken over (same files, new commits)."
    echo "  (Old local history kept as branch $alt on this PC, it is never uploaded.)"
    protokoll "CONFIG-UPDATE: cleaned GitHub history taken over, old history in $alt"
  fi
fi
if [[ -n "$gh_da" ]] \
  && ! git -C "$KONFIG" merge-base --is-ancestor origin/main HEAD 2>/dev/null \
  && git -C "$KONFIG" merge-base --is-ancestor HEAD origin/main 2>/dev/null; then
  gh_version="$(git -C "$KONFIG" show origin/main:CHANGELOG.md 2>/dev/null | sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' | head -n 1)"
fi
if [[ -n "$gh_version" ]] && { [[ -z "$zip" ]] || [[ "$(printf '%s\n%s\n' "$gh_version" "$zip_version" | sort -V | tail -n 1)" == "$gh_version" ]]; }; then
  info "GitHub has a newer version: $(config_version)  →  $gh_version  (taken from GitHub, no ZIP needed)"
  if ! git -C "$KONFIG" merge -q --ff-only origin/main; then
    rot "❌ Couldn't take over the GitHub version (local changes in the way?)."
    echo "   Your files were not changed. Show Claude:  git -C $KONFIG status"
    exit 1
  fi
  protokoll "CONFIG-UPDATE: GitHub $gh_version"
  export CONFIG_UPDATE=1
  exec /run/current-system/sw/bin/system-apply "Take over config $gh_version from GitHub"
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
# Never go back to an older version by accident
if [[ -n "$neu_version" && "$alt_version" != "?" && "$neu_version" != "$alt_version" ]] \
  && [[ "$(printf '%s\n%s\n' "$neu_version" "$alt_version" | sort -V | head -n 1)" == "$neu_version" ]]; then
  gelb "Nothing to do: the newest ZIP ($neu_version) is older than your system ($alt_version)."
  echo "   Save the new ZIP from Claude in Documents and run this again."
  exit 0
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
