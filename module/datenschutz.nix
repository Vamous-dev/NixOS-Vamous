# ──────────────────────────────────────────────────────────────────────
# Datenschutz: Programm-Firewall (wählbar).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, einstellungen, ... }:
let
  e = einstellungen;
in
{
  # (Verschlüsseltes DNS wurde entfernt: das DNS kommt wieder ganz normal
  #  vom Router bzw. vom VPN.) Portmaster braucht systemd-resolved.
  services.resolved.enable = lib.mkIf (e.programmFirewall == "portmaster") true;

  # ─── Programm-Firewall (genau eine) ───
  # Portmaster: Oberfläche startet automatisch mit dem Desktop.
  services.portmaster.enable = e.programmFirewall == "portmaster";
}
