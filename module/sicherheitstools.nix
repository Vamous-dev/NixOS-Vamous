# ──────────────────────────────────────────────────────────────────────
# Sicherheits-Werkzeuge wie bei Kali Linux – nativ, ohne Container.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: hackerTools
# Rechtlicher Hinweis: Nur an eigenen Geräten/Netzen oder mit Erlaubnis nutzen.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
in
lib.mkIf e.hackerTools {
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark; # mit Oberfläche
  };
  users.users.${e.benutzername}.extraGroups = [ "wireshark" ];

  environment.systemPackages = with pkgs; [
    # Netzwerk erkunden
    nmap rustscan masscan netcat-openbsd socat tcpdump bettercap
    # Web-Anwendungen
    burpsuite zap sqlmap nikto gobuster ffuf feroxbuster dirb wfuzz wpscan nuclei mitmproxy
    # Passwörter
    hashcat john thc-hydra hashid cewl crunch
    # WLAN
    aircrack-ng
    # Windows-/Firmennetze
    netexec enum4linux-ng responder
    # Informationen sammeln (OSINT)
    amass subfinder theharvester recon-ng
    # Exploits
    metasploit exploitdb
    # Reverse Engineering
    ghidra radare2 binwalk
    # Anonymität
    proxychains-ng
    # Wortlisten (liegen in /run/current-system/sw/share/wordlists)
    seclists wordlists
  ];
}
