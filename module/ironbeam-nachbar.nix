# ──────────────────────────────────────────────────────────────────────
# Ironbeam-Nachbar: Meldung, wenn Ironbeam auf einem anderen PC im Heimnetz läuft
# oder verbunden ist, und dringende Warnung, wenn es auf zwei PCs gleichzeitig läuft.
# Der andere PC braucht dafür den kleinen Melder (Windows: windows/ironbeam-melder.ps1,
# Anleitung: anleitung/18-ironbeam-zweiter-pc.md; NixOS: dieser Baustein).
# Öffnet dafür im Heimnetz den UDP-Port 47811 (nur Status-Meldungen, keine Daten).
# Nachsehen: journalctl --user -u ironbeam-nachbar
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix (ironbeamNachbar).
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = (e.ironbeamNachbar or true) && (e.ironbeam or false);
  nachbar = pkgs.writers.writePython3Bin "ironbeam-nachbar" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/ironbeam-nachbar.py);
in
lib.mkIf an {
  networking.firewall.allowedUDPPorts = [ 47811 ];
  systemd.user.services.ironbeam-nachbar = {
    description = "Ironbeam-Nachbar: meldet Ironbeam auf anderen PCs im Heimnetz";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    path = [ pkgs.libnotify ];
    serviceConfig = {
      ExecStart = "${nachbar}/bin/ironbeam-nachbar";
      Restart = "always";
      RestartSec = 30;
      Nice = 10;
    };
  };
}
