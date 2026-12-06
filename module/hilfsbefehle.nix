# ──────────────────────────────────────────────────────────────────────
# Einfache Befehle (system-apply, system-update, ...) und Startmenü-
# Einträge, damit du nie Nix-Befehle auswendig lernen musst.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, config, lib, einstellungen, ... }:
let
  werkzeuge = import ../werkzeuge { inherit pkgs einstellungen; };

  # Startmenü-Eintrag, der ein Terminalfenster öffnet und am Ende wartet.
  eintrag = name: titel: befehl: icon:
    let
      fenster = pkgs.writeShellScript "fenster-${name}" ''
        ${befehl}
        echo
        read -rp "Done. Press Enter to close ... " _
      '';
    in
    pkgs.makeDesktopItem {
      inherit name icon;
      desktopName = titel;
      exec = "${fenster}";
      terminal = true;
      categories = [ "System" ];
    };
in
{
  environment.systemPackages = werkzeuge.system ++ [
    (eintrag "nixos-einstellungen" "NixOS: Open settings" "system-settings" "configure")
    (eintrag "nixos-anwenden" "NixOS: Apply changes" "system-apply" "system-run")
    (eintrag "nixos-testen" "NixOS: Test changes (without switching)" "system-test" "system-search")
    (eintrag "nixos-update" "NixOS: Update" "system-update" "system-software-update")
    (eintrag "nixos-zurueck" "NixOS: Roll back to the last state" "system-rollback" "edit-undo")
    (eintrag "nixos-protokoll" "NixOS: What changed?" "system-log" "document-open-recent")
    (eintrag "nixos-hilfe" "NixOS: Help" "system-help" "help-contents")
    (eintrag "nixos-config-update" "NixOS: Import new config ZIP" "config-update" "system-software-install")
    (eintrag "nixos-github" "NixOS: Upload to GitHub" "system-backup" "cloud-upload")
  ];

  warnings = lib.optional config.einrichtung.platzhalter
    "Platzhalter-Hardware aktiv (${einstellungen.geraet}): Bitte zuerst ./einrichten.sh auf dem Gerät ausführen.";
}
