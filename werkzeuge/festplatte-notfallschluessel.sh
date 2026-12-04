# festplatte-notfallschluessel
# Erzeugt einen zusätzlichen Wiederherstellungsschlüssel für die verschlüsselte
# Festplatte (wie der BitLocker-Schlüssel bei Windows). Dein Passwort bleibt gültig.
mapfile -t partitionen < <(lsblk -rno PATH,FSTYPE | awk '$2=="crypto_LUKS"{print $1}')
if [[ ${#partitionen[@]} -eq 0 ]]; then
  rot "Keine verschlüsselte Partition gefunden.  festplatte-pruefen"
  exit 1
fi
gelb "Gleich erscheint ein langer Schlüssel. Diesen:"
echo "  1. auf PAPIER schreiben und sicher aufbewahren"
echo "  2. zusätzlich in Proton Pass / Bitwarden speichern"
echo "Damit kommst du an deine Daten, falls du das Festplatten-Passwort vergisst."
frage "Jetzt erzeugen?" || exit 0
for p in "${partitionen[@]}"; do
  v="$(sudo cryptsetup luksDump "$p" | awk '/^Version:/{print $2}')"
  if [[ "$v" != "2" ]]; then
    gelb "$p ist LUKS$v. Wiederherstellungsschlüssel braucht LUKS2, übersprungen."
    continue
  fi
  info "Partition $p – du wirst nach deinem Festplatten-Passwort gefragt:"
  sudo systemd-cryptenroll --recovery-key "$p"
  protokoll "NOTFALLSCHLÜSSEL erzeugt für $p"
done
gruen "✅ Fertig. Schlüssel gut aufbewahren!"
