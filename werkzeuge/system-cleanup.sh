# system-cleanup
# Deletes old system states and frees disk space. Old name: system-aufraeumen
info "Deleting system states older than ${AUFRAEUMEN_TAGE} days ..."
protokoll "CLEANUP started"
df -h / | tail -n 1 | awk '{print "Free before: " $4}'
sudo nix-collect-garbage --delete-older-than "${AUFRAEUMEN_TAGE}d"
nix-collect-garbage --delete-older-than "${AUFRAEUMEN_TAGE}d" >/dev/null
# Update the boot menu entries
sudo /run/current-system/bin/switch-to-configuration boot
df -h / | tail -n 1 | awk '{print "Free after:  " $4}'
protokoll "CLEANUP done"
gruen "✅ Cleaned up."
