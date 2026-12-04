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

  # ─── Intel (z.B. Intel-Grafik im PC) ───
  hardware.graphics.extraPackages = lib.mkIf (g == "intel") (with pkgs; [
    intel-media-driver # Video-Beschleunigung (YouTube, OBS, HandBrake)
    vpl-gpu-rt # Intel Quick Sync für schnelle Video-Kodierung
    intel-compute-runtime
  ]);
  environment.sessionVariables = lib.mkIf (g == "intel") { LIBVA_DRIVER_NAME = "iHD"; };

  # ─── AMD ───
  hardware.amdgpu.initrd.enable = g == "amd";

  # ─── Nvidia ───
  services.xserver.videoDrivers = lib.mkIf (g == "nvidia") [ "nvidia" ];
  hardware.nvidia = lib.mkIf (g == "nvidia") {
    modesetting.enable = true;
    open = true; # empfohlener Treiber für aktuelle Karten (ab RTX 20xx)
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };
}
