# ──────────────────────────────────────────────────────────────────────
# Windows-Programme: Bottles (bequem, für alles) und Sierra Chart
# (eigene, getrennte Wine-Umgebung – stabil und unabhängig).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  werkzeuge = import ../werkzeuge { inherit pkgs einstellungen; };
  # Eigene Symbole für Dock/Startmenü. Bei Ironbeam wird nach der Installation das
  # echte Programm-Symbol aus der .exe geholt. Sierra Chart behält immer das eigene
  # Symbol (in der .exe steckt nur eine Weltkugel).
  symbole = pkgs.runCommand "trading-symbole" { } ''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/trading-symbole}/nixos-{sierrachart,ironbeam}.svg $out/share/icons/hicolor/scalable/apps/
  '';
in
{
  environment.systemPackages =
    lib.optionals e.bottles [ pkgs.bottles ]
    ++ lib.optionals (e.sierraChart || e.ironbeam || e.gaming) [
      pkgs.wineWow64Packages.stableFull
      pkgs.winetricks
      symbole
    ]
    ++ lib.optionals e.sierraChart (werkzeuge.sierrachart ++ [
      # Startmenü/Dock: von Anfang an da. Beim ersten Klick installiert es sich selbst.
      (pkgs.makeDesktopItem {
        name = "sierrachart";
        desktopName = "Sierra Chart";
        comment = "Trading-Plattform (läuft über Wine)";
        exec = "sierrachart-start";
        icon = "nixos-sierrachart";
        categories = [ "Office" "Finance" ];
        startupWMClass = "sierrachart_64.exe";
      })
    ])
    ++ lib.optionals e.ironbeam (werkzeuge.ironbeam ++ [
      (pkgs.makeDesktopItem {
        name = "ironbeam";
        desktopName = "Ironbeam";
        comment = "Ironbeam Trading (läuft über Wine)";
        exec = "ironbeam-start";
        icon = "nixos-ironbeam";
        categories = [ "Office" "Finance" ];
      })
    ])
    ++ lib.optionals e.ferdium [ pkgs.ferdium ];
}
