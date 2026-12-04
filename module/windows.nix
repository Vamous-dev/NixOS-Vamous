# ──────────────────────────────────────────────────────────────────────
# Windows-Programme: Bottles (bequem, für alles) und Sierra Chart
# (eigene, getrennte Wine-Umgebung – stabil und unabhängig).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  werkzeuge = import ../werkzeuge { inherit pkgs einstellungen; };
in
{
  environment.systemPackages =
    lib.optionals e.bottles [ pkgs.bottles ]
    ++ lib.optionals (e.sierraChart || e.ironbeam || e.gaming) [
      pkgs.wineWow64Packages.stableFull
      pkgs.winetricks
    ]
    ++ lib.optionals e.sierraChart (werkzeuge.sierrachart ++ [
      # Startmenü/Dock: von Anfang an da. Beim ersten Klick installiert es sich selbst.
      (pkgs.makeDesktopItem {
        name = "sierrachart";
        desktopName = "Sierra Chart";
        comment = "Trading-Plattform (läuft über Wine)";
        exec = "sierrachart-starten";
        icon = "office-chart-line";
        categories = [ "Office" "Finance" ];
        startupWMClass = "sierrachart_64.exe";
      })
    ])
    ++ lib.optionals e.ironbeam (werkzeuge.ironbeam ++ [
      (pkgs.makeDesktopItem {
        name = "ironbeam";
        desktopName = "Ironbeam";
        comment = "Ironbeam Trading (läuft über Wine)";
        exec = "ironbeam-starten";
        icon = "office-chart-line";
        categories = [ "Office" "Finance" ];
      })
    ])
    ++ lib.optionals e.ferdium [ pkgs.ferdium ];
}
