# ──────────────────────────────────────────────────────────────────────
# Sicherheitsregeln: liest die fertige Konfiguration (ohne etwas zu bauen)
# und prüft feste Regeln, z.B. "Firewall an", "sudo nur mit Passwort",
# "nur bekannte Türen (Ports) offen". Kommt eine neue offene Tür dazu,
# meldet die Prüfung das, bis sie hier mit Grund eingetragen ist.
# Gestartet von .github/workflows/sicherheit.yml. HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, system }:
let
  c = system.config;
  o = system.options;
  fw = c.networking.firewall;

  # Absichtlich offene Türen (Port → Grund). Neue Türen müssen hier begründet werden.
  bekannteTcp = {
    "22000" = "Syncthing";
    "53317" = "LocalSend";
    "27036" = "Steam Remote Play";
    "27037" = "Steam Remote Play";
    "27040" = "Steam Spiele-Übertragung";
    "1714-1764" = "KDE Connect / GSConnect";
  };
  bekannteUdp = bekannteTcp // {
    "5353" = "Geräte im Heimnetz finden (mDNS, Drucker)";
    "21027" = "Syncthing findet deine Geräte";
    "47811" = "Ironbeam-Nachbar (Status-Meldung)";
    "47812" = "Trade-Aufnahme (Status Backup-PC)";
    "10400" = "Steam Remote Play";
    "10401" = "Steam Remote Play";
    "27031-27035" = "Steam Remote Play";
    "27031-27036" = "Steam Remote Play";
  };
  alsText = map toString;
  bereiche = map (r: "${toString r.from}-${toString r.to}");
  tcp = alsText fw.allowedTCPPorts ++ bereiche fw.allowedTCPPortRanges;
  udp = alsText fw.allowedUDPPorts ++ bereiche fw.allowedUDPPortRanges;
  fremdTcp = lib.filter (p: !(bekannteTcp ? ${p})) (lib.unique tcp);
  fremdUdp = lib.filter (p: !(bekannteUdp ? ${p})) (lib.unique udp);
  # Interne Netze (Container, VPN) zählen nicht als Tür nach außen.
  fremdeSchnittstellen = lib.filterAttrs (n: v: !(lib.hasPrefix "podman" n || lib.hasPrefix "docker" n || lib.hasPrefix "waydroid" n || lib.hasPrefix "virbr" n || lib.hasPrefix "incusbr" n || lib.hasPrefix "lxc" n)
    && (v.allowedTCPPorts != [ ] || v.allowedUDPPorts != [ ] || v.allowedTCPPortRanges != [ ] || v.allowedUDPPortRanges != [ ])) fw.interfaces;

  nutzer = lib.filterAttrs (_: u: u.isNormalUser) c.users.users;
  rootGleich = [ "docker" "lxd" "incus-admin" "libvirtd" ];
  ssh = c.services.openssh;
  mitig = lib.filter (p: lib.hasPrefix "mitigations=off" p || p == "nopti" || p == "nospectre_v2" || p == "spectre_v2=off") c.boot.kernelParams;

  regel = wichtig: ok: name: detail: { inherit wichtig ok name detail; };
in
[
  (regel true fw.enable "Firewall ist an" "networking.firewall.enable")
  (regel true (fremdTcp == [ ] && fremdUdp == [ ] && fremdeSchnittstellen == { }) "Nur bekannte Türen (Ports) sind offen"
    ("TCP: ${lib.concatStringsSep ", " (lib.unique tcp)} · UDP: ${lib.concatStringsSep ", " (lib.unique udp)}"
      + lib.optionalString (fremdTcp ++ fremdUdp != [ ]) " · NEU/UNBEKANNT: ${lib.concatStringsSep ", " (fremdTcp ++ fremdUdp)}"
      + lib.optionalString (fremdeSchnittstellen != { }) " · Schnittstellen: ${lib.concatStringsSep ", " (lib.attrNames fremdeSchnittstellen)}"))
  (regel true (!ssh.enable || (ssh.settings.PasswordAuthentication == false && ssh.settings.PermitRootLogin == "no"))
    "Fernzugriff (SSH) aus oder nur mit Schlüssel" (if ssh.enable then "SSH an" else "SSH aus"))
  (regel true c.security.sudo.wheelNeedsPassword "sudo verlangt ein Passwort" "security.sudo.wheelNeedsPassword")
  (regel true (lib.all (r: lib.all (cmd: !(builtins.isAttrs cmd) || !(lib.elem "NOPASSWD" cmd.options)) r.commands) c.security.sudo.extraRules)
    "Keine Befehle mit sudo OHNE Passwort" "security.sudo.extraRules")
  (regel true (!c.services.displayManager.autoLogin.enable) "Keine automatische Anmeldung ohne Passwort" "services.displayManager.autoLogin")
  (regel true (lib.all (u: u.initialPassword == null && u.password == null && (u.hashedPassword == null || u.hashedPassword == "!")) (lib.attrValues nutzer))
    "Kein Passwort steht in der (öffentlichen) Konfiguration" "Passwort wird erst bei der Einrichtung gesetzt")
  (regel true (lib.all (u: u.homeMode == "700") (lib.attrValues nutzer)) "Eigene Ordner sind für andere Nutzer gesperrt"
    (lib.concatStringsSep ", " (lib.mapAttrsToList (n: u: "${n}=${u.homeMode}") nutzer)))
  (regel true (lib.all (u: lib.intersectLists rootGleich u.extraGroups == [ ]) (lib.attrValues nutzer))
    "Keine Gruppe, die heimlich Admin-Rechte gibt (docker, libvirtd ...)"
    (lib.concatStringsSep ", " (lib.mapAttrsToList (n: u: "${n}: ${lib.concatStringsSep " " u.extraGroups}") nutzer)))
  (regel true (lib.all (x: x == "root") c.nix.settings.trusted-users)
    "Nur root darf dem Nix-Paketsystem fremde Quellen unterschieben" (lib.concatStringsSep " " c.nix.settings.trusted-users))
  (regel true (mitig == [ ]) "CPU-Schutz gegen Spectre & Co. ist an" (if mitig == [ ] then "keine Abschaltung" else lib.concatStringsSep " " mitig))
  (regel true ((c.nixpkgs.config.permittedInsecurePackages or [ ]) == [ ]) "Keine als unsicher bekannten Pakete freigeschaltet"
    (lib.concatStringsSep ", " (c.nixpkgs.config.permittedInsecurePackages or [ ])))
  (regel true (!c.services.syncthing.enable || lib.hasPrefix "127.0.0.1" c.services.syncthing.guiAddress)
    "Syncthing-Weboberfläche nur am eigenen PC erreichbar" (c.services.syncthing.guiAddress or "aus"))
  (regel false c.networking.networkmanager.enable "WLAN-Verwaltung (NetworkManager) an" "")
  (regel false (c.boot.kernel.sysctl."kernel.kptr_restrict" or 0 >= 1) "Kernel-Adressen sind versteckt (kptr_restrict)" (toString (c.boot.kernel.sysctl."kernel.kptr_restrict" or 0)))
  (regel false c.security.apparmor.enable "AppArmor (Programme einsperren) an" "Zusatzschutz, unter NixOS selten genutzt")
  (regel false (!c.services.openssh.enable) "SSH-Dienst gar nicht installiert" "")
]
