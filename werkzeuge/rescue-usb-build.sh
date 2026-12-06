# rescue-usb-build   (old name: rettungsstick-bauen)
# Builds your own rescue stick (NixOS live with German keyboard,
# Firefox opens your guide on GitHub, icon "Passwort retten")
# and puts it on your Ventoy stick. Other ISOs on the stick stay.
zum_ordner
info "Building the rescue stick (10–20 minutes the first time) ..."
ausgabe="$(mktemp -d)/iso"
nom build "path:$KONFIG#rettungsstick" -o "$ausgabe"
iso="$(find -L "$ausgabe/iso" -name '*.iso' | head -n 1)"
[[ -n "$iso" ]] || { rot "❌ ISO not found."; exit 1; }
gruen "✓ Built: $(du -h "$iso" | cut -f1)"

# Find the Ventoy stick (label "Ventoy"), mount it if needed
stick="$(lsblk -rpno NAME,LABEL | awk '$2=="Ventoy"{print $1; exit}')"
if [[ -z "$stick" ]]; then
  gelb "No Ventoy stick found. Plug in the stick and run the command again."
  echo "Or copy the file yourself:  $iso"
  exit 1
fi
ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
if [[ -z "$ort" ]]; then
  udisksctl mount -b "$stick" >/dev/null
  ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
fi
info "Copying to the stick ($ort) ..."
cp --no-preserve=mode "$iso" "$ort/NixOS-Rettung.iso.neu"
mv -f "$ort/NixOS-Rettung.iso.neu" "$ort/NixOS-Rettung.iso"
sync
gruen "✓ Done: NixOS-Rettung.iso is on the stick."
echo "In an emergency: plug in the stick, F10, \"UEFI: USB ...\", then pick NixOS-Rettung."
