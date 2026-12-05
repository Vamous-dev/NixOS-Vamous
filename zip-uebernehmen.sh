#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════╗
# ║  zip-uebernehmen.sh – neue Version aus einer ZIP übernehmen, OHNE     ║
# ║  GitHub und ohne deine Einrichtung zu verlieren.                      ║
# ║  Behält: Hardware-Dateien, Anmeldename, erkannte Grafikkarte/Laptop/  ║
# ║  Firmware und die Versionsgeschichte. Danach: system-anwenden         ║
# ║                                                                      ║
# ║  So benutzen (Stick mit der neuen nixos-config.zip eingesteckt):      ║
# ║    nix-shell -p unzip --run 'unzip -oq "$(ls /run/media/$USER/*/nixos-config.zip | head -n 1)" -d /tmp/neu'
# ║    bash /tmp/neu/nixos-config/zip-uebernehmen.sh                      ║
# ╚══════════════════════════════════════════════════════════════════════╝
set -euo pipefail
NEU="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ALT="$HOME/nixos-config"
gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }

[[ -f "$ALT/flake.nix" ]] || { rot "❌ $ALT gibt es nicht. Erst einrichten (anleitung/02)."; exit 1; }
[[ "$NEU" != "$ALT" ]] || { rot "❌ Bitte die ZIP woanders hin entpacken (z.B. /tmp/neu)."; exit 1; }
GERAET="${GERAET:-$(cat /etc/nixos-geraet 2>/dev/null || true)}"

# Werte, die einrichten.sh erkannt hat, aus der alten Version merken
# Anmeldename = der Benutzer, der dieses Skript gerade ausführt (sicherste Quelle)
benutzer="$(id -un)"
if [[ "$benutzer" == "root" || -z "$benutzer" ]]; then
  benutzer="$(sed -n 's/^  benutzername = "\([^"]*\)".*/\1/p' "$ALT/einstellungen.nix")"
fi
merken=""
if [[ -n "$GERAET" && -f "$ALT/geraete/$GERAET.nix" ]]; then
  merken="$(grep -E '^  (grafikkarte|laptop) = |# von einrichten.sh' "$ALT/geraete/$GERAET.nix" || true)"
fi

# Alles übernehmen außer Hardware und Versionsgeschichte
cd "$NEU"
find . -path ./hardware -prune -o -path ./.git -prune -o -type f -print | while read -r f; do
  mkdir -p "$ALT/$(dirname "$f")"
  cp "$f" "$ALT/$f"
done
# Neue Geräte (nur Platzhalter) ergänzen, vorhandene Hardware nie überschreiben
for d in hardware/*/; do [[ -d "$ALT/$d" ]] || cp -r "$d" "$ALT/$d"; done

# Erkannte Werte wieder eintragen
cd "$ALT"
sed -i "s/^\(  benutzername = \)\"[^\"]*\";/\1\"$benutzer\";/" einstellungen.nix
sed -i "s|/run/media/nutzer/|/run/media/$benutzer/|g" einstellungen.nix
if [[ -n "$merken" ]]; then
  while IFS= read -r zeile; do
    schluessel="${zeile#  }"; schluessel="${schluessel%% =*}"
    sed -i "/^  $schluessel = /d" "geraete/$GERAET.nix"
    sed -i "s|^}$|$(printf '%s' "$zeile" | sed 's/[|&\\]/\\&/g')\n}|" "geraete/$GERAET.nix"
  done <<<"$merken"
fi
# persoenlich.nix ist privat: nicht mehr in Git (bleibt aber auf dem PC und wird benutzt)
git rm -q --cached --ignore-unmatch persoenlich.nix >/dev/null 2>&1 || true
git add -A
git -c user.name=nixos -c user.email=nixos@localhost commit -q -m "Neue Version aus ZIP übernommen" || true
gruen "✅ Übernommen. Jetzt:  system-anwenden"
