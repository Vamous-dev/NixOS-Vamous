# ──────────────────────────────────────────────────────────────────────
# Dein eigener Rettungs-Stick (NixOS live, GNOME), gebaut mit:  rettungsstick-bauen
#  • Deutsche Tastatur und Sprache von Anfang an
#  • Firefox öffnet deine Rettungs-Anleitung auf GitHub
#  • Befehl / Symbol "Passwort retten": Festplatte öffnen, Passwort neu setzen
# HIER MUSST DU NICHTS ÄNDERN. Adresse: githubSeite in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, modulesPath, einstellungen, ... }:
let
  seite = einstellungen.githubSeite or "";
  anleitung = if seite != "" then "${seite}/blob/main/RETTUNG.md" else "https://nixos.org";
  retten = pkgs.writeShellApplication {
    name = "passwort-retten";
    runtimeInputs = with pkgs; [ coreutils util-linux cryptsetup gawk gnugrep gnused findutils nix nixos-install-tools ];
    text = builtins.readFile ./passwort-retten.sh;
  };
  symbol = pkgs.makeDesktopItem {
    name = "passwort-retten";
    desktopName = "Passwort retten";
    comment = "Festplatte öffnen und Passwort neu setzen";
    exec = "kgx -- ${retten}/bin/passwort-retten";
    icon = "dialog-password";
    categories = [ "System" ];
  };
in
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-graphical-gnome.nix" ];

  image.baseName = lib.mkForce "NixOS-Rettung";
  isoImage.volumeID = "NIXOS_RETTUNG";

  # Deutsch und deutsche Tastatur, auch im Terminal und bei der Festplatten-Abfrage
  i18n.defaultLocale = "de_DE.UTF-8";
  time.timeZone = einstellungen.zeitzone or "Europe/Berlin";
  console.keyMap = "de-latin1-nodeadkeys";
  services.xserver.xkb.layout = "de";
  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/input-sources".sources = [ (lib.gvariant.mkTuple [ "xkb" "de" ]) ];
    }
  ];

  # Dock: Firefox, Passwort retten, Terminal, Dateien
  services.desktopManager.gnome.favoriteAppsOverride = lib.mkForce ''
    [org.gnome.shell]
    favorite-apps=[ 'firefox.desktop', 'passwort-retten.desktop', 'org.gnome.Console.desktop', 'org.gnome.Nautilus.desktop' ]
  '';

  # Firefox startet mit deiner Rettungs-Anleitung, Lesezeichen sind schon da
  programs.firefox = {
    enable = true;
    policies = {
      Homepage = { URL = anleitung; StartPage = "homepage"; };
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";
      DontCheckDefaultBrowser = true;
      DisplayBookmarksToolbar = "always";
      ManagedBookmarks = [
        { toplevel_name = "Rettung"; }
        { name = "RETTUNG.md (Anleitung)"; url = anleitung; }
      ] ++ lib.optional (seite != "") { name = "Meine Konfiguration"; url = seite; }
      ++ [ { name = "Claude"; url = "https://claude.ai"; } ];
    };
  };

  environment.systemPackages = [ retten symbol ];
  environment.interactiveShellInit = ''
    echo -e "\n  Passwort vergessen oder abgelehnt?  Tippe:  \033[1mpasswort-retten\033[0m\n"
  '';
}
