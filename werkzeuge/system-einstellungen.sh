# system-einstellungen
# Öffnet die Einstellungen (alle Geräte + dieses Gerät) im Texteditor.
zum_ordner
info "Öffne einstellungen.nix, persoenlich.nix und geraete/$GERAET.nix. Nach dem Speichern: system-anwenden"
for editor in kate gnome-text-editor; do
  if command -v "$editor" >/dev/null; then
    "$editor" "$KONFIG/einstellungen.nix" "$KONFIG/persoenlich.nix" "$KONFIG/geraete/$GERAET.nix" >/dev/null 2>&1 &
    disown
    exit 0
  fi
done
nano "$KONFIG/einstellungen.nix" "$KONFIG/persoenlich.nix" "$KONFIG/geraete/$GERAET.nix"
