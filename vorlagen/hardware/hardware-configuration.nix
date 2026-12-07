# PLATZHALTER-HARDWARE
# ──────────────────────────────────────────────────────────────────────
# Diese Datei ist nur ein Platzhalter, damit die automatischen Prüfungen
# auf GitHub funktionieren. Bei der Einrichtung auf deinem PC ersetzt
# das Skript  einrichten.sh  sie automatisch durch die echte Beschreibung
# deiner Festplatten und Hardware. Du musst hier NICHTS tun.
# ──────────────────────────────────────────────────────────────────────
{ lib, ... }:
{
  einrichtung.platzhalter = true;

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
  };
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
