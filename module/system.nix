# ──────────────────────────────────────────────────────────────────────
# Grundsystem: Start, Zeit, Netzwerk, Ton, Benutzer, Wartung.
# HIER MUSST DU NICHTS ÄNDERN – alles kommt aus den Einstellungen.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  uefi = e.firmware == "uefi";
in
{
  # ─── Start (Bootloader) ───
  # systemd-boot: schlicht und schnell, findet Windows, wenn es dieselbe Boot-Partition nutzt.
  # GRUB: findet Windows auch auf einer EIGENEN Boot-Partition (so ist es beim PC).
  # Ohne UEFI (Libreboot, Canoeboot, Skulls, Heads) gibt es nur GRUB.
  boot.loader.systemd-boot.enable = uefi && e.bootmenue == "systemd-boot";
  boot.loader.systemd-boot.configurationLimit = e.startmenueEintraege;
  boot.loader.grub = lib.mkIf (!uefi || e.bootmenue == "grub") {
    enable = true;
    efiSupport = uefi;
    # UEFI und Heads: nur das Startmenü schreiben. BIOS: GRUB auf die Festplatte.
    device = if e.firmware == "bios" then e.bootFestplatte else "nodev";
    useOSProber = e.firmware != "heads"; # sucht Windows und trägt es ins Startmenü ein
    configurationLimit = e.startmenueEintraege;
  };
  # Startmenü 5 Sekunden zeigen: Windows oder einen alten Stand wählen.
  boot.loader.timeout = 5;
  boot.loader.efi.canTouchEfiVariables = uefi;
  boot.supportedFilesystems = [ "ntfs" ]; # Windows-Laufwerke
  boot.plymouth.enable = true; # schöner Startbildschirm

  # Gerätename für die Hilfsbefehle (welches System ist das?)
  environment.etc."nixos-geraet".text = e.geraet;

  # ─── Zeit ───
  time.timeZone = e.zeitzone;
  # Windows und Linux speichern die Uhrzeit verschieden. Bei Dual-Boot
  # machen wir es wie Windows, damit die Uhr nicht springt.
  time.hardwareClockInLocalTime = e.windowsDualBoot;
  # Sehr genaue Uhrzeit (wichtig fürs Trading).
  services.timesyncd.enable = lib.mkForce false;
  services.chrony.enable = true;

  # ─── Netzwerk ───
  networking.hostName = e.computername;
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  # ─── Ton ───
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ─── Bluetooth (Maus, Kopfhörer) ───
  hardware.bluetooth = {
    enable = e.bluetooth;
    powerOnBoot = e.bluetooth;
    settings.General = {
      Experimental = true; # zeigt den Akkustand von Maus/Kopfhörern
      FastConnectable = true; # Maus verbindet sich nach dem Start schneller
    };
  };

  # ─── Drucker & Scanner ───
  services.printing.enable = e.drucker;
  services.avahi = lib.mkIf e.drucker {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  hardware.sane.enable = e.drucker;

  # ─── Dein Benutzer ───
  users.users.${e.benutzername} = {
    isNormalUser = true;
    description = e.anzeigename;
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" ]
      ++ lib.optionals e.drucker [ "lp" "scanner" ];
  };

  # ─── Firmware & Geräte-Updates ───
  hardware.enableRedistributableFirmware = true;
  services.fwupd.enable = true;

  # ─── Komprimierter Arbeitsspeicher ───
  zramSwap.enable = true;

  # ─── Nix selbst ───
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    # Nur root darf Nix-Einstellungen umgehen (dein Benutzer baut trotzdem ganz normal).
    trusted-users = [ "root" ];
    # Notbremse: Wird die Festplatte beim Bauen knapp (unter 2 GB),
    # räumt Nix automatisch bis 10 GB frei.
    min-free = 2 * 1024 * 1024 * 1024;
    max-free = 10 * 1024 * 1024 * 1024;
  };
  # Heruntergeladene Linux-Programme (und pip-Pakete mit Binärteilen) laufen lassen,
  # statt mit "No such file or directory" abzubrechen.
  programs.nix-ld.enable = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than ${toString e.aufraeumenNachTagen}d";
  };

  environment.systemPackages = with pkgs; [
    git wget curl unzip p7zip htop btop fastfetch pciutils usbutils (lib.lowPrio ntfs3g)
  ];
  programs.git.enable = true;
}
