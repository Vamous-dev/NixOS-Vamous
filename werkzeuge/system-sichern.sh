# system-sichern
# Lädt deine Konfiguration auf GitHub hoch (Sicherung).
zum_ordner
if ! git remote get-url origin >/dev/null 2>&1; then
  gelb "Es ist noch kein GitHub-Repository verbunden."
  echo "Siehe anleitung/03-alltag.md, Abschnitt 'Sicherung auf GitHub'."
  exit 1
fi
git add -A
git commit -q -m "Sicherung ($(date '+%d.%m.%Y %H:%M'))" 2>/dev/null || true
if git push; then
  protokoll "SICHERN: auf GitHub hochgeladen"
  gruen "✅ Auf GitHub gesichert."
else
  rot "Hochladen fehlgeschlagen. Internet da? Angemeldet? (gh auth login)"
  exit 1
fi
