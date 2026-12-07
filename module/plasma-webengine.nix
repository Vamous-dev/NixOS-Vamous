# ──────────────────────────────────────────────────────────────────────
# Webseiten-Widgets auf dem KDE-Schreibtisch (CME Liquidity Tool, BTC-Chart)
# brauchen das Qt-Modul „QtWebEngine“. Die Arbeitsfläche (plasmashell) findet es
# nicht von selbst („module "QtWebEngine" is not installed“), darum bekommt sie
# den Pfad hier fest mit. Gilt beim Neustart der Arbeitsfläche (widgets-reload
# macht das nach system-apply automatisch) und nach jedem Anmelden.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  noetig = e.desktop == "kde" && (e.btcChart or false); # CME-Widget braucht es seit 5.34 nicht mehr
in
lib.mkIf noetig {
  environment.systemPackages = [ pkgs.kdePackages.qtwebengine ];
  # Nur ein Zusatz zum Plasma-Dienst (Drop-in), der Rest des Dienstes bleibt wie er ist.
  # Der plasmashell-Starter hängt seine eigenen Pfade davor, nichts geht verloren.
  systemd.user.services.plasma-plasmashell = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false; # PATH der Sitzung behalten (sonst starten Programme aus dem Menü nicht)
    environment.NIXPKGS_QT6_QML_IMPORT_PATH = "${pkgs.kdePackages.qtwebengine}/lib/qt-6/qml";
  };
}
