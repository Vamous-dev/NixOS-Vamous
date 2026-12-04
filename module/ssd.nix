# ──────────────────────────────────────────────────────────────────────
# SSD-Pflege (TRIM) auch durch die Festplatten-Verschlüsselung hindurch.
# TRIM sagt der SSD, welche Bereiche frei sind: hält sie schnell und
# langlebig. Wöchentlich läuft "fstrim" (ist in NixOS schon an).
# Gilt automatisch für jede verschlüsselte Partition (LUKS), egal wie sie heißt.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, ... }:
{
  options.boot.initrd.luks.devices = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.allowDiscards = lib.mkDefault true;
    });
  };
  config.services.fstrim.enable = lib.mkDefault true;
}
