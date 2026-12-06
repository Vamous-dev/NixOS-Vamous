# system-discard
# Throws away changes that have NOT been applied yet. Old name: system-verwerfen
zum_ordner
if git diff --quiet HEAD -- .; then
  gruen "There are no pending changes."
  exit 0
fi
git --no-pager diff HEAD -- einstellungen.nix geraete/ || true
frage "Throw these changes away?" || { echo "Cancelled."; exit 0; }
git diff HEAD >"$PROTOKOLL_ORDNER/verworfen-$(date +%Y%m%d-%H%M).diff"
git reset -q --hard HEAD
protokoll "DISCARD: pending changes thrown away"
gruen "✅ Done. (A copy of your change is in $PROTOKOLL_ORDNER)"
