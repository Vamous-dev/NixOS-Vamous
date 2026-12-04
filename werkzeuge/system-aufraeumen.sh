# system-aufraeumen
# Löscht alte Systemstände und gibt Speicherplatz frei.
info "Lösche Systemstände älter als ${AUFRAEUMEN_TAGE} Tage ..."
protokoll "AUFRÄUMEN gestartet"
df -h / | tail -n 1 | awk '{print "Frei vorher: " $4}'
sudo nix-collect-garbage --delete-older-than "${AUFRAEUMEN_TAGE}d"
nix-collect-garbage --delete-older-than "${AUFRAEUMEN_TAGE}d" >/dev/null
# Startmenü-Einträge aktualisieren
sudo /run/current-system/bin/switch-to-configuration boot
df -h / | tail -n 1 | awk '{print "Frei nachher: " $4}'
protokoll "AUFRÄUMEN fertig"
gruen "✅ Aufgeräumt."
