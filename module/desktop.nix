# ──────────────────────────────────────────────────────────────────────
# Desktop: KDE Plasma (wie Windows), GNOME (aufgeräumt, gut für Laptops)
# oder COSMIC (neu von System76, Kacheln eingebaut, zum Ausprobieren).
# HIER MUSST DU NICHTS ÄNDERN. Auswahl: desktop = "kde" / "gnome" / "cosmic"
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";
  cosmic = e.desktop == "cosmic";

  # Befehl desktop-switch: Oberfläche dieses Geräts wechseln (ändert geraete/<gerät>.nix)
  wechseln = pkgs.writeShellApplication {
    name = "desktop-switch";
    runtimeInputs = with pkgs; [ gnused gnugrep coreutils ];
    text = ''
      geraet="$(cat /etc/nixos-geraet 2>/dev/null || echo unknown)"
      datei="''${NIXOS_KONFIG:-$HOME/nixos-config}/geraete/$geraet.nix"
      jetzt="$(sed -nE 's/^\s*desktop = "([a-z]+)".*/\1/p' "$datei" 2>/dev/null | head -n 1)"
      wahl="''${1:-}"
      [ "$wahl" = "plasma" ] && wahl="kde"
      case "$wahl" in
        kde|gnome|cosmic) ;;
        *)
          echo "Oberfläche auf diesem Gerät ($geraet): ''${jetzt:-?}"
          echo
          echo "Wechseln mit:"
          echo "  desktop-switch plasma   KDE Plasma: wie Windows, Leiste unten, viele Widgets"
          echo "  desktop-switch gnome    GNOME: aufgeräumt, gut für Laptop/Touch"
          echo "  desktop-switch cosmic   COSMIC: neu, Kacheln eingebaut (zum Ausprobieren)"
          echo
          echo "Deine Programme, Dateien und Einstellungen bleiben. Danach einmal ab- und anmelden."
          exit 0 ;;
      esac
      if [ "$wahl" = "$jetzt" ]; then echo "Ist schon $wahl."; exit 0; fi
      if ! grep -qE '^\s*desktop = "' "$datei"; then
        echo "In $datei fehlt die Zeile desktop = \"...\". Bitte Claude Bescheid geben."
        exit 1
      fi
      sed -i -E "s/^(\s*desktop = )\"[a-z]+\"/\1\"$wahl\"/" "$datei"
      if system-apply "Switch desktop to $wahl"; then
        echo
        echo "Fertig. Jetzt einmal abmelden und wieder anmelden, dann ist $wahl da."
      else
        sed -i -E "s/^(\s*desktop = )\"[a-z]+\"/\1\"$jetzt\"/" "$datei"
        echo
        echo "Hat nicht geklappt, ich habe wieder $jetzt eingestellt. Dein System ist unverändert."
        exit 1
      fi
    '';
  };
in
{
  services.xserver.enable = true; # für ältere Programme und Wine

  # ─── KDE Plasma ───
  services.displayManager.sddm = lib.mkIf kde {
    enable = true;
    wayland.enable = true;
    autoNumlock = true; # Ziffernblock beim Anmelden immer an
  };
  # Anmeldebildschirm: fest deutsche Tastatur (sonst kann y/z oder ein Sonderzeichen
  # im Passwort anders ankommen und das Passwort wird abgelehnt).
  systemd.tmpfiles.rules = lib.mkIf kde [
    "d /var/lib/sddm/.config 0755 sddm sddm -"
    "L+ /var/lib/sddm/.config/kxkbrc - - - - ${pkgs.writeText "sddm-kxkbrc" ''
      [Layout]
      LayoutList=${e.tastatur}
      Use=true
    ''}"
  ];
  services.desktopManager.plasma6.enable = kde;
  # Merkuro (KDE-Kalender/Kontakte) wird nicht genutzt (Mail: Thunderbird, Kalender:
  # eigenes Widget). Sein „Contacts“-Miniprogramm saß sonst neben der Uhr.
  programs.kde-pim.merkuro = lib.mkIf kde false;
  # Beim Anmelden NICHT alle Programme der letzten Sitzung wieder öffnen.
  # (Sonst gehen nach jedem Neustart Thunderbird, Messenger usw. von selbst auf.)
  # Was beim Start aufgehen soll, steht in "autostart" in einstellungen.nix.
  environment.etc."xdg/ksmserverrc" = lib.mkIf kde {
    text = ''
      [General]
      loginMode=emptySession
    '';
  };

  # ─── COSMIC ───
  services.displayManager.cosmic-greeter.enable = cosmic;
  services.desktopManager.cosmic.enable = cosmic;

  # ─── GNOME ───
  services.displayManager.gdm.enable = gnome;
  services.desktopManager.gnome.enable = gnome;
  services.gnome.gnome-keyring.enable = gnome;

  environment.systemPackages =
    [ wechseln ]
    ++ lib.optionals kde (with pkgs.kdePackages; [
      kate kcalc filelight sddm-kcm kio-extras
    ])
    ++ lib.optionals gnome (with pkgs; [
      gnome-tweaks
      gnome-extension-manager
      gnomeExtensions.appindicator # Symbole von Programmen oben rechts
      gnomeExtensions.dash-to-dock # Dock wie bei macOS
      gnomeExtensions.caffeine # Bildschirm wach halten (Trading!)
    ])
    ++ lib.optionals (e.appStore && kde) [ pkgs.kdePackages.discover ];

  # GNOME: Erweiterungen direkt einschalten
  programs.dconf.profiles.user.databases = lib.mkIf gnome [
    {
      settings = {
        "org/gnome/shell".enabled-extensions = [
          "appindicatorsupport@rgcjonas.gmail.com"
          "dash-to-dock@micxgx.gmail.com"
          "caffeine@patapon.info"
          "Vitals@CoreCoding.com" # Temperatur/CPU oben in der Leiste
          "clipboard-indicator@tudmotu.com" # Zwischenablage-Verlauf
        ] ++ lib.optionals e.fensterKacheln [ "pop-shell@system76.com" ] ++ lib.optionals e.headset [ "HeadsetControl@lauinger-clan.de" ]
          ++ lib.optionals e.hellDunkelAutomatisch [ "nightthemeswitcher@romainvigier.fr" ]
          ++ lib.optionals (e.protonMenue or true) [ "proton-menue@nixos-vamous" ] # eigenes Proton-Menü (module/schreibtisch-widgets.nix)
          ++ lib.optionals (e.wetterWidget or true) [ "wetter@nixos-vamous" ] # Wetter ohne Ort (module/schreibtisch-widgets.nix)
          ++ lib.optionals ((e.temperaturWidget or true) || (e.leistungWidget or true)) [ "temperatur@nixos-vamous" ] # CPU-Temperatur mit Kurve (module/schreibtisch-widgets.nix)
          ++ lib.optionals (e.aufnahmeMenue or true) [ "aufnahme@nixos-vamous" ] # Aufnahme-Menü (module/aufnahme-menue.nix)
          ++ [ "befehle@nixos-vamous" ] # Befehls-Notiz (module/befehls-notiz.nix)
          ++ lib.optionals (e.spotifyMenue or true) [ "spotify-menue@nixos-vamous" ] # eigenes Spotify-Menü
          ++ lib.optionals (e.cmeLiquiditaet or true) [ "cme-liquiditaet@nixos-vamous" ] # CME Liquidity Tool (module/cme-liquiditaet.nix)
          ++ lib.optionals ((e.androidMenue or true) && (e.kindleApp or false)) [ "android-menue@nixos-vamous" ] # Android-Apps-Menü
          ++ lib.optionals (e.kiMenue or true) [ "ki-menue@nixos-vamous" ] # KI-Menü (module/ki-menue.nix)
          ++ lib.optionals e.effekte (map (x: x.extensionUuid) (with pkgs.gnomeExtensions; [
            blur-my-shell rounded-window-corners-reborn burn-my-windows just-perfection space-bar user-themes
          ]));
        "org/gnome/desktop/wm/preferences".button-layout = "appmenu:minimize,maximize,close";
        # Mauszeiger finden: Strg drücken → Kreis um den Zeiger
        "org/gnome/desktop/interface".locate-pointer = true;
      };
    }
  ];
  services.gnome.gnome-software.enable = lib.mkIf gnome e.appStore;

  # Handy verbinden (Dateien, Benachrichtigungen): KDE Connect / GSConnect
  programs.kdeconnect = {
    enable = true;
    package = lib.mkIf gnome pkgs.gnomeExtensions.gsconnect;
  };

  # Schriftarten, damit Webseiten und Office-Dokumente wie unter Windows aussehen.
  fonts.packages = with pkgs; [
    corefonts vista-fonts noto-fonts noto-fonts-cjk-sans noto-fonts-color-emoji
    liberation_ttf jetbrains-mono inter
  ];

  # Flatpak (App-Store) – die Apps selbst stehen in programme.nix
  services.flatpak.enable = true;
  services.flatpak.update.auto = {
    enable = true;
    onCalendar = "daily"; # täglich, damit z. B. FreeTube immer zu YouTube passt
  };
  xdg.portal.enable = true;
}
