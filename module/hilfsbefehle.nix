# ──────────────────────────────────────────────────────────────────────
# Einfache Befehle (system-anwenden, system-update, ...) und Startmenü-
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
        read -rp "Fertig. Enter drücken zum Schließen ... " _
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
    (eintrag "nixos-einstellungen" "NixOS: Einstellungen öffnen" "system-einstellungen" "configure")
    (eintrag "nixos-anwenden" "NixOS: Änderungen anwenden" "system-anwenden" "system-run")
    (eintrag "nixos-testen" "NixOS: Änderungen testen (ohne Umschalten)" "system-testen" "system-search")
    (eintrag "nixos-update" "NixOS: Update" "system-update" "system-software-update")
    (eintrag "nixos-zurueck" "NixOS: Zurück zum letzten Stand" "system-zurueck" "edit-undo")
    (eintrag "nixos-protokoll" "NixOS: Was wurde geändert?" "system-protokoll" "document-open-recent")
    (eintrag "nixos-hilfe" "NixOS: Hilfe" "system-hilfe" "help-contents")
  ];

  warnings = lib.optional config.einrichtung.platzhalter
    "Platzhalter-Hardware aktiv (${einstellungen.geraet}): Bitte zuerst ./einrichten.sh auf dem Gerät ausführen.";
}
