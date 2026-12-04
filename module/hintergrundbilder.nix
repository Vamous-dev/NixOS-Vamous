# ──────────────────────────────────────────────────────────────────────
# Hintergrundbilder: große Sammlung ohne Namen/Logos anderer Distributionen.
# Quellen & Lizenzen: anleitung/10-hintergrundbilder.md
# Auswählen: Rechtsklick auf den Desktop → "Hintergrund" / "Hintergrund ändern".
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: hintergrundbilder
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  liste = import ./hintergrundbilder-liste.nix;

  sammlung = pkgs.runCommand "hintergrundbilder-sammlung" { nativeBuildInputs = [ pkgs.libjxl ]; } ''
    ziel=$out/share/backgrounds/sammlung
    mkdir -p $ziel $out/share/wallpapers $out/share/gnome-background-properties
    ${lib.concatMapStrings (b:
      let
        datei = pkgs.fetchurl { inherit (b) url hash; };
        endung = lib.last (lib.splitString "." b.url);
      in
      if endung == "jxl" then ''
        djxl ${datei} $ziel/${b.name}.png --quiet
      '' else ''
        cp ${datei} $ziel/${b.name}.${endung}
      ''
    ) liste}
    xml=$out/share/gnome-background-properties/sammlung.xml
    echo '<?xml version="1.0"?><!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd"><wallpapers>' > $xml
    for f in $ziel/*; do
      ln -s $f $out/share/wallpapers/
      n=$(basename "''${f%.*}")
      echo "<wallpaper deleted=\"false\"><name>$n</name><filename>$f</filename><options>zoom</options></wallpaper>" >> $xml
    done
    echo '</wallpapers>' >> $xml

    # GNOME-Diashow: alle Bilder nacheinander
    show=$out/share/backgrounds/sammlung-diashow.xml
    echo '<background>' > $show
    for f in $ziel/*; do
      echo "<static><duration>${toString (lib.max 60 (e.hintergrundDiashowMinuten * 60))}.0</duration><file>$f</file></static>" >> $show
    done
    echo '</background>' >> $show
  '';
  gnomeDiashow = e.desktop == "gnome" && e.hintergrundDiashowMinuten > 0;

  # KDE-Bilder ohne die, die du nicht willst (Fotos, dunkle/triste Bilder).
  # Wieder haben? Namen aus dieser Liste löschen.
  kdeAussortiert = [
    "ColorfulCups" "FlyingKonqui" "FallenLeaf" "Grey" "ColdRipple" "DarkestHour"
    "Path" "EveningGlow" "OneStandsOut" "Mountain" "BytheWater"
  ];
  kdeBilder = pkgs.kdePackages.plasma-workspace-wallpapers.overrideAttrs (alt: {
    postInstall = (alt.postInstall or "") + lib.concatMapStrings (n: ''
      rm -rf "$out/share/wallpapers/${n}"
    '') kdeAussortiert;
  });

  # KDE: Plasma gibt jedem Bildschirm ein eigenes Bild. Dieses Skript setzt
  # immer DASSELBE Bild auf alle Bildschirme (plasma-apply-wallpaperimage
  # gilt für alle) und wechselt es alle hintergrundDiashowMinuten Minuten.
  kdeGleich = pkgs.writeShellApplication {
    name = "hintergrund-wechseln";
    runtimeInputs = with pkgs; [ coreutils findutils kdePackages.plasma-workspace ];
    text = ''
      ordner="${sammlung}/share/backgrounds/sammlung"
      bild="$(find "$ordner" -maxdepth 1 -type f | shuf -n 1)"
      plasma-apply-wallpaperimage "$bild" >/dev/null
    '';
  };
  kde = e.desktop == "kde";
in
lib.mkIf e.hintergrundbilder {
  systemd.user.services.hintergrund-wechseln = lib.mkIf kde {
    description = "Gleiches Hintergrundbild auf allen Bildschirmen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15"; # warten, bis Plasma da ist
      ExecStart = "${kdeGleich}/bin/hintergrund-wechseln";
    };
  };
  systemd.user.timers.hintergrund-wechseln = lib.mkIf (kde && e.hintergrundDiashowMinuten > 0) {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnUnitActiveSec = "${toString e.hintergrundDiashowMinuten}min";
      OnStartupSec = "${toString e.hintergrundDiashowMinuten}min";
    };
  };

  environment.systemPackages = [ sammlung ] ++ lib.optional kde kdeGleich
    ++ lib.optionals (e.desktop == "kde") [ kdeBilder ];
  # Das Original-Paket von KDE nicht zusätzlich installieren (sonst wären die Bilder doch da)
  environment.plasma6.excludePackages = lib.mkIf kde [ pkgs.kdePackages.plasma-workspace-wallpapers ];
  environment.pathsToLink = [ "/share/backgrounds" "/share/wallpapers" "/share/gnome-background-properties" ];

  # GNOME: ein schönes Bild als Start-Hintergrund (Tag/Nacht passend zum Design)
  programs.dconf.profiles.user.databases = lib.mkIf (e.desktop == "gnome") [
    {
      settings."org/gnome/desktop/background" = {
        picture-uri = if gnomeDiashow then "file://${sammlung}/share/backgrounds/sammlung-diashow.xml"
          else "file://${sammlung}/share/backgrounds/sammlung/Illustration-40-Tag.png";
        picture-uri-dark = if gnomeDiashow then "file://${sammlung}/share/backgrounds/sammlung-diashow.xml"
          else "file://${sammlung}/share/backgrounds/sammlung/Illustration-40-Nacht.png";
        picture-options = "zoom";
      };
    }
  ];
}
