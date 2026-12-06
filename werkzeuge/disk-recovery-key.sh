# disk-recovery-key   (old name: festplatte-notfallschluessel)
# Creates an extra recovery key for the encrypted disk
# (like the BitLocker key on Windows). Your password stays valid.
mapfile -t partitionen < <(lsblk -rno PATH,FSTYPE | awk '$2=="crypto_LUKS"{print $1}')
if [[ ${#partitionen[@]} -eq 0 ]]; then
  rot "No encrypted partition found.  disk-check"
  exit 1
fi
gelb "A long key will appear in a moment. Please:"
echo "  1. write it down on PAPER and keep it safe"
echo "  2. also save it in Bitwarden"
echo "With it you get to your data if you forget the disk password."
frage "Create it now?" || exit 0
for p in "${partitionen[@]}"; do
  v="$(sudo cryptsetup luksDump "$p" | awk '/^Version:/{print $2}')"
  if [[ "$v" != "2" ]]; then
    gelb "$p is LUKS$v. A recovery key needs LUKS2, skipped."
    continue
  fi
  info "Partition $p – you will be asked for your disk password:"
  sudo systemd-cryptenroll --recovery-key "$p"
  protokoll "RECOVERY KEY created for $p"
done
gruen "✅ Done. Keep the key safe!"
