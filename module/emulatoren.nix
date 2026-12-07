# ──────────────────────────────────────────────────────────────────────
# Spiele-Emulatoren für Zelda: Breath of the Wild und Tears of the Kingdom.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: spieleEmulatoren (geraete/<gerät>.nix)
#
#   Cemu     = Wii U       → Breath of the Wild (Wii-U-Fassung, läuft am besten)
#   Ryubing  = Switch      → Tears of the Kingdom (und BotW-Switch-Fassung),
#              gepflegte Fortsetzung von Ryujinx, sehr stabil
#   Eden     = Switch      → Alternative zu Ryubing, oft schneller auf schwacher
#              Grafik (Fortsetzung von yuzu)
#
# Installiert werden NUR die Emulatoren. Spiele, Firmware und Schlüssel liest du
# aus deiner eigenen Konsole und deinen eigenen Spielen aus: anleitung/16-emulatoren.md
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  heim = "/home/${e.benutzername}";
in
lib.mkIf e.spieleEmulatoren {
  environment.systemPackages = with pkgs; [
    cemu
    ryubing
    eden
  ];

  # Ordner für deine eigenen Spieldateien (werden nie gelöscht oder überschrieben)
  systemd.tmpfiles.rules = [
    "d ${heim}/Spiele 0755 ${e.benutzername} users -"
    "d ${heim}/Spiele/Wii-U 0755 ${e.benutzername} users -"
    "d ${heim}/Spiele/Switch 0755 ${e.benutzername} users -"
  ];

  # Gamepads (Switch Pro Controller, Joy-Cons, Xbox, PlayStation) sind schon
  # für alle Geräte eingerichtet (module/hardware.nix).
}
