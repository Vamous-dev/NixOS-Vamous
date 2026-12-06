# disk-check   (old name: festplatte-pruefen)
# Shows whether the system disk is encrypted.
info "Drives and encryption:"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
echo
if lsblk -no TYPE "$(findmnt -no SOURCE /)" 2>/dev/null | grep -q crypt || lsblk -s -no TYPE "$(findmnt -no SOURCE /)" 2>/dev/null | grep -q crypt; then
  gruen "✅ Your system is on an ENCRYPTED partition (LUKS)."
  for p in $(lsblk -rno PATH,FSTYPE | awk '$2=="crypto_LUKS"{print $1}'); do
    v="$(sudo cryptsetup luksDump "$p" | awk '/^Version:/{print $2}')"
    echo "   $p: LUKS$v"
  done
else
  rot "❌ Your system is NOT encrypted!"
  echo "   Encryption is only possible with a reinstall. See anleitung/02-installation.md"
  exit 1
fi
