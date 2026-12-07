# system-update
# Gets the newest program versions and security updates.
schutz_vor_fensterende
zum_ordner
pruefe_einrichtung

if ! git diff --quiet HEAD -- einstellungen.nix geraete/; then
  gelb "You have changed settings that are not applied yet."
  gelb "Please run  system-apply  or  system-discard  first."
  exit 1
fi

protokoll "UPDATE started"
info "Looking for updates ..."
cp flake.lock "$PROTOKOLL_ORDNER/flake.lock.vorher"
nix flake update --flake "$KONFIG"

if git diff --quiet -- flake.lock; then
  gruen "✅ Everything is already up to date."
  protokoll "UPDATE: nothing to do"
  exit 0
fi

if baue_und_aktiviere; then
  git_autor_setzen
  git add -A
  git commit -q -m "Update packages ($(date '+%Y-%m-%d'))"
  protokoll "UPDATE done"
  gruen "✅ Update done. Some programs (e.g. browsers) are current after a restart."
  gelb "   Tip: restart if the Linux kernel was updated. Problems? → system-rollback"
  github_hochladen || true
else
  cp "$PROTOKOLL_ORDNER/flake.lock.vorher" flake.lock
  protokoll "UPDATE FAILED, old state restored"
  fehler_hilfe
  echo "  • Updates are sometimes broken for a day. Just try again tomorrow."
  exit 1
fi
