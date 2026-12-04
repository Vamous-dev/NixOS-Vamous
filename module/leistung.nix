# ──────────────────────────────────────────────────────────────────────
# Leistung für ALLE Geräte: nur Einstellungen, die nichts riskieren.
# Ideen aus CachyOS, Fedora/Bazzite, Nobara und der NixOS-Gemeinschaft.
# Die stärkeren Einstellungen nur für den NUC stehen in cachyos.nix.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ config, lib, einstellungen, ... }:
let
  e = einstellungen;
in
{
  # Updates und Bauen laufen nur mit übriger Kraft. Sierra Chart, Browser
  # und Maus bleiben flüssig, auch während system-update arbeitet.
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  # Schnellerer Start: nicht aufs Netzwerk warten (WLAN verbindet sich trotzdem).
  systemd.services.NetworkManager-wait-online.enable = false;

  # /tmp bei jedem Start leeren (kein Datenmüll über Monate)
  boot.tmp.cleanOnBoot = true;

  # Aktuelle Firmware und CPU-Microcode (Fehlerbehebungen von Intel/AMD)
  hardware.enableRedistributableFirmware = true;

  # btrfs wie bei Fedora und CachyOS: Dateien komprimiert (mehr Platz, oft
  # sogar schneller) und kein Schreiben bei jedem Lesen (noatime).
  # Gilt für die ganze Partition inkl. /home. Nur wenn wirklich btrfs.
  fileSystems."/".options = lib.mkIf (config.fileSystems."/".fsType == "btrfs") [ "noatime" "compress=zstd:1" ];

  # KDE-Dateisuche: nur Dateinamen, nicht jeden Dateiinhalt lesen
  # (spart viel CPU und Festplatte; die Suche nach Namen geht weiter).
  environment.etc."xdg/baloofilerc" = lib.mkIf (e.desktop == "kde") {
    text = ''
      [General]
      only basic indexing=true
      exclude folders[$e]=$HOME/.local/share/wine-sierrachart/,$HOME/.cache/,$HOME/Videos/OBS/
    '';
  };
}
