# github-verbinden https://github.com/NAME/REPO
# Verbindet deine Konfiguration einmalig mit deinem GitHub-Repository und lädt sie hoch.
# persoenlich.nix bleibt privat, der alte Verlauf bleibt auf dem PC.
zum_ordner
adresse="${1:-}"
if [[ ! "$adresse" =~ ^https://github\.com/[^/]+/[^/]+$ ]]; then
  rot "Bitte so aufrufen:  github-verbinden https://github.com/DEINNAME/nixos-config"
  exit 1
fi
adresse="${adresse%.git}.git"
if ! gh auth status >/dev/null 2>&1; then
  info "Einmal bei GitHub anmelden (Browser öffnet sich, Code eingeben):"
  gh auth login --hostname github.com --git-protocol https --web
fi
gh auth setup-git
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$adresse"
else
  git remote add origin "$adresse"
fi
if auf_github_laden "Konfiguration hochgeladen"; then
  protokoll "GITHUB verbunden: $adresse"
  gruen "✅ Verbunden und hochgeladen. Ab jetzt sichert  system-anwenden  automatisch."
else
  rot "Hochladen fehlgeschlagen. Gibt es das Repository schon (leer anlegen auf github.com/new)?"
  exit 1
fi
