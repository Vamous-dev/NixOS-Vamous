# system-log
# Shows what was changed on the system and when. Old name: system-protokoll
zum_ordner
info "Config version: $(config_version)"
info "Your latest changes (newest first):"
git --no-pager log -n 20 --pretty=format:'  %ad  %s' --date=format:'%d.%m.%Y %H:%M'
echo; echo
if git remote get-url origin >/dev/null 2>&1; then
  info "GitHub: $(github_seite)"
  echo
fi
info "System states (selectable in the boot menu):"
sudo nixos-rebuild list-generations 2>/dev/null | head -n 10 || true
echo
info "Latest actions:"
tail -n 15 "$PROTOKOLL" 2>/dev/null || echo "  (none yet)"
