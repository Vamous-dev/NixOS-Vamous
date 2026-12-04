# ──────────────────────────────────────────────────────────────────────
# Dock / Taskleiste: feste Programme (Liste "dockProgramme").
#   KDE:   genau in der Reihenfolge der Liste, deine eigenen dahinter.
#          Änderungen an der Liste gelten ab dem nächsten Anmelden.
#   GNOME: Favoriten im Dock (Dateien und Browser vorne, dann deine Liste).
# Programme, die (noch) nicht installiert sind, erscheinen erst danach.
# HIER MUSST DU NICHTS ÄNDERN. Liste: dockProgramme in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  liste = map (p: "${p}.desktop") e.dockProgramme;
  kennung = builtins.hashString "sha256" (builtins.toJSON liste);

  kdeSkript = pkgs.writeShellScript "dock-einrichten" ''
    merker="$HOME/.local/state/nixos-config/dock-${kennung}"
    [ -e "$merker" ] && exit 0
    ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      var neu = ${builtins.toJSON (map (d: "applications:${d}") liste)};
      panels().forEach(function (p) {
        p.widgets().forEach(function (w) {
          if (w.type != "org.kde.plasma.icontasks" && w.type != "org.kde.plasma.taskmanager") return;
          w.currentConfigGroup = ["General"];
          var alt = w.readConfig("launchers", "");
          alt = (typeof alt === "string") ? (alt ? alt.split(",") : []) : alt;
          // Unsere Reihenfolge zuerst, deine eigenen Einträge dahinter
          var liste = neu.slice();
          alt.forEach(function (n) { if (liste.indexOf(n) < 0) liste.push(n); });
          w.writeConfig("launchers", liste);
        });
      });' && mkdir -p "$(dirname "$merker")" && touch "$merker"
  '';
in
lib.mkMerge [
  (lib.mkIf (e.desktop == "kde" && e.dockProgramme != [ ]) {
    systemd.user.services.dock-einrichten = {
      description = "Feste Programme in der Taskleiste";
      wantedBy = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 20"; # warten, bis die Taskleiste da ist
        ExecStart = kdeSkript;
      };
    };
  })
  (lib.mkIf (e.desktop == "gnome" && e.dockProgramme != [ ]) {
    programs.dconf.profiles.user.databases = [
      {
        settings."org/gnome/shell".favorite-apps =
          lib.unique ([ "org.gnome.Nautilus.desktop" "brave-browser.desktop" ] ++ liste);
      }
    ];
  })
]
