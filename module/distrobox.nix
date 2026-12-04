# ──────────────────────────────────────────────────────────────────────
# Distrobox: fertige Debian-, Fedora- und Arch-Box.
# Werden beim ersten Anmelden automatisch im Hintergrund angelegt.
# Programme daraus installieren: BoxBuddy öffnen → Box wählen → "Paket installieren".
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: distrobox
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;

  # Beschreibung der Boxen (distrobox assemble)
  boxen = pkgs.writeText "distrobox-boxen.ini" ''
    [debian]
    image=docker.io/library/debian:13
    pull=true
    additional_packages="git curl wget nano bash-completion locales"
    init_hooks="sed -i 's/# de_DE.UTF-8/de_DE.UTF-8/' /etc/locale.gen && locale-gen"

    [fedora]
    image=registry.fedoraproject.org/fedora:43
    pull=true
    additional_packages="git curl wget nano bash-completion glibc-langpack-de"

    [arch]
    image=docker.io/library/archlinux:latest
    pull=true
    additional_packages="git curl wget nano bash-completion base-devel"
  '';

  anlegen = pkgs.writeShellApplication {
    name = "distrobox-boxen-anlegen";
    runtimeInputs = with pkgs; [ distrobox podman coreutils gnugrep libnotify ];
    text = ''
      fehlt=0
      for box in debian fedora arch; do
        podman container exists "$box" || fehlt=1
      done
      [ "$fehlt" = 1 ] || exit 0
      notify-send -i boxbuddy "Distrobox" "Richte Debian-, Fedora- und Arch-Box ein (einmalig, einige Minuten) ..." || true
      if distrobox assemble create --file ${boxen}; then
        notify-send -i boxbuddy "Distrobox" "Fertig! Öffne BoxBuddy, um Programme zu installieren." || true
      else
        notify-send -u critical "Distrobox" "Einrichtung fehlgeschlagen. Später nochmal: distrobox-boxen-anlegen" || true
        exit 1
      fi
    '';
  };
in
lib.mkIf e.distrobox {
  environment.systemPackages = [ anlegen ];

  systemd.user.services.distrobox-boxen = {
    description = "Debian-, Fedora- und Arch-Box anlegen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    path = [ "/run/wrappers" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${anlegen}/bin/distrobox-boxen-anlegen";
      TimeoutStartSec = "30min";
    };
  };
}
