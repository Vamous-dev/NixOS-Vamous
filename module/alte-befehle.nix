# ──────────────────────────────────────────────────────────────────────
# Old (German) command names keep working.
# All commands now have English names (e.g. system-anwenden → system-apply).
# The old names below simply start the new command, so nothing breaks:
# notes, shortcuts and muscle memory keep working.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, ... }:
let
  # alter Name = neuer Name
  alteNamen = {
    "system-anwenden" = "system-apply";
    "system-testen" = "system-test";
    "system-zurueck" = "system-rollback";
    "system-verwerfen" = "system-discard";
    "system-aufraeumen" = "system-cleanup";
    "system-protokoll" = "system-log";
    "system-einstellungen" = "system-settings";
    "system-sichern" = "system-backup";
    "system-hilfe" = "system-help";
    "system-gesundheit" = "system-health";
    "github-verbinden" = "github-connect";
    "config-uebernehmen" = "config-update";
    "festplatte-pruefen" = "disk-check";
    "festplatte-notfallschluessel" = "disk-recovery-key";
    "notfall-zugang" = "emergency-access";
    "rettungsstick-bauen" = "rescue-usb-build";
    "sierrachart-installieren" = "sierrachart-install";
    "sierrachart-starten" = "sierrachart-start";
    "sierrachart-sichern" = "sierrachart-backup";
    "nur-sierrachart" = "sierrachart-only";
    "ironbeam-installieren" = "ironbeam-install";
    "ironbeam-starten" = "ironbeam-start";
    "claude-gedaechtnis" = "claude-memory";
    "claude-export-uebernehmen" = "claude-export-import";
    "claude-desktop-einrichten" = "claude-desktop-install";
    "freetube-reparieren" = "freetube-repair";
    "sprache-umschalten" = "language-switch";
    "markierung-uebersetzen" = "translate-selection";
    "fenster-anordnen" = "arrange-windows";
    "diktieren" = "dictate";
    "design-wechseln" = "theme-switch";
    "notiz" = "note";
    "bildschirmfoto" = "screenshot";
    "arbeitsfenster" = "work-window";
    "terminal-mit-claude" = "terminal-claude";
    # Long name for the one-command update
    "nixos-config-update" = "config-update";
    # English name for the headset tray icon
    "headset-indicator" = "headset-anzeige";
    # German name for the AI chat on the desktop
    "pc-anpassen" = "pc-customize";
    # English names for commands that still have a German name inside the config.
    # The note on the desktop and COMMANDS.md show only the English ones.
    "ai-app" = "ki-app";
    "ai-window" = "ki-fenster";
    "proton-window" = "proton-fenster";
    "youtube-window" = "youtube-fenster";
    "wallpaper-shuffle" = "hintergrund-wechseln";
    "first-steps" = "erste-schritte";
    "notes-sync" = "notizen-abgleich";
  };

  alias = alt: neu: pkgs.writeShellScriptBin alt ''
    if ! command -v ${neu} >/dev/null 2>&1; then
      echo "'${neu}' is not installed on this machine (old name: ${alt})." >&2
      exit 127
    fi
    exec ${neu} "$@"
  '';
in
{
  environment.systemPackages = lib.mapAttrsToList alias alteNamen;
}
