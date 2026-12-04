# ──────────────────────────────────────────────────────────────────────
# Gaming "wie bei Nobara": alles fertig eingerichtet.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: gaming
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
in
lib.mkIf e.gaming {
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    gamescopeSession.enable = true; # "Steam Big Picture" als eigene Sitzung
    protontricks.enable = true;
    # Proton-GE: bessere Kompatibilität für Windows-Spiele (wie bei Nobara)
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  programs.gamemode.enable = true; # Spiele automatisch beschleunigen
  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  environment.systemPackages = with pkgs; [
    lutris # Spiele aus allen Quellen
    heroic # Epic, GOG, Amazon
    protonplus # Proton-/Wine-Versionen per Klick verwalten
    mangohud # FPS-Anzeige
    goverlay # Oberfläche für MangoHud
    vkbasalt # Bildschärfe/Filter
  ];

  users.users.${e.benutzername}.extraGroups = [ "gamemode" ];
}
