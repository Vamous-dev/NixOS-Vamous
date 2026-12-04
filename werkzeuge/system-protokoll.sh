# system-protokoll
# Zeigt, was wann am System geändert wurde.
zum_ordner
info "Deine letzten Änderungen (neueste zuerst):"
git --no-pager log -n 20 --pretty=format:'  %ad  %s' --date=format:'%d.%m.%Y %H:%M'
echo; echo
info "Systemstände (im Startmenü auswählbar):"
sudo nixos-rebuild list-generations 2>/dev/null | head -n 10 || true
echo
info "Letzte Aktionen:"
tail -n 15 "$PROTOKOLL" 2>/dev/null || echo "  (noch keine)"
