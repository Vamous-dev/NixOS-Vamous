# system-test
# Builds your changes as a trial WITHOUT switching to them.
# Safe way to see whether everything works and which programs change.
# Old name: system-testen
zum_ordner
pruefe_einrichtung

for datei in einstellungen.nix persoenlich.nix "geraete/$GERAET.nix"; do
  if ! nix-instantiate --eval --strict "$datei" >/dev/null 2>&1; then
    rot "❌ Typo in $datei – system-apply shows the details"
    exit 1
  fi
done

protokoll "TEST started"
if baue_nur; then
  protokoll "TEST passed"
  echo
  gruen "✅ Test passed. NOTHING on your system was changed."
  echo "   Switch to it with:  system-apply"
else
  protokoll "TEST FAILED"
  fehler_hilfe
  exit 1
fi
