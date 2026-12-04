# system-testen
# Baut deine Änderungen probeweise, OHNE sie einzuschalten.
# So siehst du gefahrlos, ob alles passt und welche Programme sich ändern.
zum_ordner
pruefe_einrichtung

for datei in einstellungen.nix persoenlich.nix "geraete/$GERAET.nix"; do
  if ! nix-instantiate --eval --strict "$datei" >/dev/null 2>&1; then
    rot "❌ Schreibfehler in $datei – Details zeigt  system-anwenden"
    exit 1
  fi
done

protokoll "TESTEN gestartet"
if baue_nur; then
  protokoll "TESTEN erfolgreich"
  echo
  gruen "✅ Test bestanden. Es wurde NICHTS am System geändert."
  echo "   Einschalten mit:  system-anwenden"
else
  protokoll "TESTEN FEHLGESCHLAGEN"
  fehler_hilfe
  exit 1
fi
