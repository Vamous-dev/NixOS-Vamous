# ── Shared helpers for all system-* commands ──
KONFIG="${NIXOS_KONFIG:-$HOME/nixos-config}"
PROTOKOLL_ORDNER="$HOME/.local/state/nixos-config"
PROTOKOLL="$PROTOKOLL_ORDNER/protokoll.log"
# Which machine is this? (name of its private file in geraete/)
GERAET="$(cat /etc/nixos-geraet 2>/dev/null || echo unknown)"
mkdir -p "$PROTOKOLL_ORDNER"

gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }
info() { printf '\033[1;34m▶ %s\033[0m\n' "$*"; }

# Writes a line with date and time to the log.
protokoll() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$PROTOKOLL"; }

# Asks yes/no. Default is no. (y or j both mean yes)
frage() {
  local antwort
  read -r -p "$1 [y/N] " antwort
  [[ "$antwort" =~ ^[jJyY]$ ]]
}

# Version of the config (newest entry in CHANGELOG.md), e.g. 4.48
config_version() {
  local v
  v="$(sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' "$KONFIG/CHANGELOG.md" 2>/dev/null | head -n 1)"
  echo "${v:-?}"
}

# Keeps running when the terminal window closes or crashes (e.g. Wave restarts):
# SIGHUP is ignored (also by nix, nom, sudo), and all output goes through tee into
# the log, so writing to a closed window can't stop the build either.
schutz_vor_fensterende() {
  [[ -n "${NIXOS_FENSTERSCHUTZ:-}" ]] && return 0
  export NIXOS_FENSTERSCHUTZ=1
  trap '' HUP
  exec > >(tee -a --output-error=warn "$PROTOKOLL_ORDNER/letzter-befehl.log") 2>&1
}

# Git safety net: hooks that keep private files and your login name out of
# every commit and every upload (werkzeuge/git-hooks).
git_schutz_einbauen() {
  local h
  [[ -d "$KONFIG/.git/hooks" ]] || return 0
  for h in pre-commit pre-push; do
    if [[ -f "$KONFIG/werkzeuge/git-hooks/$h" ]] && ! cmp -s "$KONFIG/werkzeuge/git-hooks/$h" "$KONFIG/.git/hooks/$h"; then
      cp "$KONFIG/werkzeuge/git-hooks/$h" "$KONFIG/.git/hooks/$h" && chmod +x "$KONFIG/.git/hooks/$h"
    fi
  done
}

zum_ordner() {
  if [[ ! -f "$KONFIG/flake.nix" ]]; then
    rot "The configuration folder $KONFIG doesn't exist."
    echo "See anleitung/02-installation.md, step 'Konfiguration holen'."
    exit 1
  fi
  cd "$KONFIG"
  git_schutz_einbauen
}

pruefe_einrichtung() {
  if [[ ! -f "hardware/$GERAET/hardware-configuration.nix" ]]; then
    rot "Unknown machine '$GERAET'. Please run einrichten.sh."
    exit 1
  fi
  if grep -q "PLATZHALTER-HARDWARE" "hardware/$GERAET/hardware-configuration.nix"; then
    rot "First-time setup is still missing. Please run first:"
    echo "   cd $KONFIG && ./einrichten.sh"
    exit 1
  fi
}

# Login name: PRIVATE, lives in persoenlich.nix (never on GitHub). Older setups
# had it in einstellungen.nix, which is still read as a fallback.
benutzer_lesen() {
  local n
  n="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' persoenlich.nix 2>/dev/null | head -n 1)"
  [[ -n "$n" ]] || n="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' einstellungen.nix 2>/dev/null | head -n 1)"
  echo "$n"
}
benutzer_setzen() {
  local n="$1"
  if grep -q '^  benutzername = ' persoenlich.nix; then
    sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$n\";/" persoenlich.nix
  else
    sed -i "\$s/^}\$/  benutzername = \"$n\"; # dein Anmeldename (privat)\n}/" persoenlich.nix
  fi
}

# Builds the new system (without switching to it) and shows what changes.
# The result is in $NEUES_SYSTEM afterwards. Returns 0 on success.
baue_nur() {
  git add -A
  # SAFETY: your login name must be in the configuration. Otherwise the new
  # system would remove your user and you could no longer log in.
  if [[ ! -f persoenlich.nix ]]; then
    rot "❌ STOP: persoenlich.nix is missing in $(pwd). Without it the example file would be used."
    echo "   Put it back (from the ZIP) and run this again."
    return 1
  fi
  local ich soll
  ich="$(id -un)"
  soll="$(benutzer_lesen)"
  if [[ "$ich" != "root" && "$soll" != "$ich" ]]; then
    rot "❌ STOP: the configuration says  benutzername = \"$soll\"  but you are logged in as  $ich ."
    echo "   That would break your login. Fixing it automatically now (in persoenlich.nix)."
    benutzer_setzen "$ich"
    soll="$(benutzer_lesen)"
    [[ "$soll" == "$ich" ]] || { rot "❌ Couldn't fix it. Please ask Claude."; return 1; }
    gruen "✓ benutzername = \"$ich\" set."
    git add -A
  fi
  local log="$PROTOKOLL_ORDNER/letzter-lauf.log"
  NEUES_SYSTEM="$PROTOKOLL_ORDNER/neues-system"
  rm -f "$NEUES_SYSTEM" # alter Link von früher darf nie "neues System läuft schon" vortäuschen
  info "Building the new system (this can take a few minutes) ..."
  # nom = tidy progress display instead of a wall of text
  if ! nom build "path:$KONFIG#nixosConfigurations.$GERAET.config.system.build.toplevel" \
    -o "$NEUES_SYSTEM" 2>&1 | tee "$log"; then
    return 1
  fi
  echo
  info "These programs change:"
  nvd diff /run/current-system "$NEUES_SYSTEM" 2>&1 | tee -a "$log" | tee -a "$PROTOKOLL" || true
  return 0
}

# Asks for the password RIGHT AT THE START and keeps it valid while the
# command runs. So you can walk away during the build.
passwort_vorab() {
  [[ -n "${PASSWORT_HALTER:-}" ]] && return 0
  info "Your password once, then you can walk away (switching happens by itself at the end):"
  if ! sudo -v; then
    rot "❌ Password not accepted. Please start again."
    return 1
  fi
  # refresh every 60 seconds, ends automatically with this command
  ( while kill -0 "$$" 2>/dev/null; do sudo -n -v 2>/dev/null || exit 0; sleep 60; done ) &
  PASSWORT_HALTER=$!
  trap 'kill "$PASSWORT_HALTER" 2>/dev/null || true' EXIT
}

# ── GitHub ──────────────────────────────────────────────────────────────
# Web address of the connected repository (for messages)
github_seite() {
  local u
  u="$(git remote get-url origin 2>/dev/null || true)"
  u="${u%.git}"
  echo "${u/git@github.com:/https://github.com/}"
}

# Commit author = your GitHub account, with GitHub's private noreply address.
# So the commits count as your GitHub activity without showing an e-mail address.
# Without GitHub sign-in it stays the neutral "nixos".
git_autor_setzen() {
  local login="" id=""
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    login="$(gh api user --jq .login 2>/dev/null || true)"
    id="$(gh api user --jq .id 2>/dev/null || true)"
  fi
  if [[ -n "$login" && -n "$id" ]]; then
    git config user.name "$login"
    git config user.email "$id+$login@users.noreply.github.com"
  elif [[ -z "$(git config user.email || true)" ]]; then
    git config user.name nixos
    git config user.email nixos@localhost
  fi
}

# Commits that are NOT on GitHub yet and still carry the neutral author
# (from Claude's ZIP) get your GitHub account as author. Date, content and
# message stay the same. Only touches commits that were never uploaded.
neue_commits_zuschreiben() {
  local basis="$1" name email c neu p
  name="$(git config user.name || true)"
  email="$(git config user.email || true)"
  [[ -n "$email" && "$email" != "nixos@localhost" ]] || return 0
  local -A neu_von=()
  local -a eltern bereich
  if [[ -n "$basis" ]]; then bereich=(HEAD "^$basis"); else bereich=(HEAD); fi
  local geaendert=0
  while read -r c; do
    eltern=()
    for p in $(git log -1 --format=%P "$c"); do eltern+=(-p "${neu_von[$p]:-$p}"); done
    local an="" ae="" cn="" ce=""
    if [[ "$(git log -1 --format=%ae "$c")" == "nixos@localhost" ]]; then
      an="$name"; ae="$email"; cn="$name"; ce="$email"; geaendert=1
    else
      an="$(git log -1 --format=%an "$c")"; ae="$(git log -1 --format=%ae "$c")"
      cn="$(git log -1 --format=%cn "$c")"; ce="$(git log -1 --format=%ce "$c")"
    fi
    neu="$(git log -1 --format=%B "$c" | GIT_AUTHOR_NAME="$an" GIT_AUTHOR_EMAIL="$ae" \
      GIT_AUTHOR_DATE="$(git log -1 --format=%aD "$c")" GIT_COMMITTER_NAME="$cn" \
      GIT_COMMITTER_EMAIL="$ce" GIT_COMMITTER_DATE="$(git log -1 --format=%cD "$c")" \
      git commit-tree "$(git rev-parse "$c^{tree}")" "${eltern[@]}")"
    neu_von[$c]="$neu"
  done < <(git rev-list --reverse --topo-order "${bereich[@]}")
  if [[ "$geaendert" == 1 ]]; then
    neu="${neu_von[$(git rev-parse HEAD)]}"
    # same files, only the author changed → working folder stays as it is
    [[ "$(git rev-parse "$neu^{tree}")" == "$(git rev-parse "HEAD^{tree}")" ]] \
      && git update-ref -m "author = GitHub account" HEAD "$neu"
  fi
}

# Privacy check before every upload: looks through EVERYTHING that would go to
# GitHub (file contents and commit texts) for private data. Finds it → no upload.
# Did Claude rewrite (clean) the GitHub history? Then every commit that exists only on
# this PC has a "twin" in the new history: same author time and same title, just a new
# commit id. Prints the twin of HEAD, or nothing if this PC has commits of its own.
#   zwilling_im_neuen_verlauf <repo folder> <new history, e.g. origin/main>
zwilling_im_neuen_verlauf() {
  local repo="$1" neu="$2" liste zeile kopf=""
  liste="$(git -C "$repo" log -n 3000 --format='%at %s%x09%H' "$neu" 2>/dev/null)" || return 0
  while IFS= read -r zeile; do
    [[ -n "$zeile" ]] || continue
    local treffer
    treffer="$(printf '%s\n' "$liste" | awk -F '\t' -v k="${zeile%%$'\t'*}" '$1 == k { print $2; exit }')"
    [[ -n "$treffer" ]] || return 0
    [[ -n "$kopf" ]] || kopf="$treffer"
  done < <(git -C "$repo" log --format='%at %s%x09%H' HEAD --not "$neu" 2>/dev/null)
  printf '%s' "$kopf"
}

privat_pruefen() {
  local basis="$1" muster treffer
  local -a bereich
  if [[ -n "$basis" ]]; then bereich=("$basis..HEAD"); else bereich=(HEAD); fi
  # Mega links with key, forum member numbers, webmail links,
  # private e-mail addresses,
  # Claude memory exports, notes and archives
  muster='[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}|by-uu[i]d/|mega\.(nz|io)/|member\.php\?u=|webmail\.|://mail\.[a-z0-9.-]+/mail/|/mail/INBO[X]|[A-Za-z0-9._%+-]+@(gmail|googlemail|proton|protonmail|pm|gmx|web|outlook|hotmail|yahoo|icloud|posteo|mailbox)\.(com|me|de|net|ch)'
  treffer="$( { git log -p --format='%B' "${bereich[@]}" | grep -vE '^(-|@@|diff |index |\+\+\+ )' ; } 2>/dev/null | grep -iE "$muster" | head -n 5 || true)"
  # Links that exist only in your private persoenlich.nix (not in the public
  # example) must never show up on GitHub either
  local wurzel privat_liste
  wurzel="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
  if [[ -f "$wurzel/persoenlich.nix" ]]; then
    privat_liste="$(mktemp)"
    grep -oE 'https?://[^" ]+' "$wurzel/persoenlich.nix" | sed -E 's#^https?://##; s#/+$##' | sort -u \
      | while IFS= read -r u; do
          [[ ${#u} -ge 8 ]] || continue
          grep -qF -- "$u" "$wurzel/persoenlich-beispiel.nix" 2>/dev/null || printf '%s\n' "$u"
        done >"$privat_liste"
    if [[ -s "$privat_liste" ]]; then
      treffer="$treffer$( { git log -p --format='%B' "${bereich[@]}" | grep -vE '^(-|@@|diff |index |\+\+\+ )' ; } 2>/dev/null | grep -iF -f "$privat_liste" | head -n 5 || true)"
    fi
    rm -f "$privat_liste"
  fi
  # Your machines: models, monitors, disks and your login name (private word list
  # geraete/privat-woerter.txt + benutzername from persoenlich.nix)
  local woerter
  woerter="$(mktemp)"
  grep -vE '^\s*(#|$)' "$wurzel/geraete/privat-woerter.txt" 2>/dev/null >"$woerter" || true
  local ich
  ich="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' "$wurzel/persoenlich.nix" 2>/dev/null | head -n 1)"
  [[ -n "$ich" && "$ich" != "nutzer" ]] && printf '%s\n' "$ich" >>"$woerter"
  if [[ -s "$woerter" ]]; then
    treffer="$treffer$( { git log -p --format='%B' "${bereich[@]}" | grep -vE '^(-|@@|diff |index |\+\+\+ )' ; } 2>/dev/null | grep -iwF -f "$woerter" | head -n 5 || true)"
  fi
  rm -f "$woerter"
  local dateien
  dateien="$(git log --format= --name-only "${bereich[@]}" 2>/dev/null | sort -u \
    | grep -iE '^(geraete|hardware)/|(^|/)persoenlich\.nix$|\.zip$|\.bundle$|gedaechtnis|memory\.md$|MEMORY\.md$|(^|/)Notizen/|(^|/)Obsidian/' || true)"
  if [[ -n "$treffer$dateien" ]]; then
    rot "❌ GitHub upload STOPPED: private data found in what would be uploaded:"
    [[ -n "$treffer" ]] && echo "$treffer" | cut -c1-120 | sed 's/^/   /'
    if [[ -n "$dateien" ]]; then while IFS= read -r d; do echo "   file: $d"; done <<<"$dateien"; fi
    echo "   Nothing was uploaded. Ask Claude to remove it from the history."
    protokoll "GITHUB upload stopped (private data)"
    return 1
  fi
  return 0
}

# Uploads your history to GitHub: every change is its own commit.
# persoenlich.nix is never uploaded (it is in .gitignore and is checked here again).
# Says clearly whether it worked. Returns 0 = uploaded or already up to date.
github_hochladen() {
  # PC vom Installations-Stick: holt Updates nur von GitHub, lädt nie etwas hoch
  if [[ "$(git config --bool nixos.nurHolen 2>/dev/null || true)" == "true" ]]; then return 0; fi
  # GitHub was paused while importing on an older system → connect again
  local pausiert
  pausiert="$(git config nixos.originPausiert 2>/dev/null || true)"
  if [[ -n "$pausiert" ]] && ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "$pausiert" && git config --unset nixos.originPausiert
  fi
  git remote get-url origin >/dev/null 2>&1 || return 0
  local seite fehler remote basis="" anzahl
  local -a zusatz=()
  seite="$(github_seite)"
  fehler="$(mktemp)"
  git_autor_setzen
  if [[ -n "$(git ls-files persoenlich.nix geraete hardware)" ]]; then
    git rm -r -q --cached --ignore-unmatch persoenlich.nix geraete hardware
    git commit -q -m "Keep private files private" || true
  fi
  if [[ -n "$(git log --format=%h -1 HEAD -- persoenlich.nix geraete hardware)" ]]; then
    rot "❌ GitHub upload STOPPED: private files (persoenlich.nix, geraete/, hardware/) are in the local history."
    echo "   Import the newest config ZIP with  config-update , that cleans the history."
    protokoll "GITHUB upload stopped (persoenlich.nix in history)"
    return 1
  fi
  if ! remote="$(git ls-remote origin refs/heads/main 2>"$fehler")"; then
    rot "❌ GitHub upload FAILED: GitHub not reachable or not signed in."
    sed 's/^/   /' "$fehler" | tail -n 5
    echo "   Try again later:  system-backup"
    protokoll "GITHUB upload failed (not reachable)"
    return 1
  fi
  remote="$(echo "$remote" | cut -f1)"
  if [[ -n "$remote" ]]; then
    git fetch -q origin main 2>/dev/null || true
    if git merge-base --is-ancestor "$remote" HEAD 2>/dev/null; then
      basis="$remote"
    elif git cat-file -e "$remote" 2>/dev/null \
      && { git merge-base --is-ancestor HEAD "$remote" 2>/dev/null \
        || git diff --quiet "$(git merge-base HEAD "$remote" 2>/dev/null || echo "$remote")" HEAD -- . ':!persoenlich.nix' 2>/dev/null; }; then
      # GitHub is AHEAD (Claude already uploaded newer versions) and this PC has
      # nothing of its own: nothing to upload, all good. The next config-update
      # brings the newer state to this PC.
      gruen "☁️  GitHub is already up to date (even newer than this PC): $(git log -1 --format='%h %s' "$remote")"
      echo "   $seite"
      protokoll "GITHUB already newer than this PC ($(git rev-parse --short "$remote"))"
      rm -f "$fehler"
      return 0
    elif ! git merge-base HEAD "$remote" >/dev/null 2>&1 \
      && git cat-file -e "$remote:flake.nix" 2>/dev/null \
      && git cat-file -e "$remote:einstellungen.nix" 2>/dev/null; then
      # GitHub still has the old one-commit snapshot of this config:
      # replace it once with the full history (old state stays as a local tag).
      git tag -f "github-alt-$(date +%Y%m%d-%H%M)" "$remote" >/dev/null
      info "Replacing the old GitHub snapshot with your full history ..."
      zusatz=(--force-with-lease="refs/heads/main:$remote")
    else
      rot "❌ GitHub upload STOPPED: GitHub has changes this PC doesn't have."
      echo "   Nothing was overwritten. Get the newest ZIP and run  config-update , then it uploads again."
      protokoll "GITHUB upload stopped (diverged)"
      return 1
    fi
  fi
  privat_pruefen "$basis" || return 1
  neue_commits_zuschreiben "$basis"
  if [[ "$remote" == "$(git rev-parse HEAD)" ]]; then
    gruen "☁️  GitHub is already up to date: $(git log -1 --format='%h %s')"
    echo "   $seite"
    return 0
  fi
  if [[ -n "$basis" ]]; then anzahl="$(git rev-list --count "$basis..HEAD")"; else anzahl="$(git rev-list --count HEAD)"; fi
  info "Uploading $anzahl commit(s) to GitHub ..."
  if git push "${zusatz[@]}" origin HEAD:refs/heads/main >"$fehler" 2>&1 \
    && [[ "$(git ls-remote origin refs/heads/main | cut -f1)" == "$(git rev-parse HEAD)" ]]; then
    gruen "☁️  Uploaded to GitHub: $anzahl commit(s) → $seite"
    echo "   Latest: $(git log -1 --format='%h %s')"
    protokoll "GITHUB uploaded $anzahl commit(s), now $(git rev-parse --short HEAD)"
    return 0
  fi
  rot "❌ GitHub upload FAILED. Your PC is fine, only the upload is missing."
  sed 's/^/   /' "$fehler" | tail -n 8
  echo "   Try again:  system-backup"
  protokoll "GITHUB upload failed"
  return 1
}

# Builds and switches to the system. Returns 0 on success.
baue_und_aktiviere() {
  passwort_vorab || return 1
  baue_nur || return 1
  local log="$PROTOKOLL_ORDNER/letzter-lauf.log"
  info "Switching to the new system ..."
  # Switch to the system just built (no second build as root)
  local ziel
  ziel="$(readlink -f "$NEUES_SYSTEM")"
  if ! sudo nix-env -p /nix/var/nix/profiles/system --set "$ziel" 2>&1 | tee -a "$log"; then
    return 1
  fi
  local ausgabe status
  ausgabe="$(mktemp)"
  sudo "$ziel/bin/switch-to-configuration" switch 2>&1 | tee -a "$log" "$ausgabe"
  status="${PIPESTATUS[0]}"
  if [[ "$status" == 0 ]]; then
    rm -f "$ausgabe"
    return 0
  fi
  # Exit code 4 = "switched, but some services failed". If the new system is
  # running, the update WORKED: only name the services, don't call it a failure.
  # (Example: fwupd-refresh fails because polkit restarts at the same moment.)
  if [[ "$(readlink -f /run/current-system)" == "$ziel" ]]; then
    local dienste
    dienste="$(sed -n 's/^warning: the following units failed: //p' "$ausgabe" | tail -n 1)"
    rm -f "$ausgabe"
    echo
    gelb "⚠ The new system IS running. Only these background services complained:"
    echo "   ${dienste:-(see the log)}"
    if [[ -z "$dienste" ]] || grep -qvE '^(fwupd-refresh|fstrim|logrotate|nix-gc|nix-optimise|man-db|mlocate|freetube-aktualisieren)[^,]*$' <<<"${dienste//, /$'\n'}"; then
      echo "   Details:  systemctl status ${dienste%%,*}"
    else
      echo "   That is harmless (they run again on their own later)."
    fi
    protokoll "SWITCH ok, failed services: ${dienste:-?}"
    return 0
  fi
  rm -f "$ausgabe"
  return 1
}

fehler_hilfe() {
  echo
  rot "══════════════════════════════════════════════════════════════"
  if [[ -e "${NEUES_SYSTEM:-}" && "$(readlink -f /run/current-system)" == "$(readlink -f "$NEUES_SYSTEM")" ]]; then
    rot " That didn't work completely. The NEW system is already running."
  else
    rot " That didn't work. Your running system is UNCHANGED."
  fi
  rot "══════════════════════════════════════════════════════════════"
  echo
  echo "The important error is usually at the top, marked ❌ or 'error:'."
  echo "Full output:  $PROTOKOLL_ORDNER/letzter-lauf.log"
  echo
  echo "What you can do now:"
  echo "  • Fix the typo in einstellungen.nix / geraete/$GERAET.nix, then  system-apply"
  echo "  • Throw your last change away:                          system-discard"
  if grep -qE '^[[:space:]]*kernel[[:space:]]*=[[:space:]]*"cachyos"' "$KONFIG/geraete/$GERAET.nix" 2>/dev/null \
    && grep -qi "cachyos" "$PROTOKOLL_ORDNER/letzter-lauf.log" 2>/dev/null; then
    echo
    gelb "  ⚠ The error is about the CachyOS kernel. Plan B:"
    echo "    In geraete/$GERAET.nix set  kernel = \"zen\";  and  cpuScheduler = \"lavd\";"
    echo "    then run  system-apply  (or system-update) again."
  fi
  echo "  • Help:  anleitung/05-probleme-loesen.md"
}

# Trading-Befehle: jeden Schritt in <name>-trace.log mitschreiben und bei einem
# Abbruch eine sichtbare Meldung zeigen (statt still zu verschwinden).
spur_an() {
  local name="$1"
  exec 9>>"$PROTOKOLL_ORDNER/$name-trace.log"
  BASH_XTRACEFD=9
  printf '\n=== %s %s ===\n' "$name" "$(date '+%d.%m.%Y %H:%M:%S')" >&9
  set -E -x
  # shellcheck disable=SC2154
  trap 'rc=$?; set +x; rot "Stopped: $BASH_COMMAND (line $LINENO, code $rc)"; echo "Please run trading-log and send the result to Claude."; notify-send -a "'"$name"'" -u critical "'"$name"' abgebrochen" "Bei: $BASH_COMMAND (Code $rc). Im Terminal trading-log eingeben und das Ergebnis an Claude schicken." 2>/dev/null || true' ERR
}

# Echtes Programm-Symbol aus der .exe holen (bei Sierra Chart die Weltkugel, wie unter
# Windows) und für Dock/Startmenü verwenden (eigener Starter in
# ~/.local/share/applications mit diesem Bild). Klappt es nicht, bleibt das Symbol aus
# der Konfiguration.
symbol_holen() {
  local exe="$1" id="$2" ordner png starter
  ordner="$HOME/.local/share/icons/trading"
  png="$ordner/$id-v3.png"
  starter="$HOME/.local/share/applications/$id.desktop"
  [[ -s "$png" ]] && grep -qs "icons/trading/$id" "$starter" && return 0
  command -v wrestool >/dev/null || return 0
  mkdir -p "$ordner" "$(dirname "$starter")"
  local tmp; tmp="$(mktemp -d)"
  # Alle Symbolgruppen der .exe einzeln auspacken (eine kaputte Gruppe stört so nicht)
  # und das größte Bild nehmen: bei Sierra Chart die Weltkugel wie auf dem Windows-Schreibtisch.
  local liste zeile name ico groesste
  liste="$(wrestool -l -t 14 "$exe" 2>/dev/null || true)"
  echo "Symbole in $(basename "$exe"): $(printf '%s\n' "$liste" | grep -c . || true) Gruppen" >&2
  while IFS= read -r zeile; do
    name="$(sed -n 's/.*--name=\([^ ]*\).*/\1/p' <<<"$zeile")"
    name="${name//\'/}"
    [[ -n "$name" ]] || continue
    wrestool -x -t 14 -n "$name" "$exe" > "$tmp/gruppe-${name//[^A-Za-z0-9_]/_}.ico" 2>/dev/null || true
  done <<<"$liste"
  # Ersatz: einzelne Bilder (RT_ICON), falls die Gruppen nichts liefern
  if ! ls "$tmp"/*.ico >/dev/null 2>&1 || [[ -z "$(find "$tmp" -name '*.ico' -size +0 2>/dev/null)" ]]; then
    wrestool -x -t 3 -o "$tmp" "$exe" 2>/dev/null || true
  fi
  for ico in "$tmp"/*.ico; do
    [[ -s "$ico" ]] || continue
    icotool -x -o "$tmp" "$ico" 2>/dev/null || true
  done
  groesste="$( { ls -S "$tmp"/*.png 2>/dev/null || true; } | head -n 1)"
  if [[ -n "$groesste" ]]; then
    cp -f "$groesste" "$png"
    rm -f "$ordner/$id.png" "$ordner/$id-v2.png" # Bilder älterer Versionen
    local system="/run/current-system/sw/share/applications/$id.desktop"
    if [[ -f "$system" ]]; then
      sed "s|^Icon=.*|Icon=$png|" "$system" > "$starter"
      update-desktop-database "$(dirname "$starter")" 2>/dev/null || true
    fi
  elif [[ -s "$ordner/$id-v2.png" && -f "/run/current-system/sw/share/applications/$id.desktop" ]]; then
    # Nichts gefunden: das Bild einer älteren Version behalten, nicht auf das Ersatz-Symbol fallen
    sed "s|^Icon=.*|Icon=$ordner/$id-v2.png|" "/run/current-system/sw/share/applications/$id.desktop" > "$starter"
  fi
  rm -rf "$tmp"
  return 0
}

# Welche weiteren Sierra-Chart-Instanzen gibt es wirklich? (Nummern ab 2, eine Zeile)
# Sierras „File → New Instance“ legt SierraChart/SierraChartInstance_N an, eine zweite
# Installation heißt drive_c/SierraChartN.
sierra_instanzen() {
  local d="$HOME/.local/share/wine-sierrachart/drive_c" o n
  for o in "$d"/SierraChart/SierraChartInstance* "$d"/SierraChart[0-9]* "$d"/SierraChart_[0-9]*; do
    if [[ -f "$o/SierraChart_64.exe" || -f "$o/SierraChart.exe" ]]; then
      n="$(basename "$o" | grep -o '[0-9]*$' || true)"
      if [[ -n "$n" ]] && (( 10#$n >= 2 )); then echo "$(( 10#$n ))"; fi
    fi
  done | sort -nu | tr '\n' ' '
}

# Mehrere Sierra-Chart-Instanzen: Instanz 2, 3 ... bekommt die Weltkugel mit ihrer Zahl
# (erscheint im Dock, solange sie läuft). Die Haupt-Instanz bleibt die Weltkugel ohne Zahl.
sierra_nummern() {
  local hoechste="${SIERRA_INSTANZEN:-1}" ordner basis n bild id system starter
  (( hoechste > 1 )) || return 0
  ordner="$HOME/.local/share/icons/trading"
  basis="$ordner/sierrachart-v3.png"
  [[ -s "$basis" ]] || basis="$ordner/sierrachart-v2.png"
  [[ -s "$basis" ]] || return 0
  command -v magick >/dev/null || return 0
  for (( n = 1; n <= hoechste; n++ )); do
    bild="$ordner/sierrachart-$n-nummer.png"
    if [[ ! -s "$bild" || "$basis" -nt "$bild" ]]; then
      magick "$basis" -resize 256x256 \
        \( -size 120x120 xc:none -fill '#E53935' -stroke white -strokewidth 8 -draw 'circle 60,60 60,6' \
           -stroke none -fill white -pointsize 84 -gravity center -annotate +0+4 "$n" \) \
        -gravity southeast -geometry +0+0 -composite "$bild" 2>/dev/null || continue
    fi
    if (( n == 1 )); then
      # Die Haupt-Instanz bleibt immer die Weltkugel ohne Zahl
      id="sierrachart"; bild="$basis"
    else
      id="sierrachart_64_$n.exe"
    fi
    system="/run/current-system/sw/share/applications/$id.desktop"
    starter="$HOME/.local/share/applications/$id.desktop"
    if [[ -f "$system" ]]; then
      mkdir -p "$(dirname "$starter")"
      sed "s|^Icon=.*|Icon=$bild|" "$system" > "$starter"
    fi
  done
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
  return 0
}
