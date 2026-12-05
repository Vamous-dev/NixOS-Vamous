# system-anwenden [Beschreibung]
# Wendet die Änderungen aus einstellungen.nix an und merkt sie sich.
zum_ordner
pruefe_einrichtung

beschreibung="${1:-Einstellungen geändert}"

# Schnelltest: Ist einstellungen.nix richtig geschrieben (Semikolon, Anführungszeichen ...)?
for datei in einstellungen.nix persoenlich.nix "geraete/$GERAET.nix"; do
if ! fehler="$(nix-instantiate --eval --strict "$datei" 2>&1 >/dev/null)"; then
  rot "❌ Schreibfehler in $datei:"
  echo "$fehler" | grep -E "error:|at .*einstellungen.nix|^ +[0-9]+\||\^" || echo "$fehler"
  echo
  echo "Typische Ursachen: fehlendes ; am Zeilenende, fehlendes \" oder"
  echo "ja/nein statt true/false. Die Zeilennummer steht oben bei '$datei:ZEILE'."
  protokoll "ANWENDEN abgebrochen: Schreibfehler in $datei"
  exit 1
fi
done

if git diff --quiet HEAD -- . 2>/dev/null && [[ -z "$(git ls-files --others --exclude-standard)" ]]; then
  gelb "Keine Änderungen gefunden. Ich wende den aktuellen Stand trotzdem nochmal an."
else
  info "Das hast du geändert:"
  git --no-pager diff --stat HEAD -- . || true
  git --no-pager diff HEAD -- einstellungen.nix geraete/ || true
fi

protokoll "ANWENDEN gestartet: $beschreibung"
if baue_und_aktiviere; then
  git add -A
  git commit -q -m "$beschreibung ($(date '+%d.%m.%Y %H:%M'))" || true
  protokoll "ANWENDEN erfolgreich: $beschreibung"
  echo
  gruen "✅ Fertig! Dein System ist auf dem neuen Stand."
  echo "   Gefällt dir etwas nicht?  system-zurueck"
  # Wenn GitHub eingerichtet ist, Sicherung hochladen (Fehler sind egal).
  if git remote get-url origin >/dev/null 2>&1; then
    if auf_github_laden "$beschreibung" 2>/dev/null; then
      gruen "☁️  Auch auf GitHub gesichert."
    else
      gelb "(GitHub-Sicherung übersprungen: später  system-sichern)"
    fi
  fi
else
  protokoll "ANWENDEN FEHLGESCHLAGEN: $beschreibung"
  fehler_hilfe
  exit 1
fi
