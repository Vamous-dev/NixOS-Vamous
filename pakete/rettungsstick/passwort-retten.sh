# passwort-retten – läuft auf dem Rettungs-Stick.
# Entsperrt die Festplatte, zeigt deine Benutzer und setzt ein neues Passwort.
# Hat sich der Anmeldename verändert (z.B. "nutzer" statt "nutzer"), wird das repariert.
[[ "$(id -u)" == 0 ]] || exec sudo "$0" "$@"

gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }
ende() { echo; read -r -p "Enter drücken zum Schließen ..." _; exit "${1:-0}"; }

echo "════════════════════════════════════════════"
echo "  PASSWORT RETTEN (deine Dateien bleiben)"
echo "════════════════════════════════════════════"

# 1. Verschlüsselte Festplatte finden und öffnen
if [[ ! -e /dev/mapper/rettung ]]; then
  mapfile -t teile < <(lsblk -rpno NAME,FSTYPE | awk '$2=="crypto_LUKS"{print $1}')
  if [[ ${#teile[@]} -eq 0 ]]; then rot "Keine verschlüsselte NixOS-Festplatte gefunden."; ende 1; fi
  teil="${teile[0]}"
  if [[ ${#teile[@]} -gt 1 ]]; then
    echo "Mehrere verschlüsselte Bereiche gefunden:"
    select t in "${teile[@]}"; do [[ -n "$t" ]] && teil="$t" && break; done
  fi
  echo "Festplatte: $teil"
  ok=0
  for _ in 1 2 3; do
    if cryptsetup open "$teil" rettung; then ok=1; break; fi
    gelb "Falsch. Tastatur oben rechts auf \"de\"? Nochmal:"
  done
  [[ $ok == 1 ]] || { rot "Festplatten-Passwort 3x falsch. Wiederherstellungsschlüssel aus Bitwarden probieren."; ende 1; }
fi
if ! mountpoint -q /mnt; then
  mount /dev/mapper/rettung /mnt
  if [[ -d /mnt/@ && ! -d /mnt/etc ]]; then umount /mnt; mount -o subvol=@ /dev/mapper/rettung /mnt; fi
fi
[[ -d /mnt/etc && -d /mnt/home ]] || { rot "Das sieht nicht nach deinem NixOS aus."; ende 1; }
gruen "✓ Festplatte geöffnet."

# 2. Wem gehören die Dateien, was steht in der Konfiguration?
konfig="$(find /mnt/home -mindepth 2 -maxdepth 2 -name nixos-config -type d | head -n 1)"
eigentuemer=""; [[ -n "$konfig" ]] && eigentuemer="$(basename "$(dirname "$konfig")")"
# Anmeldename: privat in persoenlich.nix (ältere Versionen: einstellungen.nix)
soll=""; [[ -n "$konfig" ]] && soll="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' "$konfig/persoenlich.nix" "$konfig/einstellungen.nix" 2>/dev/null | head -n 1)"
echo "Ordner in /home:        $(find /mnt/home -mindepth 1 -maxdepth 1 -printf '%f ')"
echo "Konfiguration:          ${konfig#/mnt}"
echo "Name in der Konfig:     ${soll:-?}"

# 3. Normaler Fall: Benutzer existiert → nur Passwort neu setzen
if [[ -n "$eigentuemer" ]] && grep -q "^$eigentuemer:" /mnt/etc/passwd && [[ "$soll" == "$eigentuemer" ]]; then
  echo
  gelb "Neues Passwort für $eigentuemer (zweimal gleich, beim Tippen sieht man nichts):"
  until nixos-enter --root /mnt -c "passwd $eigentuemer"; do gelb "Nicht gleich. Nochmal:"; done
  sync
  gruen "✓ Fertig. Stick abziehen, neu starten, obersten NixOS-Eintrag nehmen, als $eigentuemer anmelden."
  ende 0
fi

# 4. Sonderfall: Anmeldename hat sich verändert → Konfiguration reparieren und neu installieren
rot "Der Anmeldename in der Konfiguration (\"$soll\") passt nicht zu deinen Dateien (\"$eigentuemer\")."
echo "Ich stelle ihn auf \"$eigentuemer\" zurück und installiere das System neu."
echo "Deine Dateien und Programme-Einstellungen bleiben. Braucht Internet und 10–30 Minuten."
read -r -p "Weiter? [j/N] " a; [[ "$a" == [jJyY]* ]] || ende 0
if [[ ! -f "$konfig/persoenlich.nix" ]]; then
  sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$eigentuemer\";/" "$konfig/einstellungen.nix"
else
  if grep -q '^  benutzername = ' "$konfig/persoenlich.nix"; then
    sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$eigentuemer\";/" "$konfig/persoenlich.nix"
  else
    sed -i "\$s/^}\$/  benutzername = \"$eigentuemer\";\n}/" "$konfig/persoenlich.nix"
  fi
fi
geraet="$(nixos-enter --root /mnt -c 'cat /etc/nixos-geraet' 2>/dev/null | tail -n 1)"
[[ -n "$geraet" ]] || { echo "Welches Gerät? (Name wie in geraete/, ohne .nix)"; ls "$konfig/geraete" 2>/dev/null; read -r geraet; }
# Startpartition (EFI) einhängen, damit das Startmenü erneuert werden kann
while read -r dev mp _; do
  [[ "$mp" == /boot* ]] || continue
  mkdir -p "/mnt$mp"; mountpoint -q "/mnt$mp" || mount "$dev" "/mnt$mp"
done < <(nixos-enter --root /mnt -c 'cat /etc/fstab' 2>/dev/null | grep -v '^#')
ziel="path:$konfig#nixosConfigurations.$geraet"
caches="$(nix --extra-experimental-features 'nix-command flakes' eval --raw "$ziel.config.nix.settings.substituters" --apply 'builtins.concatStringsSep " "' 2>/dev/null || true)"
schluessel="$(nix --extra-experimental-features 'nix-command flakes' eval --raw "$ziel.config.nix.settings.trusted-public-keys" --apply 'builtins.concatStringsSep " "' 2>/dev/null || true)"
if ! nixos-install --root /mnt --no-root-passwd --flake "path:$konfig#$geraet" \
     --option extra-substituters "$caches" --option extra-trusted-public-keys "$schluessel"; then
  rot "Neu-Installation fehlgeschlagen. Foto vom Bildschirm an Claude schicken."; ende 1
fi
gelb "Neues Passwort für $eigentuemer (zweimal gleich):"
until nixos-enter --root /mnt -c "passwd $eigentuemer"; do gelb "Nicht gleich. Nochmal:"; done
sync
gruen "✓ Repariert. Stick abziehen, neu starten, als $eigentuemer anmelden."
ende 0
