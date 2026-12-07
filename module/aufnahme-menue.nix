# ──────────────────────────────────────────────────────────────────────
# Aufnahme-Menü neben der Uhr (ersetzt Kooha auf dem Schreibtisch):
# ein Klick klappt auf wie das Proton-Menü. Aufnehmen/Stopp, Bildschirm oder
# Bereich/Fenster, PC-Ton, Mikro, max. 5 Minuten, letzte Aufnahme, Ordner,
# „Mit Link teilen“ (Loom). KDE: Plasma-Widget, GNOME: Erweiterung.
# Aufgenommen wird mit gpu-screen-recorder (die Grafikkarte kodiert, braucht
# kaum Prozessor). Videos: Videos/7.12.26_04:35_Aufnahme.mp4
# Spectacle-Kürzel (Meta+Umschalt+R) und die Trade-Aufnahme bleiben, wie sie sind.
# Befehl: screen-record (siehe werkzeuge/screen-record.sh).
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: aufnahmeMenue in einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.aufnahmeMenue or true;

  befehl = pkgs.writeShellApplication {
    name = "screen-record";
    runtimeInputs = with pkgs; [ coreutils jq libnotify xdg-utils xdg-user-dirs util-linux ];
    text = builtins.readFile ../werkzeuge/screen-record.sh;
  };

  kde = pkgs.runCommand "aufnahme-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.aufnahme
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/aufnahme-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/aufnahme-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/aufnahme-menue}/config/main.xml $ziel/contents/config/main.xml
  '';

  gnome = pkgs.runCommand "gnome-shell-extension-aufnahme" { passthru.extensionUuid = "aufnahme@nixos-vamous"; } ''
    ziel=$out/share/gnome-shell/extensions/aufnahme@nixos-vamous
    mkdir -p $ziel
    cp ${../pakete/gnome-widgets/aufnahme}/* $ziel/
  '';
in
lib.mkIf an {
  # Aufnahme ohne Nachfrage-Fenster (Rechte-Helfer, wie bei der Trade-Aufnahme)
  programs.gpu-screen-recorder.enable = true;
  environment.systemPackages = [ befehl ]
    ++ lib.optional (e.desktop == "kde") kde
    ++ lib.optional (e.desktop == "gnome") gnome;
}
