# system-rollback
# Goes back to the previous system state (like Windows System Restore).
# Old name: system-zurueck
zum_ordner
echo "The latest system states:"
sudo nixos-rebuild list-generations 2>/dev/null | head -n 6 || true
echo
gelb "The system goes back to the state BEFORE your last change/update."
frage "Really go back?" || { echo "Cancelled. Nothing changed."; exit 0; }

protokoll "ROLLBACK started"
if sudo nixos-rebuild switch --rollback; then
  # Also take the settings back, so the next system-apply
  # doesn't bring back the broken state.
  if git revert --no-edit HEAD >/dev/null 2>&1; then
    git commit -q --amend -m "Roll back: $(git log -1 --skip=1 --pretty=%s)" || true
  fi
  protokoll "ROLLBACK done"
  gruen "✅ Rolled back. If the PC doesn't start properly: pick an older entry in the boot menu."
else
  protokoll "ROLLBACK FAILED"
  rot "Rolling back didn't work. Restart and pick an older entry in the boot menu."
  exit 1
fi
