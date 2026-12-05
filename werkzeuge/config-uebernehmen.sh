# config-uebernehmen
# Neue Config-Version von Claude übernehmen, alles in einem Schritt:
# sucht die neueste nixos-config*.zip (Dokumente/NixOS-Configs, Dokumente, Downloads),
# packt sie aus, übernimmt sie (Hardware und Anmeldename bleiben) und wendet sie an.
dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
[[ -n "$dok" && "$dok" != "$HOME" ]] || dok="$HOME/Dokumente"
zip="$(find "$dok/NixOS-Configs" "$dok" "$HOME/Downloads" -maxdepth 1 -type f -iname 'nixos-config*.zip' \
        ! -iname '*github*' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -n 1 | cut -d' ' -f2-)"
if [[ -z "$zip" ]]; then
  rot "❌ Keine nixos-config.zip gefunden."
  echo "   Speichere die ZIP von Claude in  $dok/NixOS-Configs  und starte erneut."
  exit 1
fi
info "Gefunden: $zip  ($(date -r "$zip" '+%d.%m. %H:%M'))"
frage "Diese Version übernehmen und anwenden?" || exit 0
rm -rf /tmp/neu && mkdir -p /tmp/neu
unzip -q "$zip" -d /tmp/neu
[[ -f /tmp/neu/nixos-config/zip-uebernehmen.sh ]] || { rot "❌ Die ZIP sieht nicht nach einer Config aus."; exit 1; }
bash /tmp/neu/nixos-config/zip-uebernehmen.sh
exec /run/current-system/sw/bin/system-anwenden
