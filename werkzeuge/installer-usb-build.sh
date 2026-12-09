# installer-usb-build <device>
# Builds an install stick (ISO) for ONE device, e.g. a friend's PC:
# graphical installer (Calamares) with language, keyboard and time zone of
# geraete/<device>.nix, "install alongside Windows" and encryption preselected.
# The ISO carries only the public config plus geraete/<device>.nix
# (never persoenlich.nix, your other devices or hardware/).
# After installing, the setup starts by itself at the first login.
zum_ordner
geraet="${1:-}"
if [[ -z "$geraet" || ! -f "geraete/$geraet.nix" ]]; then
  echo "Usage:  installer-usb-build <device>"
  echo "Devices:"
  for f in geraete/*.nix; do echo "  $(basename "$f" .nix)"; done
  exit 1
fi
info "Building the install stick for $geraet (20–40 minutes the first time) ..."
ausgabe="$(mktemp -d)/iso"
nom build "path:$KONFIG#installer-$geraet" -o "$ausgabe"
iso="$(find -L "$ausgabe/iso" -name '*.iso' | head -n 1)"
[[ -n "$iso" ]] || { rot "❌ ISO not found."; exit 1; }
gruen "✓ Built: $(du -h "$iso" | cut -f1)"
name="NixOS-Install-$geraet.iso"

stick="$(lsblk -rpno NAME,LABEL | awk '$2=="Ventoy"{print $1; exit}')"
if [[ -n "$stick" ]]; then
  ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
  if [[ -z "$ort" ]]; then
    udisksctl mount -b "$stick" >/dev/null
    ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
  fi
  info "Copying to the Ventoy stick ($ort) ..."
  cp --no-preserve=mode "$iso" "$ort/$name.neu"
  mv -f "$ort/$name.neu" "$ort/$name"
  sync
  gruen "✓ Done: $name is on the stick."
else
  dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || echo "$HOME/Dokumente")"
  mkdir -p "$dok/NixOS-Configs"
  cp --no-preserve=mode "$iso" "$dok/NixOS-Configs/$name"
  gruen "✓ Done: $dok/NixOS-Configs/$name"
  echo "No Ventoy stick found. Copy the file onto a Ventoy stick, or write it to an empty"
  echo "stick with Impression (start menu)."
fi
echo "On the PC: plug in the stick, open the boot menu (often F12, F11 or F8), pick \"UEFI: ...\"."
