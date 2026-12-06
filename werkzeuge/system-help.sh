# system-help   (old name: system-hilfe)
cat <<HILFE

  This machine: $GERAET    Config version: $(config_version)
  ╔════════════════════════════════════════════════════════════════╗
  ║  YOUR NIXOS COMMANDS  (type in the terminal or use the menu)   ║
  ╠════════════════════════════════════════════════════════════════╣
  ║  config-update         Import the new ZIP from Claude + apply  ║
  ║  system-settings       Open the settings (apps on/off etc.)    ║
  ║  system-apply          Apply changed settings                  ║
  ║  system-update         Install updates                         ║
  ║  system-test           Trial build, without switching          ║
  ║  system-rollback       Undo the last change/update             ║
  ║  system-discard        Throw away changes not applied yet      ║
  ║  system-log            What changed when?                      ║
  ║  system-health         Check the PC (also runs every Sunday)   ║
  ║  system-cleanup        Free disk space                         ║
  ║  system-backup         Upload to GitHub (full history)         ║
  ║  disk-check            Is the disk encrypted?                  ║
  ║  disk-recovery-key     Create a disk recovery key              ║
  ║                                                                ║
  ║  sierrachart-start / -install   Sierra Chart                   ║
  ║  ironbeam-start / -install      Ironbeam app                   ║
  ║  note [name]                    Notes in the terminal          ║
  ║  language-switch en / de        English / German desktop       ║
  ║  claude-desktop-install         Install/update Claude app      ║
  ║  s-tui                          Temperature & clock live       ║
  ╠════════════════════════════════════════════════════════════════╣
  ║  EMERGENCY: PC doesn't start properly?                         ║
  ║  → Restart, pick an OLDER entry in the boot menu.              ║
  ║    Then  system-rollback                                       ║
  ║  Password not accepted?  → RETTUNG.md                          ║
  ╚════════════════════════════════════════════════════════════════╝
  Old German names (system-anwenden, ...) still work.
  All commands explained: ~/nixos-config/COMMANDS.md
  Guides (German): ~/nixos-config/anleitung/

HILFE
