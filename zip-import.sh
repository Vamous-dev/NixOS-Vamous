#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════╗
# ║  zip-import.sh – take over a new version from Claude's ZIP without   ║
# ║  losing your setup. Normally you just run  config-update .           ║
# ║  Keeps: hardware files, login name, detected graphics card/laptop/   ║
# ║  (geraete/, hardware/ and persoenlich.nix are PRIVATE: never in git) ║
# ║  firmware. Takes over Claude's version history (every change is its ║
# ║  own commit), so GitHub shows every step.                            ║
# ║                                                                      ║
# ║  By hand (ZIP in Documents/NixOS-Configs):                           ║
# ║    rm -rf /tmp/neu && mkdir /tmp/neu                                 ║
# ║    unzip ~/Dokumente/NixOS-Configs/nixos-config.zip -d /tmp/neu      ║
# ║    bash /tmp/neu/nixos-config/zip-import.sh                          ║
# ║    system-apply                                                      ║
# ╚══════════════════════════════════════════════════════════════════════╝
set -euo pipefail
NEU="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ALT="$HOME/nixos-config"
gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }

[[ -f "$ALT/flake.nix" ]] || { rot "❌ $ALT doesn't exist. Set it up first (anleitung/02)."; exit 1; }
[[ "$NEU" != "$ALT" ]] || { rot "❌ Please unpack the ZIP somewhere else (e.g. /tmp/neu)."; exit 1; }
GERAET="${GERAET:-$(cat /etc/nixos-geraet 2>/dev/null || true)}"
version="$(sed -n 's/^## .*Version \([0-9.]*\).*/\1/p' "$NEU/CHANGELOG.md" | head -n 1)"

# Remember what einrichten.sh detected in the old version.
# Login name = the user running this script (safest source).
benutzer="$(id -un)"
if [[ "$benutzer" == "root" || -z "$benutzer" ]]; then
  benutzer="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' "$ALT/persoenlich.nix" "$ALT/einstellungen.nix" 2>/dev/null | grep -vx nutzer | head -n 1)"
fi
merken=""
if [[ -n "$GERAET" && -f "$ALT/geraete/$GERAET.nix" ]]; then
  merken="$(grep -E '^  (grafikkarte|laptop) = |# von einrichten.sh' "$ALT/geraete/$GERAET.nix" || true)"
fi

cd "$ALT"
# Files Claude deleted or renamed: remove them here too
# (never hardware/, geraete/ or persoenlich.nix, never files git doesn't know)
git ls-files | while read -r f; do
  case "$f" in hardware/*|geraete/*|persoenlich.nix) continue ;; esac
  [[ -e "$NEU/$f" ]] || rm -f -- "$f"
done

# Take over everything except hardware, history and the history file
cd "$NEU"
find . \( -path ./hardware -o -path ./.git -o -name .history.bundle \) -prune -o -type f -print | while read -r f; do
  mkdir -p "$ALT/$(dirname "$f")"
  cp "$f" "$ALT/$f"
done
chmod +x "$ALT/einrichten.sh" "$ALT/zip-import.sh" "$ALT/zip-uebernehmen.sh" 2>/dev/null || true
# New machines (placeholders only), never overwrite existing hardware
for d in hardware/*/; do [[ -d "$ALT/$d" ]] || cp -r "$d" "$ALT/$d"; done

# Put the detected values back
cd "$ALT"
# Login name: private, in persoenlich.nix (einstellungen.nix stays the public one)
if [[ -n "$benutzer" && -f persoenlich.nix ]]; then
  if grep -q '^  benutzername = ' persoenlich.nix; then
    sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$benutzer\";/" persoenlich.nix
  else
    sed -i "\$s/^}\$/  benutzername = \"$benutzer\"; # dein Anmeldename (privat)\n}/" persoenlich.nix
  fi
fi
if [[ -n "$merken" ]]; then
  while IFS= read -r zeile; do
    schluessel="${zeile#  }"; schluessel="${schluessel%% =*}"
    sed -i "/^  $schluessel = /d" "geraete/$GERAET.nix"
    sed -i "s|^}$|$(printf '%s' "$zeile" | sed 's/[|&\\]/\\&/g')\n}|" "geraete/$GERAET.nix"
  done <<<"$merken"
fi

# Commits without a GitHub sign-in: neutral author (system-backup later puts
# your GitHub account on them before uploading)
[[ -n "$(git config user.email || true)" ]] || { git config user.name nixos; git config user.email nixos@localhost; }

# Git safety net: hooks keep private files and your login name out of every
# commit and every upload, whichever (old or new) command makes the commit
for h in pre-commit pre-push; do
  if [[ -f "$NEU/werkzeuge/git-hooks/$h" && -d "$ALT/.git/hooks" ]]; then
    cp "$NEU/werkzeuge/git-hooks/$h" "$ALT/.git/hooks/$h" && chmod +x "$ALT/.git/hooks/$h"
  fi
done

# Private files: never in git (they stay on the PC and are used for building)
privat_raus() { git rm -r -q --cached --ignore-unmatch persoenlich.nix geraete hardware >/dev/null 2>&1 || true; }
privat_raus
git add -A

# Do commits that exist only on this PC contain private data? (e.g. because Claude
# cleaned the GitHub history and this PC still has the old commits)
lokal_privat() {
  # shellcheck disable=SC1091
  ( source "$NEU/werkzeuge/gemeinsam.sh" >/dev/null 2>&1
    cd "$ALT" && ! privat_pruefen refs/claude/main >/dev/null 2>&1 )
}

# Did Claude clean the history? Then all commits of this PC have a twin in the new one.
zwilling_da() {
  # shellcheck disable=SC1091
  ( source "$NEU/werkzeuge/gemeinsam.sh" >/dev/null 2>&1
    [[ -n "$(git -C "$ALT" rev-list HEAD --not refs/claude/main 2>/dev/null | head -n 1)" ]] \
      && [[ -n "$(zwilling_im_neuen_verlauf "$ALT" refs/claude/main)" ]] )
}

if [[ -f "$NEU/.history.bundle" ]]; then
  git fetch -q "$NEU/.history.bundle" "+main:refs/claude/main"
  if [[ -n "$(git log -1 --format=%h HEAD -- persoenlich.nix geraete hardware 2>/dev/null)" ]] \
    || ! git merge-base HEAD refs/claude/main >/dev/null 2>&1 \
    || lokal_privat || zwilling_da; then
    # Start from Claude's clean history (first time, or after Claude removed private
    # data from the history). Your files stay exactly as they are. The old local
    # history stays on this PC as a branch and is never uploaded.
    alt="local-before-$(date +%Y%m%d-%H%M)"
    git branch -f "$alt" HEAD
    git reset -q --soft refs/claude/main
    privat_raus
    git add -A
    git commit -q -m "Device setup (private files stay on this PC)" >/dev/null || true
    gruen "✓ Clean history taken over: $(git rev-list --count HEAD) commits."
    echo "  (Old local history kept as branch $alt, it is never uploaded.)"
  elif git merge-base --is-ancestor HEAD refs/claude/main; then
    # Normal case: Claude built on top of your GitHub state → just move forward
    vorher="$(git rev-parse HEAD)"
    git reset -q --soft refs/claude/main
    privat_raus
    git add -A
    git commit -q -m "Take over new config version" >/dev/null || true
    gruen "✓ $(git rev-list --count "$vorher..refs/claude/main") new commit(s) from Claude taken over."
  elif git merge-base --is-ancestor refs/claude/main HEAD; then
    git commit -q -m "Import config ${version:-from ZIP}" >/dev/null || true
  else
    # Claude's new commits + your own changes on this PC → one merge commit
    neu="$(git commit-tree "$(git write-tree)" -p HEAD -p refs/claude/main -m "Import config ${version:-from ZIP}")"
    git update-ref -m "zip-import" HEAD "$neu"
    gruen "✓ $(git rev-list --count HEAD^1..refs/claude/main) new commit(s) from Claude taken over."
  fi
else
  git commit -q -m "Import config ${version:-from ZIP}" >/dev/null || true
fi

gruen "✅ Version ${version:-?} imported."
if [[ -n "${CONFIG_UPDATE:-}" ]]; then
  :   # config-update continues with system-apply by itself
elif [[ -x /run/current-system/sw/bin/system-apply ]]; then
  echo "   Now:  system-apply   (next time simply:  config-update)"
else
  # Older system (before 4.48): it doesn't know the history upload yet.
  # Pause GitHub until the new system runs, so the old command doesn't upload a snapshot.
  if url="$(git remote get-url origin 2>/dev/null)"; then
    git config nixos.originPausiert "$url"
    git remote remove origin
  fi
  gelb "   Now two commands, one after the other:"
  echo "     system-anwenden"
  echo "     system-backup      (uploads the full history to GitHub)"
fi
