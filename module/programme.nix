# ──────────────────────────────────────────────────────────────────────
# Programme – gesteuert über die Schalter in den Einstellungen.
# Regel: nativ aus NixOS; geschlossene Messenger/Apps abgeschottet als Flatpak.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  wenn = bed: liste: lib.optionals bed liste;

  # "kdePackages.kate" → pkgs.kdePackages.kate ; unbekannte Namen → null
  finde = name: lib.attrByPath (lib.splitString "." name) null pkgs;
  alleWeiteren = (e.weitereProgramme or [ ]) ++ (e.geraeteProgramme or [ ]);
  unbekannt = lib.filter (n: finde n == null) alleWeiteren;
  weitere = lib.filter (p: p != null) (map finde alleWeiteren);

  werkzeuge = import ../werkzeuge { inherit pkgs einstellungen; };
in
{
  assertions = [
    {
      assertion = unbekannt == [ ];
      message = "\n❌ Diese Programme gibt es nicht:\n"
        + lib.concatMapStringsSep "\n" (n: "   • \"${n}\"") unbekannt
        + "\n   Den richtigen Namen findest du auf https://search.nixos.org/packages"
        + "\n   Es wurde NICHTS verändert.";
    }
  ];

  # ─── Flatpaks (abgeschottet in einer Sandbox) ───
  services.flatpak.packages =
    # Reihenfolge = Installationsreihenfolge: Passwörter zuerst, dann Messenger
    wenn e.bitwarden [ "com.bitwarden.desktop" ] # Passwörter: abgeschottet in der Sandbox
    ++ wenn e.protonPass [ "me.proton.Pass" ]
    ++ wenn e.whatsapp [ "com.rtosta.zapzap" ]
    ++ wenn e.threema [ "ch.threema.threema-desktop" ]
    ++ wenn e.discord [ "com.discordapp.Discord" ]
    ++ wenn e.spotify [ "com.spotify.Client" ]
    ++ wenn e.appStore [ "com.github.tchx84.Flatseal" ] # Rechte der Flatpaks einstellen
    ++ e.flatpakProgramme;

  programs.firefox = lib.mkIf e.firefox {
    enable = true;
    languagePacks = [ "de" "en-US" ];
  };

  programs.obs-studio = lib.mkIf e.aufnahme {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [ obs-vaapi obs-pipewire-audio-capture obs-vkcapture ];
  };

  # Proton VPN braucht diese Einstellung für den "Kill Switch"
  networking.firewall.checkReversePath = lib.mkIf (e.protonVpn || e.mullvadVpn || e.ivpn) "loose";
  services.mullvad-vpn = lib.mkIf e.mullvadVpn {
    enable = true;
    gui.enable = true; # mit Oberfläche
  };
  services.ivpn.enable = e.ivpn;

  # AppImages direkt per Doppelklick starten
  programs.appimage = lib.mkIf e.appImages {
    enable = true;
    binfmt = true;
  };

  # Distrobox: Container mit Podman (rootless, sicher)
  virtualisation.podman = lib.mkIf e.distrobox {
    enable = true;
    dockerCompat = true;
  };

  environment.systemPackages =
    # Browser
    wenn e.brave [ pkgs.brave ]
    ++ wenn e.mullvadBrowser [ pkgs.mullvad-browser ]
    ++ wenn e.torBrowser [ pkgs.tor-browser ]
    # Passwörter
    ++ wenn e.keepassxc [ pkgs.keepassxc ]
    ++ wenn e.enteAuth [ pkgs.ente-auth ]
    ++ wenn e.nextcloud [ pkgs.nextcloud-client ]
    ++ wenn e.filen [ pkgs.filen-desktop ]
    ++ wenn e.entePhotos [ pkgs.ente-desktop ]
    ++ wenn e.videoschnitt [ pkgs.kdePackages.kdenlive ]
    # Kommunikation
    ++ wenn e.signal [ pkgs.signal-desktop ]
    ++ wenn e.telegram [ pkgs.telegram-desktop ]
    ++ wenn e.matrix ([ pkgs.element-desktop ] ++ lib.optional (e.desktop == "gnome") pkgs.fractal)
    ++ wenn e.bildschirmvideo [ pkgs.kooha ]
    ++ wenn e.vesktop [ pkgs.vesktop ]
    ++ wenn e.thunderbird [ pkgs.thunderbird ]
    ++ wenn e.protonMail [ pkgs.protonmail-desktop ]
    ++ wenn e.protonMailBridge [ pkgs.protonmail-bridge-gui ]
    ++ wenn e.protonVpn [ pkgs.proton-vpn ]
    ++ wenn e.veracrypt [ pkgs.veracrypt ]
    # Arbeit
    ++ wenn e.onlyoffice [ pkgs.onlyoffice-desktopeditors ]
    ++ wenn e.libreoffice [ pkgs.libreoffice-qt pkgs.hunspellDicts.de_DE pkgs.hunspellDicts.en_US ]
    ++ wenn e.obsidian [ pkgs.obsidian ]
    ++ wenn e.cursor [ pkgs.code-cursor ]
    ++ wenn e.vscodium [ pkgs.vscodium ]
    ++ wenn e.vscode [ pkgs.vscode ]
    ++ wenn e.calibre [ pkgs.calibre ]
    # KI
    ++ wenn e.claudeCode [ pkgs.claude-code ]
    ++ wenn e.handy [ pkgs.handy ]
    # Trading
    ++ wenn e.tradingview [ pkgs.tradingview ]
    # Medien
    ++ wenn e.aufnahme [ pkgs.handbrake ]
    ++ wenn e.videoPlayer [ pkgs.vlc ]
    ++ wenn e.freetube [ pkgs.freetube ]
    ++ wenn e.bildbearbeitung (with pkgs; [ gimp krita pinta inkscape darktable rawtherapee scribus ])
    ++ wenn e.elgato (with pkgs; [ v4l-utils guvcview cameractrls ])
    ++ wenn e.ventoy [ (if e.desktop == "kde" then pkgs.ventoy-full-qt else pkgs.ventoy-full-gtk) ]
    ++ wenn e.musik [ pkgs.strawberry ]
    ++ wenn e.aufraeumen [ pkgs.bleachbit pkgs.metadata-cleaner pkgs.mat2 ]
    ++ wenn e.virenscanner [ pkgs.clamtk ]
    ++ wenn e.usbStickWerkzeuge [ pkgs.impression ]
    # Andere Systeme
    ++ wenn e.distrobox [ pkgs.distrobox pkgs.boxbuddy ]
    ++ wenn e.appImages [ pkgs.gearlever ]
    ++ wenn e.localsend [ pkgs.localsend ]
    ++ wenn e.syncthing [ pkgs.syncthingtray ]
    ++ wenn e.torrent [ pkgs.qbittorrent ]
    ++ wenn e.backup [ pkgs.vorta ]
    ++ wenn e.bildschirmfoto [ pkgs.flameshot ]
    # Immer dabei: Taskmanager wie unter Windows
    ++ [ pkgs.mission-center ]
    ++ weitere;

  # Syncthing läuft im Hintergrund für deinen Benutzer (Symbol in der Taskleiste)
  services.syncthing = lib.mkIf e.syncthing {
    enable = true;
    user = e.benutzername;
    dataDir = "/home/${e.benutzername}";
    openDefaultPorts = true;
  };

  # Stream Deck mit StreamController (inkl. USB-Freigabe)
  programs.streamcontroller.enable = e.elgato;

  # Ventoy ausdrücklich erlauben (siehe Hinweis in einstellungen.nix)
  nixpkgs.config.allowInsecurePredicate = lib.mkIf e.ventoy (p: lib.hasPrefix "ventoy" (lib.getName p));

  # LocalSend braucht offene Ports im Heimnetz
  networking.firewall.allowedTCPPorts = lib.mkIf e.localsend [ 53317 ];
  networking.firewall.allowedUDPPorts = lib.mkIf e.localsend [ 53317 ];
}
