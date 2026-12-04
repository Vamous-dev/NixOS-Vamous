# ──────────────────────────────────────────────────────────────────────
# CachyOS-Optimierungen, Stück für Stück nachgebaut aus "CachyOS-Settings"
# (github.com/CachyOS/CachyOS-Settings, Stand Dezember 2026):
# Prozess-Prioritäten, Speicher, Festplatten, USB-Sticks, Audio-Echtzeit,
# ntsync für Windows-Programme, schnelleres Herunterfahren, Notbremse bei
# vollem Arbeitsspeicher. Bewusst NICHT: x86-64-v3-Programmpakete.
# Alles kommt fertig aus dem Zwischenspeicher, nichts wird stundenlang gebaut.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: cachyosOptimierungen
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  nvidia = e.grafikkarte == "nvidia" || e.grafikkarte == "nvidia-alt";

  # Wie CachyOS "game-performance": Programm mit Höchstleistung starten,
  # Bildschirmschoner/Standby solange aus. Beispiel:  game-performance sierrachart-starten
  # Steam: Rechtsklick → Eigenschaften → Startoptionen:  game-performance %command%
  gamePerformance = pkgs.writeShellApplication {
    name = "game-performance";
    runtimeInputs = with pkgs; [ power-profiles-daemon systemd gnugrep ];
    text = ''
      if ! powerprofilesctl list | grep -q 'performance:'; then exec "$@"; fi
      exec systemd-inhibit --why "game-performance läuft" powerprofilesctl launch \
        -p performance -r "game-performance" -- "$@"
    '';
  };
in
lib.mkIf e.cachyosOptimierungen {
  # Programme im Vordergrund (Spiele, Sierra Chart) bekommen automatisch
  # mehr CPU, Hintergrund-Jobs weniger – mit den Regeln von CachyOS.
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  # Komprimierter Arbeitsspeicher wie bei CachyOS (zstd, großzügig).
  # zswap aus, weil zram schon komprimiert (doppelt wäre langsamer).
  zramSwap = {
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 100;
  };
  boot.kernelParams = [ "zswap.enabled=0" "nowatchdog" ];

  # Höchstleistung ab dem Start (wie "Leistung" im Energie-Menü). Der Lüfter
  # darf etwas mehr arbeiten, dafür reagiert alles sofort. thermald passt auf
  # die Temperatur auf. Umstellen geht jederzeit im Energie-Menü unten rechts.
  systemd.services.hoechstleistung = lib.mkIf (!e.laptop) {
    description = "Energieprofil Leistung einstellen";
    wantedBy = [ "multi-user.target" ];
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "-${pkgs.power-profiles-daemon}/bin/powerprofilesctl set performance"; };
  };

  boot.kernel.sysctl = {
    # Speicher (abgestimmt auf zram, Werte wie CachyOS)
    "vm.swappiness" = 150; # CachyOS setzt 150, sobald zram läuft
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 3;
    "vm.max_map_count" = 2147483642; # viele Spiele brauchen das
    "fs.file-max" = 2097152;
    # Weniger Unterbrechungen
    "kernel.nmi_watchdog" = 0;
    "kernel.split_lock_mitigate" = 0; # verhindert Ruckler in manchen Spielen
    # Netzwerk
    "net.core.netdev_max_backlog" = 4096;
    "net.ipv4.tcp_fastopen" = 3;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    # Sicherheit und Ruhe (wie CachyOS)
    "kernel.kptr_restrict" = 2;
    "kernel.printk" = "3 3 3 3"; # keine Kernel-Meldungen über dem Startbildschirm
    "kernel.sysrq" = 1; # Notfall-Tasten (Alt+Druck+REISUB) bei komplettem Hänger
  };
  boot.kernelModules = [ "tcp_bbr" ];

  # Hardware-Wächter (Watchdog) aus: braucht ein Desktop nicht, spart Unterbrechungen
  boot.blacklistedKernelModules = [ "iTCO_wdt" "sp5100_tco" "wdat_wdt" ];

  # Ton: Echtzeit-Rechte für Audio (keine Knackser), Stromsparen der
  # Soundkarte aus (kein "Plopp" und keine Verzögerung beim ersten Ton).
  security.pam.loginLimits = [
    { domain = "@audio"; type = "-"; item = "rtprio"; value = "99"; }
    { domain = "@audio"; type = "-"; item = "nice"; value = "-11"; }
  ];
  boot.extraModprobeConfig =
    lib.optionalString (!e.laptop) "options snd_hda_intel power_save=0\n"
    + lib.optionalString nvidia "options nvidia NVreg_InitializeSystemMemoryAllocations=0\n"
    + lib.optionalString (e.grafikkarte == "amd") "options amdgpu si_support=1 cik_support=1\noptions radeon si_support=0 cik_support=0\n";
  systemd.services.rtkit-daemon.serviceConfig.LogLevelMax = "info";

  # ntsync: Windows-Programme (Wine, Proton, Sierra Chart) synchronisieren
  # schneller. Wine 11 und GE-Proton nutzen es von selbst, sobald es da ist.
  # Als eigener Dienst, damit ein Kernel ohne ntsync keinen Fehler meldet.
  systemd.services.ntsync-laden = {
    description = "ntsync für Windows-Programme laden";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "-${pkgs.kmod}/bin/modprobe -q ntsync"; };
  };

  # PCI-Wartezeiten wie CachyOS: Soundkarte bekommt Vorrang (weniger Knackser)
  systemd.services.pci-latency = {
    description = "PCI-Wartezeiten anpassen";
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.pciutils}/bin/setpci -s '*:*' latency_timer=20 || true
      ${pkgs.pciutils}/bin/setpci -s '0:0' latency_timer=0 || true
      ${pkgs.pciutils}/bin/setpci -d '*:*:04xx' latency_timer=80 || true
    '';
  };

  environment.systemPackages = [ gamePerformance ];

  # Festplatten, USB-Sticks, Ton und ntsync (Regeln wie CachyOS)
  services.udev.extraRules = ''
    # Passender Festplatten-Scheduler je nach Laufwerk
    ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
    ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
    ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="kyber"

    # USB-Sticks, SD-Karten, alte Festplatten: kleiner Schreibpuffer.
    # Der Fortschrittsbalken stimmt dann, und "Sicher entfernen" geht sofort.
    ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ATTR{removable}=="1", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="268435456"
    ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="268435456"
    ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="mmcblk[0-9]*", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="268435456"
    ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_BUS}=="usb", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="16777216"

    # Interne Festplatten mit Drehscheibe: nicht ständig schlafen legen
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", ENV{ID_USB_DRIVER}=="", ENV{ID_BUS}=="ata", RUN+="${pkgs.hdparm}/bin/hdparm -B 254 -S 0 /dev/%k"
  '' + lib.optionalString (!e.laptop) ''
    # SATA ohne Stromsparen (Desktop): keine Aussetzer
    ACTION=="add", SUBSYSTEM=="scsi_host", KERNEL=="host*", ATTR{link_power_management_supported}=="1", ATTR{link_power_management_policy}=="*", ATTR{link_power_management_policy}="max_performance"
  '' + ''
    # Audio-Echtzeit: genaue Zeitgeber für die Audio-Gruppe
    KERNEL=="rtc0", GROUP="audio"
    KERNEL=="hpet", GROUP="audio"
    DEVPATH=="/devices/virtual/misc/cpu_dma_latency", OWNER="root", GROUP="audio", MODE="0660"

    # ntsync für den angemeldeten Benutzer freigeben
    KERNEL=="ntsync", TAG+="uaccess"
  '' + lib.optionalString nvidia ''
    # NVIDIA: Grafikkarte darf im Leerlauf Strom sparen
    ACTION=="add|bind", SUBSYSTEM=="pci", DRIVERS=="nvidia", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", TEST=="power/control", ATTR{power/control}="auto"
  '';

  # Große Speicherseiten nur bei Bedarf (weniger Ruckler)
  systemd.tmpfiles.rules = [
    "w! /sys/kernel/mm/transparent_hugepage/defrag - - - - defer+madvise"
    "e /var/lib/systemd/coredump - - - 3d" # Absturzberichte nach 3 Tagen löschen
  ];

  # Schneller herunterfahren, mehr offene Dateien erlaubt (Spiele, Wine),
  # kleine Systemprotokolle
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
    DefaultLimitNOFILE = "2048:2097152";
  };
  systemd.user.settings.Manager = {
    DefaultTimeoutStopSec = "10s";
    DefaultLimitNOFILE = "1024:1048576";
  };
  services.journald.settings.Journal.SystemMaxUse = "50M";

  # Notbremse bei vollem Arbeitsspeicher: statt dass der PC minutenlang
  # einfriert, wird nur der schuldige Hintergrund-Dienst beendet.
  # Deine Programme (Sierra Chart, Browser, Claude) sind ausgenommen.
  systemd.oomd = {
    enable = true;
    enableSystemSlice = true;
  };
  systemd.slices.system.sliceConfig = {
    ManagedOOMSwap = "kill";
    ManagedOOMMemoryPressure = "kill";
    ManagedOOMMemoryPressureLimit = "80%";
  };
  systemd.user.slices.session.sliceConfig.ManagedOOMPreference = "omit";

  # Programme des Benutzers dürfen CPU/Speicher selbst einteilen (für Spiele, Wine)
  systemd.services."user@".serviceConfig.Delegate = "cpu cpuset io memory pids";

  # Hardware-Interrupts auf alle Kerne verteilen
  services.irqbalance.enable = true;
}
