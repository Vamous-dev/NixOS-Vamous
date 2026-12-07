# ──────────────────────────────────────────────────────────────────────
# Claude Desktop – die OFFIZIELLE Linux-App von Anthropic, direkt im System
# (ohne Distrobox). Anthropic liefert sie nur als Debian-Paket (.deb).
# Darum: Das Paket wird von downloads.claude.ai geladen, auf die
# Signatur geprüft, entpackt und in einer passenden Laufzeit-Umgebung
# (FHS) gestartet. Updates holt es jeden Montag selbst (oder per Befehl).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  inherit (import ../pakete/claude-desktop.nix { inherit pkgs; }) installieren starten;
in
lib.mkIf e.claudeDesktop {
  environment.systemPackages = [
    installieren
    starten
    (pkgs.makeDesktopItem {
      name = "claude-desktop";
      desktopName = "Claude";
      exec = "claude-desktop-starten %U";
      icon = "claude-desktop";
      # Damit das laufende Claude-Fenster auf diesem Dock-Symbol landet
      # und nicht als zweites Symbol ganz rechts
      startupWMClass = "Claude";
      categories = [ "Office" "Utility" ];
      mimeTypes = [ "x-scheme-handler/claude" ]; # Login-Rückleitung aus dem Browser
    })
  ];
  # Cowork braucht Zugriff auf die Virtualisierung
  users.users.${e.benutzername}.extraGroups = [ "kvm" ];
  boot.kernelModules = [ "vhost_vsock" ];

  # Jeden Montag 10 Uhr nach Updates schauen (still, nur Protokoll)
  systemd.user.services.claude-desktop-update = {
    description = "Claude Desktop aktualisieren";
    serviceConfig = { Type = "oneshot"; ExecStart = "${installieren}/bin/claude-desktop-install"; };
  };
  systemd.user.timers.claude-desktop-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "Mon 10:00"; Persistent = true; };
  };
}
