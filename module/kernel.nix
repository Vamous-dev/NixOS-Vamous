# ──────────────────────────────────────────────────────────────────────
# Kernel und CPU-Scheduler (CachyOS-Kernel mit BORE oder sched-ext).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, inputs, einstellungen, ... }:
let
  e = einstellungen;
  cachy = e.kernel == "cachyos";
  cachyName = "linuxPackages-cachyos-bore-lto-x86_64-v3";
  # Plan B: Fehlt der CachyOS-Kernel (Projekt eingestellt, umbenannt, ...),
  # nimmt das System automatisch den Zen-Kernel und meldet das, statt abzubrechen.
  cachyDa = cachy && (pkgs.cachyosKernels or { }) ? ${cachyName};
  ersatz = cachy && !cachyDa;
  # BORE gibt es nur im CachyOS-Kernel. Beim Ersatz übernimmt scx_lavd.
  scheduler = if ersatz && e.cpuScheduler == "bore" then "lavd" else e.cpuScheduler;
in
{
  warnings = lib.optional ersatz ''
    CachyOS-Kernel nicht gefunden – es läuft automatisch der Zen-Kernel (fast genauso schnell).
    Damit diese Meldung verschwindet: in geraete/<gerät>.nix  kernel = "zen";  setzen.
  '';

  nixpkgs.overlays = lib.mkIf cachy [ inputs.nix-cachyos-kernel.overlays.pinned ];

  # Beim Surface setzt das Surface-Modul den passenden Kernel (mit Touch-Treibern).
  boot.kernelPackages = lib.mkIf (!e.surface) (
    if cachyDa then
      # BORE-Scheduler, mit Clang-LTO gebaut, für moderne CPUs (x86-64-v3)
      pkgs.cachyosKernels.${cachyName}
    else if e.kernel == "zen" || ersatz then
      pkgs.linuxPackages_zen # Plan B: Zen-Kernel aus NixOS selbst, ebenfalls auf Tempo getrimmt
    else if e.kernel == "neu" then
      pkgs.linuxPackages_latest
    else
      pkgs.linuxPackages # Langzeit-Kernel (LTS)
  );

  # Surface: Touch-Dienst an (Kernel kommt aus dem Surface-Modul, siehe flake.nix)
  services.iptsd.enable = e.surface;

  # sched-ext: CachyOS-Scheduler als Programm (lavd = Gaming, bpfland = Desktop)
  services.scx-loader = lib.mkIf (scheduler == "lavd" || scheduler == "bpfland") {
    enable = true;
    config.default_sched = "scx_${scheduler}";
  };

  # Fertige CachyOS-Kernel aus dem Zwischenspeicher laden (sonst ca. 1 Std. bauen).
  nix.settings = lib.mkIf (cachyDa && e.cachyosZwischenspeicher) {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };
}
