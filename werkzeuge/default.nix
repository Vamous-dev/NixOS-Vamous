# Baut die Hilfsbefehle aus den .sh-Dateien in diesem Ordner.
# HIER MUSST DU NICHTS ÄNDERN.
{ pkgs, einstellungen }:
let
  befehl = name: datei: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      # Gemeinsame Hilfsfunktionen (Farben, Protokoll, Rückfragen) vorab laden.
      text = ''
        AUFRAEUMEN_TAGE=${toString einstellungen.aufraeumenNachTagen}
        export AUFRAEUMEN_TAGE
      '' + builtins.readFile ./gemeinsam.sh + "\n" + builtins.readFile datei;
    };

  basis = with pkgs; [ git coreutils gnugrep gnused gawk nix nixos-rebuild-ng util-linux nix-output-monitor nvd ];
  platte = with pkgs; [ coreutils gawk gnugrep util-linux cryptsetup systemd ];

  system = [
    (befehl "system-anwenden" ./system-anwenden.sh basis)
    (befehl "system-update" ./system-update.sh basis)
    (befehl "system-testen" ./system-testen.sh basis)
    (befehl "system-zurueck" ./system-zurueck.sh basis)
    (befehl "system-verwerfen" ./system-verwerfen.sh basis)
    (befehl "system-aufraeumen" ./system-aufraeumen.sh basis)
    (befehl "system-protokoll" ./system-protokoll.sh basis)
    (befehl "system-einstellungen" ./system-einstellungen.sh basis)
    (befehl "system-sichern" ./system-sichern.sh basis)
    (befehl "github-verbinden" ./github-verbinden.sh (basis ++ [ pkgs.gh ]))
    (befehl "system-hilfe" ./system-hilfe.sh [ ])
    (befehl "festplatte-pruefen" ./festplatte-pruefen.sh platte)
    (befehl "notfall-zugang" ./notfall-zugang.sh basis)
    (befehl "rettungsstick-bauen" ./rettungsstick-bauen.sh (basis ++ (with pkgs; [ udisks findutils ])))
    (befehl "config-uebernehmen" ./config-uebernehmen.sh (basis ++ (with pkgs; [ unzip findutils xdg-user-dirs bash ])))
    (befehl "festplatte-notfallschluessel" ./festplatte-notfallschluessel.sh platte)
  ];

  wine = with pkgs; [ wineWow64Packages.stableFull winetricks coreutils findutils gnugrep xdg-utils curl libnotify ];
  sierrachart = [
    (befehl "sierrachart-installieren" ./sierrachart-installieren.sh wine)
    (befehl "sierrachart-starten" ./sierrachart-starten.sh wine)
  ];
  ironbeam = [
    (befehl "ironbeam-installieren" ./ironbeam-installieren.sh wine)
    (befehl "ironbeam-starten" ./ironbeam-starten.sh wine)
  ];

in
{
  inherit system sierrachart ironbeam;
  alle = system ++ sierrachart ++ ironbeam;
}
