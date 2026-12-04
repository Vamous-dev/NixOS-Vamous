# ──────────────────────────────────────────────────────────────────────
# KDE-Schreibtisch (Hintergrund): Haftnotizen, Papierkorb, Taschenrechner
# auf dem Hauptmonitor. Wird einmal angelegt. Verschieben, Größe ändern
# oder Löschen machst du danach selbst, das System legt nichts neu an.
# Mehr Haftnotizen: Rechtsklick auf den Hintergrund → "Miniprogramme
# hinzufügen" → "Notizen". HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  skript = pkgs.writeShellScript "schreibtisch-einrichten" ''
    merker="$HOME/.local/state/nixos-config/schreibtisch-v1"
    [ -e "$merker" ] && exit 0
    ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      var d = desktopForScreen(0) || desktops()[0];
      function neu(typ, x, y, b, h) {
        if (d.widgets(typ).length == 0) d.addWidget(typ, x, y, b, h);
      }
      neu("org.kde.plasma.trash", 40, 40, 96, 110);
      neu("org.kde.plasma.calculator", 40, 180, 260, 340);
      neu("org.kde.plasma.notes", 340, 40, 320, 320);
    ' && mkdir -p "$(dirname "$merker")" && touch "$merker"
  '';
in
lib.mkIf (e.desktop == "kde") {
  systemd.user.services.schreibtisch-einrichten = {
    description = "Haftnotizen, Papierkorb und Taschenrechner auf den Schreibtisch";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 25"; # warten, bis Plasma da ist
      ExecStart = skript;
    };
  };
}
