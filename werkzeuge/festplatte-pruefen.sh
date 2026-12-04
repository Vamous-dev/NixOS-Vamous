# festplatte-pruefen
# Zeigt, ob die Systemfestplatte verschlüsselt ist.
info "Laufwerke und Verschlüsselung:"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
echo
if lsblk -no TYPE "$(findmnt -no SOURCE /)" 2>/dev/null | grep -q crypt || lsblk -s -no TYPE "$(findmnt -no SOURCE /)" 2>/dev/null | grep -q crypt; then
  gruen "✅ Dein System liegt auf einer VERSCHLÜSSELTEN Partition (LUKS)."
  for p in $(lsblk -rno PATH,FSTYPE | awk '$2=="crypto_LUKS"{print $1}'); do
    v="$(sudo cryptsetup luksDump "$p" | awk '/^Version:/{print $2}')"
    echo "   $p: LUKS$v"
  done
else
  rot "❌ Dein System ist NICHT verschlüsselt!"
  echo "   Verschlüsseln geht nur bei einer Neuinstallation. Siehe anleitung/02-installation.md"
  exit 1
fi
