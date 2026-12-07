# ──────────────────────────────────────────────────────────────────────
# Grundausstattung, die immer dabei ist: PDF, Bilder, Archive, Festplatten,
# Codecs, Dateisysteme, Videoplayer mpv, Virenscanner, Schnappschüsse.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ config, pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  # Liegt /home auf btrfs? (wird bei der Installation festgelegt)
  hatBtrfsHome = (config.fileSystems."/home".fsType or config.fileSystems."/".fsType or "") == "btrfs";

  # mpv-Einstellungen von Tsubajashi (github.com/Tsubajashi/mpv-settings),
  # fest auf eine geprüfte Version gepinnt.
  tsubajashi = pkgs.fetchFromGitHub {
    owner = "Tsubajashi";
    repo = "mpv-settings";
    rev = "9752fd9b0c11ece9a149aef24d2a1a7185629c31";
    hash = "sha256-q0wfCXHNqoZ7ZjbAVYcv1aquxBoOK9LV4it52+K/1P8=";
  };
  mpvKonfig = pkgs.runCommand "mpv-konfig" { } ''
    mkdir -p $out
    cp -r ${tsubajashi}/{scripts,script-opts,shaders,fonts,input.conf} $out/
    chmod -R u+w $out
    # Mac-spezifisches Skript entfernen
    rm -f $out/scripts/Mac_Integration.lua "$out/scripts/ quality-menu.lua"
    install -m644 ${tsubajashi}/mpv_linux.conf $out/mpv.conf
    cat >> $out/mpv.conf <<'ENDE'

    # ── Anpassungen für dich ──
    alang=de,ger,deu,en,eng,jpn,jp   # Tonspur: zuerst Deutsch, dann Englisch
    slang=de,ger,deu,en,eng          # Untertitel: zuerst Deutsch, dann Englisch
    screenshot-directory=~~desktop/
    ENDE
  '';
  mpvSchriften = pkgs.runCommand "mpv-schriften" { } ''
    mkdir -p $out/share/fonts/truetype
    cp ${tsubajashi}/fonts/*.ttf $out/share/fonts/truetype/
  '';
in
{
  environment.systemPackages =
    (with pkgs; [
      # Archive (zip, 7z, rar, tar)
      p7zip _7zz (lib.lowPrio rar) unrar unzip zip # rar bringt auch ein unrar mit: das eigene unrar gewinnt
      # Festplatten & USB-Sticks
      gnome-disk-utility gparted exfatprogs (lib.lowPrio ntfs3g) dosfstools # ntfsprogs-plus (für "ntfs") gewinnt bei mkntfs usw.
      # Codecs für alle Video-/Audioformate
      ffmpeg-full
    ])
    ++ (if kde then with pkgs.kdePackages; [ okular gwenview ark partitionmanager spectacle ]
        else with pkgs; [ papers loupe file-roller gnome-calculator ])
    ++ lib.optionals e.mpvPlayer [ pkgs.mpv ]
    # (Timeshift absichtlich nicht: passt nicht zu NixOS. Zurück geht mit system-rollback,
    #  Dateien mit den btrfs-Schnappschüssen im btrfs-assistant.)
    ++ lib.optionals (e.snapshots && hatBtrfsHome) [ pkgs.btrfs-assistant ];

  # Alle Multimedia-Codecs auch für GNOME/KDE-Programme (GStreamer)
  environment.sessionVariables.GST_PLUGIN_SYSTEM_PATH_1_0 = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (with pkgs.gst_all_1; [
    gst-plugins-base gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav
  ]);

  boot.supportedFilesystems = [ "exfat" "btrfs" ];

  # mpv: Tsubajashi-Einstellungen systemweit
  environment.etc."mpv" = lib.mkIf e.mpvPlayer { source = mpvKonfig; };
  fonts.packages = lib.optionals e.mpvPlayer [ mpvSchriften pkgs.inter pkgs.open-sans ];

  # Virenscanner: Signaturen werden automatisch aktualisiert
  services.clamav.updater.enable = e.virenscanner;

  # Schnappschüsse von /home (stündlich, alte werden automatisch gelöscht)
  services.snapper.configs.home = lib.mkIf (e.snapshots && hatBtrfsHome) {
    SUBVOLUME = "/home";
    ALLOW_USERS = [ e.benutzername ];
    TIMELINE_CREATE = true;
    TIMELINE_CLEANUP = true;
    TIMELINE_LIMIT_HOURLY = 12;
    TIMELINE_LIMIT_DAILY = 7;
    TIMELINE_LIMIT_WEEKLY = 4;
    TIMELINE_LIMIT_MONTHLY = 3;
  };
}
