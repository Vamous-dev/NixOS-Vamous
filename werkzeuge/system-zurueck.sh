# system-zurueck
# Geht zum vorherigen Systemstand zurück (wie Windows-Systemwiederherstellung).
zum_ordner
echo "Die letzten Systemstände:"
sudo nixos-rebuild list-generations 2>/dev/null | head -n 6 || true
echo
gelb "Das System wird auf den Stand VOR deiner letzten Änderung/Update zurückgesetzt."
frage "Wirklich zurück?" || { echo "Abgebrochen. Nichts verändert."; exit 0; }

protokoll "ZURÜCK gestartet"
if sudo nixos-rebuild switch --rollback; then
  # Auch die Einstellungsdatei auf den vorherigen Stand bringen, damit beim
  # nächsten system-anwenden nicht der kaputte Stand zurückkommt.
  if git log -1 --pretty=%s | grep -qE '\((.*[0-9]{2}:[0-9]{2})\)$'; then
    if git revert --no-edit HEAD >/dev/null; then
      git commit -q --amend -m "Zurückgesetzt ($(date '+%d.%m.%Y %H:%M'))"
    fi
  fi
  protokoll "ZURÜCK erfolgreich"
  gruen "✅ Zurückgesetzt. Bei Problemen mit dem Start: beim Hochfahren im Menü einen älteren Eintrag wählen."
else
  protokoll "ZURÜCK FEHLGESCHLAGEN"
  rot "Zurücksetzen hat nicht geklappt. Starte neu und wähle im Startmenü einen älteren Eintrag."
  exit 1
fi
