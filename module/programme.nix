# ──────────────────────────────────────────────────────────────────────
# Programme – gesteuert über die Schalter in den Einstellungen.
# Regel: nativ aus NixOS. Flatpak nur, wo es keine NixOS-Version gibt.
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

  # Notfall, wenn FreeTube nichts mehr abspielt: neueste Version holen, Zwischenspeicher
  # leeren (Abos, Verlauf und Einstellungen bleiben!) und neu starten
  freetubeReparieren = pkgs.writeShellApplication {
    name = "freetube-repair";
    runtimeInputs = with pkgs; [ flatpak procps libnotify coreutils ];
    text = ''
      echo "1/3 Hole die neueste FreeTube-Version ..."
      pkill -f io.freetubeapp.FreeTube || true
      sleep 1
      flatpak update -y --noninteractive io.freetubeapp.FreeTube || flatpak update --user -y --noninteractive io.freetubeapp.FreeTube || true
      echo "2/3 Leere den Zwischenspeicher (Abos, Verlauf und Einstellungen bleiben) ..."
      ft="$HOME/.var/app/io.freetubeapp.FreeTube/config/FreeTube"
      for d in Cache "Code Cache" GPUCache DawnGraphiteCache DawnWebGPUCache "Shared Dictionary"; do
        rm -rf "''${ft:?}/$d"
      done
      echo "3/3 Starte FreeTube neu."
      notify-send -i io.freetubeapp.FreeTube "FreeTube" "Ist jetzt aktuell und startet neu." || true
      setsid -f flatpak run io.freetubeapp.FreeTube >/dev/null 2>&1 </dev/null
      echo
      echo "Kommt weiter \"403\"? Dann blockt YouTube gerade FreeTube (bekanntes Problem, Fix folgt"
      echo "mit einer neuen FreeTube-Version, die holt sich FreeTube alle 3 Stunden). Bis dahin:"
      echo "  • YouTube im Dock öffnen (eigenes Fenster, ohne Werbung):   youtube-fenster"
      echo "  • VPN aus oder anderen Server wählen (YouTube sperrt VPN-Adressen oft)"
      echo "  • Video im Player abspielen:   video <YouTube-Link>"
      echo "    (Link in FreeTube per Rechtsklick → YouTube-Link kopieren)"
    '';
  };

  # video <Link>: spielt ein YouTube-Video direkt in mpv ab. Nutzt yt-dlp in der neuesten
  # Version (einmal am Tag aktualisiert), das ist bei YouTube-Änderungen meist am schnellsten.
  video = pkgs.writeShellApplication {
    name = "video";
    runtimeInputs = with pkgs; [ mpv python3 curl coreutils findutils ];
    text = ''
      if [ $# -lt 1 ]; then
        echo "So geht's:  video <YouTube-Link>"
        exit 1
      fi
      ordner="$HOME/.local/share/nixos-config"
      ytdlp="$ordner/yt-dlp"
      mkdir -p "$ordner"
      if [ ! -s "$ytdlp" ]; then
        echo "Lade yt-dlp (einmalig) ..."
        curl -fsSL -o "$ytdlp.neu" https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp
        mv "$ytdlp.neu" "$ytdlp"
        chmod +x "$ytdlp"
      elif [ -n "$(find "$ytdlp" -mmin +1440)" ]; then
        python3 "$ytdlp" -U >/dev/null 2>&1 || true
        touch "$ytdlp"
      fi
      helfer="$ordner/yt-dlp-start"
      printf '#!/bin/sh\nexec %s %s "$@"\n' "$(command -v python3)" "$ytdlp" > "$helfer"
      chmod +x "$helfer"
      exec mpv --script-opts=ytdl_hook-ytdl_path="$helfer" "$@"
    '';
  };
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
    # Alle festen Programme sind NATIV (siehe unten). Flatpak nur noch für
    # Apps, die du selbst im App-Store oder in "flatpakProgramme" wählst.
    # Ausnahme FreeTube: YouTube ändert oft etwas, dann braucht FreeTube sofort ein Update.
    # Flathub hat neue Versionen am selben Tag, Flatpaks werden täglich aktualisiert.
    wenn e.freetube [ "io.freetubeapp.FreeTube" ]
    ++ wenn e.appStore [ "com.github.tchx84.Flatseal" ] # Rechte der Flatpaks einstellen
    ++ e.flatpakProgramme;

  # FreeTube aktuell halten: 2 Minuten nach dem Start und danach alle 3 Stunden
  # nach einer neuen Version schauen (YouTube ändert oft etwas, FreeTube zieht schnell nach).
  # Die neue Version gilt beim nächsten Öffnen von FreeTube. Sofort: freetube-repair
  systemd.services.freetube-aktualisieren = lib.mkIf e.freetube {
    description = "FreeTube auf die neueste Version bringen";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.flatpak}/bin/flatpak update -y --noninteractive io.freetubeapp.FreeTube";
    };
  };
  systemd.timers.freetube-aktualisieren = lib.mkIf e.freetube {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "3h";
      Persistent = true;
    };
  };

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

  # Videos öffnen mit Haruna (Doppelklick in Dolphin, Aufnahmen von Spectacle/Kooha)
  xdg.mime.defaultApplications = lib.mkIf e.videoPlayer (lib.genAttrs [
    "video/mp4" "video/x-matroska" "video/webm" "video/quicktime" "video/x-msvideo"
    "video/mpeg" "video/ogg" "video/x-flv" "video/3gpp" "video/x-ms-wmv" "video/mp2t"
    "audio/mpeg" "audio/flac" "audio/ogg" "audio/x-wav" "audio/mp4"
  ] (_: "org.kde.haruna.desktop"));

  environment.systemPackages =
    # Browser
    wenn e.brave [ pkgs.brave ]
    ++ wenn e.mullvadBrowser [ pkgs.mullvad-browser ]
    ++ wenn e.torBrowser [ pkgs.tor-browser ]
    # Passwörter (nativ, damit Browser-Verknüpfung und Anmeldung sicher klappen)
    ++ wenn e.bitwarden [ pkgs.bitwarden-desktop ]
    ++ wenn e.protonPass [ pkgs.proton-pass ]
    ++ wenn e.nextcloud [ pkgs.nextcloud-client ]
    ++ wenn e.videoschnitt [ pkgs.kdePackages.kdenlive ]
    # Kommunikation
    ++ wenn e.signal [ pkgs.signal-desktop ]
    ++ wenn e.threema [ pkgs.threema-desktop ]
    ++ wenn e.discord [ pkgs.discord ]
    ++ wenn e.matrix ([ pkgs.element-desktop ] ++ lib.optional (e.desktop == "gnome") pkgs.fractal)
    ++ wenn e.vesktop [ pkgs.vesktop ]
    ++ wenn e.thunderbird [ pkgs.thunderbird ]
    ++ wenn e.protonMailBridge [ pkgs.protonmail-bridge-gui ]
    ++ wenn e.protonVpn [ pkgs.proton-vpn ]
    ++ wenn e.veracrypt [ pkgs.veracrypt ]
    # Arbeit
    ++ wenn e.onlyoffice [ pkgs.onlyoffice-desktopeditors ]
    ++ wenn e.libreoffice [ pkgs.libreoffice-qt pkgs.hunspellDicts.de_DE pkgs.hunspellDicts.en_US ]
    ++ wenn e.obsidian [ pkgs.obsidian ]
    ++ wenn (e.standardNotes or true) [ pkgs.standardnotes ]
    ++ wenn e.cursor [ pkgs.code-cursor ]
    ++ wenn e.vscodium [ pkgs.vscodium ]
    ++ wenn e.vscode [ pkgs.vscode ]
    ++ wenn e.calibre [ pkgs.calibre ]
    ++ wenn e.spotify [ pkgs.spotify ]
    # KI
    ++ wenn e.claudeCode [ pkgs.claude-code ]
    ++ wenn e.handy [ pkgs.handy ]
    # Trading
    ++ wenn e.tradingview [ pkgs.tradingview ]
    # Medien
    ++ wenn e.aufnahme [ pkgs.handbrake ]
    ++ wenn e.videoPlayer [ pkgs.haruna ] # KDE-Videoplayer (mpv-Technik), ersetzt VLC
    ++ wenn e.freetube [ freetubeReparieren ]
    ++ wenn e.mpvPlayer [ video ]
    ++ wenn e.bildbearbeitung (with pkgs; [ gimp krita pinta inkscape darktable rawtherapee scribus ])
    ++ wenn e.elgato (with pkgs; [ v4l-utils guvcview cameractrls ])
    ++ wenn e.ventoy [ (if e.desktop == "kde" then pkgs.ventoy-full-qt else pkgs.ventoy-full-gtk) ]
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
