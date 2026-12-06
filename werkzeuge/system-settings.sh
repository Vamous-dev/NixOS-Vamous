# system-settings
# Opens the settings (all machines + this machine) in the text editor.
# Old name: system-einstellungen
zum_ordner
info "Opening einstellungen.nix, persoenlich.nix and geraete/$GERAET.nix. After saving: system-apply"
for editor in kate gnome-text-editor; do
  if command -v "$editor" >/dev/null; then
    "$editor" "$KONFIG/einstellungen.nix" "$KONFIG/persoenlich.nix" "$KONFIG/geraete/$GERAET.nix" >/dev/null 2>&1 &
    disown
    exit 0
  fi
done
nano "$KONFIG/einstellungen.nix" "$KONFIG/persoenlich.nix" "$KONFIG/geraete/$GERAET.nix"
