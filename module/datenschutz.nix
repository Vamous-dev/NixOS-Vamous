# ──────────────────────────────────────────────────────────────────────
# Datenschutz: verschlüsseltes DNS, Programm-Firewall.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  anbieter = {
    # Mullvad (Schweden): speichert nichts, filtert nichts
    mullvad = [ "194.242.2.2#dns.mullvad.net" "2a07:e340::2#dns.mullvad.net" ];
    # Quad9 (Schweiz, gemeinnützig): blockt Schadseiten
    quad9 = [ "9.9.9.9#dns.quad9.net" "149.112.112.112#dns.quad9.net" "2620:fe::fe#dns.quad9.net" "2620:fe::9#dns.quad9.net" ];
    # dns0.eu (Frankreich, gemeinnützig, EU)
    dns0 = [ "193.110.81.0#dns0.eu" "185.253.5.0#dns0.eu" "2a0f:fc80::#dns0.eu" "2a0f:fc81::#dns0.eu" ];
  };
in
{
  # Verschlüsseltes DNS über Quad9 (Schweiz, gemeinnützig, blockt Schadseiten).
  # Dein Internetanbieter sieht dann nicht mehr, welche Seiten du aufrufst.
  # (Portmaster braucht systemd-resolved ebenfalls, um Programme zu erkennen.)
  services.resolved = lib.mkIf (e.dnsVerschluesselung || e.programmFirewall == "portmaster") {
    enable = true;
    settings.Resolve = lib.mkIf e.dnsVerschluesselung {
      DNS = anbieter.${e.dnsAnbieter};
      # "~." = ALLE Anfragen gehen an diesen Anbieter, nie an den Router/Internetanbieter.
      # Funktioniert immer, auch ganz ohne VPN. (Ein aktives VPN darf sein eigenes DNS nutzen.)
      Domains = [ "~." ];
      DNSOverTLS = "true"; # immer verschlüsselt, kein Rückfall auf unverschlüsselt
      DNSSEC = "allow-downgrade";
      FallbackDNS = [ ]; # keine versteckten Ersatz-Server
    };
  };
  networking.networkmanager.dns = lib.mkIf e.dnsVerschluesselung "systemd-resolved";

  # ─── Programm-Firewall (genau eine) ───
  # OpenSnitch: Fenster bei jedem Programm, das ins Internet will.
  services.opensnitch = lib.mkIf (e.programmFirewall == "opensnitch") {
    enable = true;
    settings = {
      DefaultAction = "allow"; # unbeantwortet = erlauben (Trading darf nie blockiert werden)
      DefaultDuration = "always";
      InterceptUnknown = true;
    };
  };
  environment.systemPackages = lib.optionals (e.programmFirewall == "opensnitch") [ pkgs.opensnitch-ui ];
  # Oberfläche beim Anmelden automatisch starten
  environment.etc."xdg/autostart/opensnitch-ui.desktop" = lib.mkIf (e.programmFirewall == "opensnitch") {
    source = "${pkgs.opensnitch-ui}/share/applications/opensnitch_ui.desktop";
  };

  # Portmaster: Oberfläche startet automatisch mit dem Desktop.
  services.portmaster.enable = e.programmFirewall == "portmaster";
}
