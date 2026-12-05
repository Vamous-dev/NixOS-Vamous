# rettungsstick-bauen
# Baut deinen eigenen Rettungs-Stick (NixOS live mit deutscher Tastatur,
# Firefox öffnet deine Anleitung auf GitHub, Symbol "Passwort retten")
# und legt ihn auf deinen Ventoy-Stick. Alte ISOs auf dem Stick bleiben.
zum_ordner
info "Baue den Rettungs-Stick (beim ersten Mal 10–20 Minuten) ..."
ausgabe="$(mktemp -d)/iso"
nom build "path:$KONFIG#rettungsstick" -o "$ausgabe"
iso="$(find -L "$ausgabe/iso" -name '*.iso' | head -n 1)"
[[ -n "$iso" ]] || { rot "❌ ISO nicht gefunden."; exit 1; }
gruen "✓ Gebaut: $(du -h "$iso" | cut -f1)"

# Ventoy-Stick finden (Bezeichnung "Ventoy"), notfalls einhängen
stick="$(lsblk -rpno NAME,LABEL | awk '$2=="Ventoy"{print $1; exit}')"
if [[ -z "$stick" ]]; then
  gelb "Kein Ventoy-Stick gefunden. Stick einstecken und Befehl nochmal starten."
  echo "Oder die Datei selbst kopieren:  $iso"
  exit 1
fi
ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
if [[ -z "$ort" ]]; then
  udisksctl mount -b "$stick" >/dev/null
  ort="$(lsblk -no MOUNTPOINT "$stick" | head -n 1)"
fi
info "Kopiere auf den Stick ($ort) ..."
cp --no-preserve=mode "$iso" "$ort/NixOS-Rettung.iso.neu"
mv -f "$ort/NixOS-Rettung.iso.neu" "$ort/NixOS-Rettung.iso"
sync
gruen "✓ Fertig: NixOS-Rettung.iso liegt auf dem Stick."
echo "Im Notfall: Stick rein, F10, \"UEFI: USB ...\", dann NixOS-Rettung wählen."
