#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════╗
# ║  einrichten.sh – EINMALIG nach der NixOS-Installation ausführen.      ║
# ║                                                                      ║
# ║  Was passiert:                                                       ║
# ║   1. Du wählst, welches Gerät das ist (nuc, nitropad, latitude, ...).║
# ║   2. Verschlüsselung und Hardware werden geprüft und übernommen.     ║
# ║   3. Das komplette System wird nach deinen Einstellungen gebaut.     ║
# ║  Dauert je nach Internet 15–45 Minuten. Danach neu starten.          ║
# ╚══════════════════════════════════════════════════════════════════════╝
set -euo pipefail

KONFIG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$KONFIG"
PROTOKOLL_ORDNER="$HOME/.local/state/nixos-config"
mkdir -p "$PROTOKOLL_ORDNER"
LOG="$PROTOKOLL_ORDNER/einrichtung.log"
exec > >(tee -a "$LOG") 2>&1

gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }
info() { printf '\n\033[1;34m▶ %s\033[0m\n' "$*"; }
abbruch() { rot "❌ $*"; echo "Protokoll: $LOG"; exit 1; }
frage_ja() { local a; read -r -p "$1 [j/N] " a; [[ "$a" =~ ^[jJyY]$ ]]; }

echo "Einrichtung gestartet: $(date)"

# ─── Gerät wählen ───
GERAETE=(nuc nitropad latitude surface)
GERAET="${1:-}"
if [[ -z "$GERAET" ]]; then
  echo
  echo "Welches Gerät ist das?"
  echo "  1) nuc       – Intel NUC (PC, KDE, CachyOS, Gaming)"
  echo "  2) nitropad  – NitroPad NS51 (Trading-Laptop, GNOME)"
  echo "  3) latitude  – Dell Latitude 5490 (Laptop, GNOME)"
  echo "  4) surface   – Microsoft Surface Studio (Touch, GNOME)"
  read -r -p "Nummer eingeben: " nr
  case "$nr" in 1) GERAET=nuc ;; 2) GERAET=nitropad ;; 3) GERAET=latitude ;; 4) GERAET=surface ;; *) abbruch "Ungültige Auswahl." ;; esac
fi
[[ " ${GERAETE[*]} " == *" $GERAET "* ]] || abbruch "Unbekanntes Gerät: $GERAET"
gruen "✓ Gerät: $GERAET"

# ─── Vorab-Prüfungen ───
info "Prüfe Voraussetzungen ..."
[[ -f /etc/NIXOS ]] || abbruch "Das ist kein NixOS. Dieses Skript läuft nur auf einem frisch installierten NixOS."
[[ $EUID -ne 0 ]] || abbruch "Bitte NICHT mit sudo starten, sondern als normaler Benutzer: ./einrichten.sh"
# UEFI (fast alle PCs, auch Dasharo und System76) oder altes BIOS (Libreboot, Canoeboot, Skulls, Heads)?
if [[ -d /sys/firmware/efi ]]; then firmware="uefi"; else firmware="bios"; fi
[[ "$KONFIG" == "$HOME/nixos-config" ]] || abbruch "Der Ordner muss $HOME/nixos-config heißen (ist: $KONFIG)."
[[ -f /etc/nixos/hardware-configuration.nix ]] || abbruch "/etc/nixos/hardware-configuration.nix fehlt."
command -v git >/dev/null || abbruch "git fehlt. Starte so: nix-shell -p git --run ./einrichten.sh"
ping -c1 -W3 cache.nixos.org >/dev/null 2>&1 || abbruch "Kein Internet. Bitte WLAN/LAN verbinden (Symbol unten rechts)."
gruen "✓ Alles bereit."

# ─── Verschlüsselung prüfen ───
info "Prüfe Festplatten-Verschlüsselung ..."
if lsblk -rno FSTYPE | grep -q crypto_LUKS; then
  gruen "✓ Festplatte ist verschlüsselt (LUKS)."
else
  rot "⚠️  Deine Festplatte ist NICHT verschlüsselt!"
  echo "   Wird der Laptop gestohlen, kann jeder deine Daten lesen."
  echo "   Empfehlung: Neu installieren und im Installer 'Festplatte verschlüsseln' anhaken."
  read -r -p "Trotzdem ohne Verschlüsselung weitermachen? [j/N] " antwort
  [[ "$antwort" =~ ^[jJ]$ ]] || abbruch "Abgebrochen. Bitte mit Verschlüsselung neu installieren."
fi

# ─── Genug Platz? ───
# Gemessen aus der Konfiguration (Dezember 2026): je nach Gerät 22–33 GB für das System,
# dazu Flatpaks, Wine, Distrobox-Boxen und Puffer für Updates. 60 GB müssen frei sein.
frei_gb="$(df -BG --output=avail / | tail -n 1 | tr -dc '0-9')"
if [[ "${frei_gb:-0}" -lt 60 ]]; then
  rot "❌ Zu wenig Platz: nur ${frei_gb} GB frei, nötig sind mindestens 60 GB."
  echo "   Es wurde nichts verändert. Bitte die NixOS-Partition größer anlegen (mindestens 100 GB empfohlen)."
  abbruch "Abgebrochen wegen Platzmangel."
fi
gruen "✓ Genug Platz: ${frei_gb} GB frei."

# ─── Windows noch da? ───
if grep -qE '^[[:space:]]*windowsDualBoot[[:space:]]*=[[:space:]]*true' "$KONFIG/geraete/$GERAET.nix"; then
  if lsblk -rno FSTYPE | grep -q ntfs; then
    gruen "✓ Windows-Partition gefunden, Windows bleibt erhalten."
  else
    rot "⚠️  Keine Windows-Partition (NTFS) gefunden!"
    echo "   Wurde Windows beim Installieren versehentlich gelöscht? Dann jetzt NICHTS weiter tun"
    echo "   und erst die Sicherung prüfen (anleitung/05-probleme-loesen.md)."
    read -r -p "Trotzdem weitermachen? [j/N] " antwort
    [[ "$antwort" =~ ^[jJ]$ ]] || abbruch "Abgebrochen."
  fi
fi

cd "$KONFIG"

# ─── 1. Hardware übernehmen ───
info "Übernehme Hardware-Beschreibung ..."
HW="hardware/$GERAET"
mkdir -p "$HW"
cp /etc/nixos/hardware-configuration.nix "$HW/hardware-configuration.nix"
gruen "✓ $HW/hardware-configuration.nix"

# Aus der Installer-Konfiguration nur das Nötige holen: Verschlüsselung,
# Boot-Partition und die Systemversion (stateVersion).
{
  echo "# Automatisch erzeugt von einrichten.sh am $(date '+%d.%m.%Y %H:%M')"
  echo "# Quelle: /etc/nixos/configuration.nix des Installers. NICHT ÄNDERN."
  echo "{ ... }:"
  echo "{"
  awk '
    function tiefe(s,   a, b) { a = gsub(/[{[]/, "&", s); b = gsub(/[}\]]/, "&", s); return a - b }
    /^[[:space:]]*#/ { next }
    !drin && /^[[:space:]]*(boot\.initrd\.luks|boot\.initrd\.secrets|boot\.loader\.grub\.enableCryptodisk|boot\.loader\.efi\.efiSysMountPoint|system\.stateVersion)/ { drin = 1; t = 0 }
    drin { print "  " $0; t += tiefe($0); if (t <= 0 && $0 ~ /;[[:space:]]*(#.*)?$/) drin = 0 }
  ' /etc/nixos/configuration.nix
  echo "}"
} >"$HW/zusatz.nix"
grep -q "system.stateVersion" "$HW/zusatz.nix" || abbruch "Konnte system.stateVersion nicht finden."
gruen "✓ $HW/zusatz.nix:"
sed 's/^/     /' "$HW/zusatz.nix"

# ─── 2. Automatisch erkennen ───
if [[ "$firmware" == "bios" ]]; then
  gelb "Dieser PC startet ohne UEFI."
  echo "   Normal bei Libreboot, Canoeboot, Skulls oder Heads. Bei NUC, Dell, Surface und Dasharo"
  echo "   heißt es dagegen: Der Stick wurde im falschen Modus gestartet."
  frage_ja "Hat dieses Gerät Libreboot, Canoeboot, Skulls oder Heads?" \
    || abbruch "Der PC wurde nicht im UEFI-Modus gestartet. Neu installieren und im Boot-Menü den UEFI-Eintrag des Sticks wählen."
  if frage_ja "Ist auf diesem Gerät Heads installiert (Nitrokey-Startbildschirm)?"; then
    firmware="heads"
    [[ "$(findmnt -no TARGET /boot 2>/dev/null)" == "/boot" ]] \
      || abbruch "Heads braucht eine eigene, UNVERSCHLÜSSELTE /boot-Partition. Siehe anleitung/14-firmware.md"
  else
    platte="$(sed -n 's/^[[:space:]]*boot\.loader\.grub\.device[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' /etc/nixos/configuration.nix | head -n 1)"
    [[ -n "$platte" && "$platte" != "nodev" ]] \
      || platte="$(lsblk -nspo NAME,TYPE "$(findmnt -no SOURCE / | sed 's/\[.*//')" | awk '$2=="disk"{print $1}' | tail -n 1)"
    [[ -n "$platte" ]] || abbruch "Konnte die Startfestplatte nicht finden. Siehe anleitung/14-firmware.md"
    sed -i '/^  bootFestplatte = /d' "geraete/$GERAET.nix"
    sed -i "s|^}$|  bootFestplatte = \"$platte\"; # von einrichten.sh erkannt\n}|" "geraete/$GERAET.nix"
    gruen "✓ Startfestplatte: $platte"
  fi
  sed -i '/^  firmware = /d' "geraete/$GERAET.nix"
  sed -i "s|^}$|  firmware = \"$firmware\"; # von einrichten.sh erkannt\n}|" "geraete/$GERAET.nix"
fi
gruen "✓ Firmware: $firmware"

info "Erkenne Grafikkarte ..."
grafik=""
for geraet in /sys/bus/pci/devices/*; do
  [[ "$(cat "$geraet/class")" == 0x03* ]] || continue
  case "$(cat "$geraet/vendor")" in
    0x10de) grafik="nvidia" ;;
    0x1002) [[ "$grafik" == "nvidia" ]] || grafik="amd" ;;
    0x8086) [[ -n "$grafik" ]] || grafik="intel" ;;
  esac
done
if [[ -n "$grafik" ]]; then
  sed -i "s/^\(  grafikkarte = \)\"[a-z]*\";/\1\"$grafik\";/" "geraete/$GERAET.nix"
  gruen "✓ Grafikkarte: $grafik"
else
  gelb "Grafikkarte nicht erkannt, lasse die Einstellung wie sie ist."
fi

# Boot-Partition zu klein? (Windows legt oft nur 100 MB an.) Dann weniger Startmenü-Einträge,
# sonst läuft sie bei Updates voll.
boot_mb="$(df -m --output=size /boot 2>/dev/null | tail -n 1 | tr -d ' ' || echo 0)"
if [[ "${boot_mb:-0}" -gt 0 && "$boot_mb" -lt 600 ]]; then
  gelb "⚠ Die Boot-Partition ist nur ${boot_mb} MB groß. Ich begrenze das Startmenü auf 3 Einträge."
  if ! grep -q "startmenueEintraege" "geraete/$GERAET.nix"; then
    sed -i 's/^}$/  startmenueEintraege = 3; # Boot-Partition klein (von einrichten.sh gesetzt)\n}/' "geraete/$GERAET.nix"
  fi
fi

if compgen -G "/sys/class/power_supply/BAT*" >/dev/null; then laptop=true; else laptop=false; fi
sed -i "s/^\(  laptop = \)[a-z]*;/\1$laptop;/" "geraete/$GERAET.nix"
gruen "✓ Laptop: $laptop"

sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$USER\";/" einstellungen.nix
sed -i "s|/run/media/nutzer/|/run/media/$USER/|g" einstellungen.nix # USB-Pfade (T5) zum Anmeldenamen
gruen "✓ Benutzername: $USER"

# ─── 3. Git vorbereiten ───
# Aus der ZIP-Datei entpackt (ohne GitHub)? Dann wird hier ein lokales
# Git-Verzeichnis angelegt. Es merkt sich jede Änderung (system-rollback).
if [[ ! -d .git ]]; then
  git init -q -b main
  # Versionsgeschichte von Claude übernehmen (jede Änderung ein eigener Commit)
  if [[ -f .history.bundle ]] && git fetch -q .history.bundle "+main:refs/claude/main" 2>/dev/null; then
    git reset -q --soft refs/claude/main
  fi
  info "Lokales Git-Verzeichnis angelegt (ohne GitHub)."
fi
# Neutrale Angaben – nirgends dein echter Name
git config user.name >/dev/null || git config user.name "nixos"
git config user.email >/dev/null || git config user.email "nixos@localhost"
git rev-parse -q --verify HEAD >/dev/null || { git add -A; git commit -q -m "Import config from ZIP"; }

info "Prüfe die Konfiguration ..."
git add -A
# Flakes einschalten + fertige CachyOS-Kernel aus dem Zwischenspeicher erlauben
export NIX_CONFIG="experimental-features = nix-command flakes
extra-substituters = https://cache.lantian.pub/lantian
extra-trusted-public-keys = lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
# Nur DEIN Gerät prüfen (die Testvarianten der anderen Geräte spielen hier keine Rolle)
nix eval --raw "path:$KONFIG#nixosConfigurations.$GERAET.config.system.build.toplevel.drvPath" >/dev/null \
  || abbruch "Die Konfiguration hat einen Fehler (siehe oben)."
gruen "✓ Konfiguration in Ordnung."

# ─── 4. Stufe 1: Claude, Bitwarden und Messenger sofort ───
# Dieselben Versionen wie im fertigen System, darum wird später nichts doppelt geladen.
SCHNELL="$PROTOKOLL_ORDNER/schnellstart"
if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
  info "Stufe 1: Lade Bitwarden, Claude und deine Messenger (ein paar Minuten) ..."
  if nix build "path:$KONFIG#schnellstart-$GERAET" -o "$SCHNELL" 2>&1 | tail -n 3; then
    "$SCHNELL/bin/schnellstart" || true
    gruen "✓ Stufe 1 fertig: Bitwarden, Claude und Messenger sind offen."
    echo "   Tipp: In Claude kannst du fragen, was du wo anklicken musst."
    gelb "   WICHTIG: Gib jetzt HIER einmal dein Passwort ein, dann läuft Stufe 2 allein."
    echo "   Danach kannst du dich in Ruhe anmelden. Dieses Fenster bitte NICHT schließen."
  else
    gelb "⚠ Stufe 1 ging nicht. Kein Problem, alles kommt mit Stufe 2."
  fi
else
  gelb "⚠ Keine grafische Oberfläche gefunden, Stufe 1 wird übersprungen."
fi

# ─── 5. Stufe 2: das komplette System bauen ───
info "Stufe 2: Baue dein komplettes System. Das dauert eine Weile – Zeit für einen Kaffee ☕"
echo "   (Du wirst gleich nach deinem Passwort gefragt.)"
sudo env NIX_CONFIG="$NIX_CONFIG" nixos-rebuild boot --flake "path:$KONFIG#$GERAET" \
  || abbruch "Bauen fehlgeschlagen. Dein altes System ist unverändert. Siehe anleitung/05-probleme-loesen.md"
[[ -x "$SCHNELL/bin/schnellstart" ]] && { "$SCHNELL/bin/schnellstart" fertig || true; }
rm -f "$SCHNELL"

git add -A
git commit -q -m "Device setup: $GERAET (first install)"
printf '%s  EINRICHTUNG erfolgreich\n' "$(date '+%Y-%m-%d %H:%M:%S')" >>"$PROTOKOLL_ORDNER/protokoll.log"

echo
gruen "══════════════════════════════════════════════════════════════"
gruen " ✅ Fertig! Bitte jetzt den PC NEU STARTEN."
gruen "══════════════════════════════════════════════════════════════"
echo " Danach im Terminal  system-help  eingeben, um alle Befehle zu sehen."
echo " Wichtig: danach  disk-recovery-key  ausführen und den Schlüssel aufschreiben!"
