# ──────────────────────────────────────────────────────────────────────
# Hintergrundbilder: große Sammlung ohne Namen/Logos anderer Distributionen.
# Quellen & Lizenzen: anleitung/10-hintergrundbilder.md
# Auswählen: Rechtsklick auf den Desktop → "Hintergrund" / "Hintergrund ändern".
# Dynamisch (folgt der Sonne, nur KDE): dynamischerHintergrund, Befehl wallpaper-dynamic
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

  # Hintergrund auf einem Bildschirm geändert → gilt sofort für ALLE Bildschirme.
  # Lauscht auf Änderungen der Plasma-Einstellungen und gleicht den Hintergrund an
  # (Art + Bild + alle Einstellungen, auch beim dynamischen Hintergrund).
  angleichen = pkgs.writeShellApplication {
    name = "wallpaper-sync";
    runtimeInputs = with pkgs; [ coreutils inotify-tools kdePackages.qttools ];
    text = ''
      datei="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
      stand="$HOME/.local/state/nixos-config/hintergrund-stand"
      mkdir -p "$(dirname "$stand")"
      js() { qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" 2>/dev/null || true; }
      # je Bildschirm eine Zeile: id|plugin|Bild
      lesen() {
        js 'desktops().forEach(function (d) {
          d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"];
          print(d.id + "|" + d.wallpaperPlugin + "|" + d.readConfig("Image", "") + "\n");
        });' | grep '|' | sort
      }
      abgleich() {
        local jetzt alt quelle
        jetzt="$(lesen)"
        [ -n "$jetzt" ] || return 0
        alt="$(cat "$stand" 2>/dev/null || true)"
        if [ -z "$alt" ]; then printf '%s\n' "$jetzt" > "$stand"; return 0; fi
        [ "$jetzt" = "$alt" ] && return 0
        # Der Bildschirm, dessen Hintergrund sich geändert hat, ist die Vorlage
        quelle="$(comm -23 <(printf '%s\n' "$jetzt") <(printf '%s\n' "$alt") | head -n 1 | cut -d'|' -f1)"
        if [ -n "$quelle" ] && [ "$(printf '%s\n' "$jetzt" | cut -d'|' -f2- | sort -u | wc -l)" -gt 1 ]; then
          js "var q = desktopById($quelle); if (q) {
            var plugin = q.wallpaperPlugin;
            q.currentConfigGroup = ['Wallpaper', plugin, 'General'];
            var keys = q.configKeys, werte = {};
            for (var i = 0; i < keys.length; i++) { werte[keys[i]] = q.readConfig(keys[i]); }
            desktops().forEach(function (d) {
              if (d.id == q.id) { return; }
              d.wallpaperPlugin = plugin;
              d.currentConfigGroup = ['Wallpaper', plugin, 'General'];
              for (var k in werte) { d.writeConfig(k, werte[k]); }
              d.reloadConfig();
            });
          }" >/dev/null
          sleep 1
          jetzt="$(lesen)"
        fi
        printf '%s\n' "$jetzt" > "$stand"
      }
      sleep 5
      abgleich
      while true; do
        inotifywait -qq -e close_write,moved_to "$(dirname "$datei")" --include 'plasma-org\.kde\.plasma\.desktop-appletsrc' || sleep 5
        sleep 2
        abgleich
      done
    '';
  };

  # ── Dynamischer Hintergrund (folgt der Sonne), Schalter: dynamischerHintergrund ──
  dyn = import ../pakete/dynamische-hintergruende { inherit pkgs; };
  dynAn = kde && e.dynamischerHintergrund != "";
  # Ort für den Sonnenstand (Grad). Unbekannte Zeitzone → KDE ermittelt den Ort selbst.
  orte = {
    "Europe/Berlin" = { lat = 52.52; lon = 13.40; };
    "Europe/Vienna" = { lat = 48.21; lon = 16.37; };
    "Europe/Zurich" = { lat = 47.37; lon = 8.54; };
    "Europe/London" = { lat = 51.51; lon = -0.13; };
    "America/New_York" = { lat = 40.71; lon = -74.01; };
    "America/Chicago" = { lat = 41.88; lon = -87.63; };
    "America/Panama" = { lat = 8.98; lon = -79.52; };
    "Asia/Tokyo" = { lat = 35.68; lon = 139.69; };
  };
  ort = orte.${e.zeitzone} or null;
  ortSkript = if ort == null then ''d.writeConfig("AutoDetectLocation", true);''
    else ''d.writeConfig("AutoDetectLocation", false); d.writeConfig("ManualLaptop 2", ${toString ort.lat}); d.writeConfig("ManualLongitude", ${toString ort.lon});'';

  # Befehl: wallpaper-dynamic [Name|list]. Setzt das Bild auf ALLEN Bildschirmen gleich.
  dynBefehl = pkgs.writeShellApplication {
    name = "wallpaper-dynamic";
    runtimeInputs = [ pkgs.coreutils pkgs.gnugrep pkgs.kdePackages.qttools ];
    text = ''
      namen=(${lib.escapeShellArgs dyn.namen})
      name="''${1:-${e.dynamischerHintergrund}}"
      if [ "$name" = "list" ] || [ "$name" = "--help" ] || [ -z "$name" ]; then
        echo "Dynamische Hintergründe (folgen der Sonne):"
        printf '  %s\n' "''${namen[@]}"
        echo "Beispiel: wallpaper-dynamic Fuji    Zufällig: wallpaper-dynamic Zufall"
        echo "Dauerhaft: dynamischerHintergrund in einstellungen.nix, dann system-apply."
        exit 0
      fi
      if [ "$name" = "Zufall" ] || [ "$name" = "random" ]; then
        # Mojave nicht im Zufall (gefiel dir nicht); per Name geht es weiter
        name="$(printf '%s\n' "''${namen[@]}" | grep -vx Mojave | shuf -n 1)"
      fi
      ok=0; for n in "''${namen[@]}"; do [ "$n" = "$name" ] && ok=1; done
      if [ "$ok" = 0 ]; then
        echo "❌ \"$name\" gibt es nicht. Liste: wallpaper-dynamic list" >&2; exit 1
      fi
      bild="file:///run/current-system/sw/share/wallpapers/$name/contents/images/dynamic.avif"
      qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
        desktops().forEach(function (d) {
          d.wallpaperPlugin = 'com.github.zzag.dynamic';
          d.currentConfigGroup = ['Wallpaper', 'com.github.zzag.dynamic', 'General'];
          d.writeConfig('Image', '$bild');
          d.writeConfig('FillMode', 2);
          ${lib.replaceStrings [ "\"" ] [ "'" ] ortSkript}
        });" >/dev/null
      echo "✅ Dynamischer Hintergrund: $name (alle Bildschirme)"
    '';
  };
in
lib.mkIf e.hintergrundbilder {
  # Dynamisch: nach dem Anmelden setzen, aber nur, wenn sich die Einstellung
  # geändert hat. Was du danach per Rechtsklick wählst, bleibt also erhalten.
  systemd.user.services.hintergrund-dynamisch = lib.mkIf dynAn {
    description = "Dynamischer Hintergrund auf allen Bildschirmen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15"; # warten, bis Plasma da ist
      ExecStart = pkgs.writeShellScript "hintergrund-dynamisch" ''
        merker="$HOME/.local/state/nixos-config/hintergrund-dynamisch"
        soll=${lib.escapeShellArg e.dynamischerHintergrund}
        ${lib.optionalString (e.btcChart or false) ''
        # Live-Chart ist der Hintergrund (Knopf neben der Uhr): Bilder nicht wechseln
        [ "$(cat "$HOME/.local/state/nixos-config/hintergrund-modus" 2>/dev/null || echo chart)" = chart ] && exit 0
        # Zufall: Bild aus der im Knopf gewählten Auswahl (dynamisch / gemischt / statisch)
        [ "$soll" = "Zufall" ] && exec /run/current-system/sw/bin/wallpaper-mode tick
        ''}
        # "Zufall": bei jedem Anmelden und alle hintergrundDiashowMinuten ein anderes Bild
        [ "$soll" != "Zufall" ] && [ "$(cat "$merker" 2>/dev/null)" = "$soll" ] && exit 0
        ${dynBefehl}/bin/wallpaper-dynamic "$soll" \
          && mkdir -p "$(dirname "$merker")" && echo "$soll" > "$merker"
      '';
    };
  };

  systemd.user.services.hintergrund-angleichen = lib.mkIf kde {
    description = "Hintergrund-Wechsel auf alle Bildschirme übertragen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 20"; # warten, bis Plasma da ist
      ExecStart = "${angleichen}/bin/wallpaper-sync";
      Restart = "on-failure";
      RestartSec = 30;
      Nice = 10;
    };
  };

  systemd.user.timers.hintergrund-dynamisch = lib.mkIf (dynAn && e.dynamischerHintergrund == "Zufall" && e.hintergrundDiashowMinuten > 0) {
    wantedBy = [ "timers.target" ];
    # alle hintergrundDiashowMinuten Minuten ein anderes dynamisches Bild (mind. 5)
    timerConfig = let m = "${toString (lib.max 5 e.hintergrundDiashowMinuten)}min"; in {
      OnUnitActiveSec = m;
      OnStartupSec = m;
    };
  };

  systemd.user.services.hintergrund-wechseln = lib.mkIf (kde && !dynAn) {
    description = "Gleiches Hintergrundbild auf allen Bildschirmen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15"; # warten, bis Plasma da ist
      ExecStart = "${kdeGleich}/bin/hintergrund-wechseln";
    };
  };
  systemd.user.timers.hintergrund-wechseln = lib.mkIf (kde && !dynAn && e.hintergrundDiashowMinuten > 0) {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnUnitActiveSec = "${toString e.hintergrundDiashowMinuten}min";
      OnStartupSec = "${toString e.hintergrundDiashowMinuten}min";
    };
  };

  environment.systemPackages = [ sammlung ] ++ lib.optional kde kdeGleich
    ++ lib.optionals (e.desktop == "kde") [ kdeBilder ]
    ++ lib.optionals dynAn [ dyn.plugin dyn.bilder dynBefehl ];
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
