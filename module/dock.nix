# ──────────────────────────────────────────────────────────────────────
# Dock / Taskleiste: feste Programme (Liste "dockProgramme").
#   KDE:   genau in der Reihenfolge der Liste, deine eigenen dahinter.
#          Änderungen an der Liste gelten ab dem nächsten Anmelden.
#   GNOME: Favoriten im Dock (Dateien und Browser vorne, dann deine Liste).
# Programme, die (noch) nicht installiert sind, erscheinen erst danach.
# "abstand-1", "abstand-2" ... in der Liste = sichtbarer Trennstrich (nur KDE).
# HIER MUSST DU NICHTS ÄNDERN. Liste: dockProgramme in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  liste = map (p: "${p}.desktop") e.dockProgramme;
  # Trennstriche: unsichtbare Starter mit einem feinen senkrechten Strich als Symbol.
  # Ein Klick darauf tut nichts. Im Startmenü tauchen sie nicht auf.
  istAbstand = p: lib.hasPrefix "abstand-" p;
  abstaende = lib.filter istAbstand e.dockProgramme;
  abstandSymbol = pkgs.runCommand "dock-abstand-symbol" { } ''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/trading-symbole/nixos-dock-trenner.svg} $out/share/icons/hicolor/scalable/apps/nixos-dock-trenner.svg
  '';
  abstandStarter = map (id: pkgs.makeDesktopItem {
    name = id;
    desktopName = "Abstand";
    exec = "true";
    icon = "nixos-dock-trenner";
    noDisplay = true;
    startupNotify = false;
  }) abstaende;
  # Einträge, die frühere Versionen ins Dock gelegt haben (für den ersten Lauf)
  frueher = map (d: "applications:${d}.desktop") [
    "signal" "threema-desktop" "vesktop" "zapzap" "org.telegram.desktop" "org.kde.konsole"
    "com.obsproject.Studio" "helium" "proton-pass" "org.keepassxc.KeePassXC" "proton-mail-desktop"
    "arbeitsfenster" "proton-mail" "mullvad-browser" "webapp-loom" "webapp-kindle" "onlyoffice-desktopeditors"
    "codium" "webapp-x" "io.freetubeapp.FreeTube"
  ];
  kennung = builtins.hashString "sha256" (builtins.toJSON liste);

  kdeSkript = pkgs.writeShellScript "dock-einrichten" ''
    merker="$HOME/.local/state/nixos-config/dock-${kennung}"
    [ -e "$merker" ] && exit 0
    # Ältere Versionen haben das Sierra-Chart-Symbol aus der .exe geholt (eine Weltkugel).
    # Diese Kopie entfernen, damit das eigene Symbol aus der Konfiguration gilt.
    if ${pkgs.gnugrep}/bin/grep -qs 'icons/trading/sierrachart.png' "$HOME/.local/share/applications/sierrachart.desktop"; then
      ${pkgs.coreutils}/bin/rm -f "$HOME/.local/share/applications/sierrachart.desktop" "$HOME/.local/share/icons/trading/sierrachart.png"
    fi
    # Was die Konfiguration beim letzten Mal ins Dock gelegt hat. Was davon jetzt
    # nicht mehr in der Liste steht, kommt raus. Deine eigenen Einträge bleiben.
    vorher_datei="$HOME/.local/state/nixos-config/dock-liste.json"
    vorher="$(cat "$vorher_datei" 2>/dev/null || echo '${builtins.toJSON frueher}')"
    ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      var neu = ${builtins.toJSON (map (d: "applications:${d}") liste)};
      var vorher = '"$vorher"';
      panels().forEach(function (p) {
        p.widgets().forEach(function (w) {
          if (w.type != "org.kde.plasma.icontasks" && w.type != "org.kde.plasma.taskmanager") return;
          w.currentConfigGroup = ["General"];
          var alt = w.readConfig("launchers", "");
          alt = (typeof alt === "string") ? (alt ? alt.split(",") : []) : alt;
          // Unsere Reihenfolge zuerst, deine eigenen Einträge dahinter
          var liste = neu.slice();
          alt.forEach(function (n) { if (liste.indexOf(n) < 0 && vorher.indexOf(n) < 0) liste.push(n); });
          w.writeConfig("launchers", liste);
          // Laufende Programme auf ihrem Dock-Symbol zeigen, nicht als zweites Symbol daneben
          w.writeConfig("separateLaunchers", false);
          w.writeConfig("groupingStrategy", 1);
        });
      });' && mkdir -p "$(dirname "$merker")" && touch "$merker" \
      && echo '${builtins.toJSON (map (d: "applications:${d}") liste)}' > "$vorher_datei"
  '';
in
lib.mkMerge [
  (lib.mkIf (e.desktop == "kde" && e.dockProgramme != [ ]) {
    environment.systemPackages = lib.optionals (abstaende != [ ]) ([ abstandSymbol ] ++ abstandStarter);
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
          lib.unique ([ "org.gnome.Nautilus.desktop" "brave-browser.desktop" ]
            ++ map (p: "${p}.desktop") (lib.filter (p: !(istAbstand p)) e.dockProgramme));
      }
    ];
  })
]
