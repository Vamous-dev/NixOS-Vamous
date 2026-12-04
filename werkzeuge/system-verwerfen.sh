# system-verwerfen
# Wirft Änderungen weg, die noch NICHT angewendet wurden.
zum_ordner
if git diff --quiet HEAD -- .; then
  gruen "Es gibt keine offenen Änderungen."
  exit 0
fi
git --no-pager diff HEAD -- einstellungen.nix geraete/ || true
frage "Diese Änderungen wegwerfen?" || { echo "Abgebrochen."; exit 0; }
git diff HEAD >"$PROTOKOLL_ORDNER/verworfen-$(date +%Y%m%d-%H%M).diff"
git reset -q --hard HEAD
protokoll "VERWERFEN: offene Änderungen weggeworfen"
gruen "✅ Erledigt. (Kopie deiner Änderung liegt in $PROTOKOLL_ORDNER)"
