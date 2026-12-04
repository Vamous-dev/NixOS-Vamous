# ──────────────────────────────────────────────────────────────────────
# Grafiktreiber – passend zu  grafikkarte  in einstellungen.nix
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ config, pkgs, lib, einstellungen, ... }:
let
  g = einstellungen.grafikkarte;
in
{
  hardware.graphics = {
    enable = true;
    enable32Bit = true; # für Wine und Spiele
  };

  # ─── Intel (z.B. Iris Xe im NUC) ───
  hardware.graphics.extraPackages = lib.mkIf (g == "intel") (with pkgs; [
    intel-media-driver # Video-Beschleunigung (YouTube, OBS, HandBrake)
    vpl-gpu-rt # Intel Quick Sync für schnelle Video-Kodierung
    intel-compute-runtime
  ]);
  environment.sessionVariables = lib.mkIf (g == "intel") { LIBVA_DRIVER_NAME = "iHD"; };

  # ─── AMD ───
  hardware.amdgpu.initrd.enable = g == "amd";

  # ─── Nvidia ───
  # "nvidia"     = ab GTX 16xx / RTX 20xx: neuester Treiber (offene Kernel-Module)
  # "nvidia-alt" = GTX 9xx / 10xx (z.B. Surface Studio 1/2): letzter Treiber, der sie kann
  services.xserver.videoDrivers = lib.mkIf (g == "nvidia" || g == "nvidia-alt") [ "nvidia" ];
  hardware.nvidia = lib.mkIf (g == "nvidia" || g == "nvidia-alt") {
    modesetting.enable = true;
    open = g == "nvidia";
    nvidiaSettings = true;
    package = if g == "nvidia" then config.boot.kernelPackages.nvidiaPackages.stable
      else config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };
}
