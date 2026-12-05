# system-update
# Holt die neuesten Programmversionen und Sicherheitsupdates.
zum_ordner
pruefe_einrichtung

if ! git diff --quiet HEAD -- einstellungen.nix geraete/; then
  gelb "Du hast Änderungen an den Einstellungen, die noch nicht angewendet sind."
  gelb "Bitte zuerst  system-anwenden  oder  system-verwerfen."
  exit 1
fi

if git remote get-url origin >/dev/null 2>&1; then
  info "Hole Änderungen von GitHub ..."
  git pull -q --ff-only || gelb "GitHub nicht erreichbar, mache lokal weiter."
fi

protokoll "UPDATE gestartet"
info "Suche nach Updates ..."
cp flake.lock "$PROTOKOLL_ORDNER/flake.lock.vorher"
nix flake update --flake "$KONFIG"

if git diff --quiet -- flake.lock; then
  gruen "✅ Alles ist schon aktuell."
  protokoll "UPDATE: nichts zu tun"
  exit 0
fi

if baue_und_aktiviere; then
  git add -A
  git commit -q -m "Update ($(date '+%d.%m.%Y %H:%M'))"
  protokoll "UPDATE erfolgreich"
  gruen "✅ Update fertig. Manche Programme (z.B. Browser) erst nach Neustart aktuell."
  gelb "   Tipp: Neustart, wenn der Linux-Kern aktualisiert wurde. Probleme? → system-zurueck"
  if git remote get-url origin >/dev/null 2>&1; then auf_github_laden "Update" 2>/dev/null || true; fi
else
  cp "$PROTOKOLL_ORDNER/flake.lock.vorher" flake.lock
  protokoll "UPDATE FEHLGESCHLAGEN, alter Stand wiederhergestellt"
  fehler_hilfe
  echo "  • Updates sind manchmal kurz kaputt. Einfach morgen nochmal versuchen."
  exit 1
fi
