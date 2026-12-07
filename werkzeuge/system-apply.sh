# system-apply [description]
# Applies your changes (einstellungen.nix, persoenlich.nix, geraete/) and remembers them.
# Old name: system-anwenden
schutz_vor_fensterende
zum_ordner
pruefe_einrichtung

beschreibung="${1:-Update settings}"
info "Config version: $(config_version)   Machine: $GERAET"

# Quick check: is every settings file written correctly (semicolons, quotes ...)?
for datei in einstellungen.nix persoenlich.nix "geraete/$GERAET.nix"; do
if ! fehler="$(nix-instantiate --eval --strict "$datei" 2>&1 >/dev/null)"; then
  rot "❌ Typo in $datei:"
  echo "$fehler" | grep -E "error:|at .*\.nix|^ +[0-9]+\||\^" || echo "$fehler"
  echo
  echo "Common causes: missing ; at the end of a line, missing \" or"
  echo "ja/nein instead of true/false. The line number is shown above as '$datei:LINE'."
  protokoll "APPLY aborted: typo in $datei"
  exit 1
fi
done

if git diff --quiet HEAD -- . 2>/dev/null && [[ -z "$(git ls-files --others --exclude-standard)" ]]; then
  if [[ -n "${CONFIG_UPDATE:-}" ]]; then
    info "Building the new config version."
  else
    gelb "No changes found. Applying the current state again anyway."
    echo "   New version from Claude? Then run  config-update  instead."
  fi
else
  info "What you changed:"
  git --no-pager diff --stat HEAD -- . || true
  git --no-pager diff HEAD -- einstellungen.nix geraete/ || true
fi

protokoll "APPLY started: $beschreibung"
if baue_und_aktiviere; then
  git_autor_setzen
  git add -A
  git commit -q -m "$beschreibung" || true
  protokoll "APPLY done: $beschreibung"
  echo
  gruen "✅ Done! Your system is up to date (config version $(config_version))."
  echo "   Don't like something?  system-rollback"
  # Apply app and desktop settings right away instead of at the next login
  # (Wave buttons, sticky note with the commands)
  systemctl --user start wave-einrichten.service >/dev/null 2>&1 || true
  # Changed desktop widgets (command note ...) only show after a desktop shell restart
  command -v widgets-reload >/dev/null 2>&1 && { widgets-reload || true; }
  systemctl --user start --no-block schreibtisch-einrichten.service >/dev/null 2>&1 || true
  # Dock order (dockProgramme) right away, not only at the next login
  systemctl --user start --no-block dock-einrichten.service >/dev/null 2>&1 || true
  systemctl --user start --no-block leiste-aufraeumen.service >/dev/null 2>&1 || true
  # New Brave bookmarks (folders like CME): now, or as soon as Brave is closed
  if systemctl --user cat brave-lesezeichen-warten.service >/dev/null 2>&1; then
    systemctl --user restart --no-block brave-lesezeichen-warten.service >/dev/null 2>&1 || true
    if pgrep -x brave >/dev/null 2>&1 && ! brave-lesezeichen --nur-pruefen >/dev/null 2>&1; then
      echo "   New Brave bookmarks appear after you close Brave once and open it again."
    fi
  fi
  systemctl --user start --no-block weltuhren.service >/dev/null 2>&1 || true
  systemctl --user start --no-block ordner-anlegen.service obsidian-tresor.service >/dev/null 2>&1 || true
  systemctl --user start --no-block skripte-ordner.service >/dev/null 2>&1 || true
  github_hochladen
else
  protokoll "APPLY FAILED: $beschreibung"
  fehler_hilfe
  exit 1
fi
