# ──────────────────────────────────────────────────────────────────────
# CachyOS-Optimierungen (nachgebaut aus "CachyOS-Settings"):
# Prozess-Prioritäten, Speicher, Festplatten, schnelleres Herunterfahren.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: cachyosOptimierungen
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
in
lib.mkIf e.cachyosOptimierungen {
  # Programme im Vordergrund (Spiele, Sierra Chart) bekommen automatisch
  # mehr CPU, Hintergrund-Jobs weniger – mit den Regeln von CachyOS.
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  # Komprimierter Arbeitsspeicher wie bei CachyOS (zstd, großzügig)
  zramSwap = {
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 100;
  };

  boot.kernel.sysctl = {
    # Speicher (abgestimmt auf zram)
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_bytes" = 268435456;
    "vm.dirty_background_bytes" = 67108864;
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.max_map_count" = 2147483642; # viele Spiele brauchen das
    # Weniger Unterbrechungen
    "kernel.nmi_watchdog" = 0;
    "kernel.split_lock_mitigate" = 0; # verhindert Ruckler in manchen Spielen
    # Netzwerk
    "net.core.netdev_max_backlog" = 4096;
    "net.ipv4.tcp_fastopen" = 3;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    # Sicherheit (wie CachyOS)
    "kernel.kptr_restrict" = 2;
  };
  boot.kernelModules = [ "tcp_bbr" ];

  # Passender Festplatten-Scheduler je nach Laufwerk
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
    ACTION=="add|change", KERNEL=="sd[a-z]|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
  '';

  # Große Speicherseiten nur bei Bedarf (weniger Ruckler)
  systemd.tmpfiles.rules = [
    "w! /sys/kernel/mm/transparent_hugepage/defrag - - - - defer+madvise"
  ];

  # Schneller herunterfahren, kleine Systemprotokolle
  systemd.settings.Manager.DefaultTimeoutStopSec = "15s";
  services.journald.settings.Journal.SystemMaxUse = "50M";

  # Hardware-Interrupts auf alle Kerne verteilen
  services.irqbalance.enable = true;
}
