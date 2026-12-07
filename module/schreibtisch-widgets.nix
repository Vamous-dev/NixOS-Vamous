# ──────────────────────────────────────────────────────────────────────
# Eigene Schreibtisch-Widgets (klein und sparsam, nur QtQuick):
#   Wetter   (wetterWidget)   – ohne Ortsanzeige, gut zum Streamen. Daten von
#                               Open-Meteo, ohne Konto. Den Ort tippst du einmal
#                               im Widget ein; er wird nur grob gespeichert.
#   Kalender (kalenderWidget) – zeigt die Termine aus einem Freigabe-Link (z. B.
#                               Proton Calendar) als Tag/Woche/Liste und erinnert.
#                               Nur lesen. Den Link fügst du im Widget ein, er
#                               bleibt auf diesem PC (nie im Config-Repo).
#   Proton-Menü (protonMenue) – kleines Symbol neben der Uhr. Ein Klick klappt
#                               die Proton-Apps auf (Mail, Kalender, Drive, Docs,
#                               Sheets, Meet, Lumo, Wallet) und kopiert deinen
#                               festen Meet-Link. Läuft nichts im Hintergrund.
#                               Auf GNOME kommt automatisch die GNOME-Fassung
#                               (pakete/proton-menue-gnome), Symbol oben rechts.
#   Temperatur (temperaturWidget) – CPU-Temperatur groß + Kurve der letzten 10 Minuten,
#                               CPU-Last als blasse Fläche. Misst nicht selbst, liest
#                               nur die Datei des PC-Wächters (alle 5 s). Klick = Hitze-
#                               Bericht für Claude in der Zwischenablage.
#                               GNOME: Temperatur oben in der Leiste, Klick = Kurve.
#   PC Performance (leistungWidget) – Symbol im Dock (klappt auf/zu): CPU gesamt + Leistungs-/Effizienzkerne + Takt, RAM,
#                               Grafik (Auslastung, Takt) und Temperatur, je mit Balken
#                               und Mini-Kurve. Liest dieselbe Datei des PC-Wächters,
#                               misst nicht selbst. Klick = KDE-Systemmonitor.
#                               GNOME: dieselben Werte im Temperatur-Menü oben.
# GNOME hat keine Schreibtisch-Widgets, darum dort:
#   Wetter   – Erweiterung oben in der Leiste (pakete/gnome-widgets/wetter), ohne Ort
#   Kalender – derselbe Freigabe-Link landet im eingebauten GNOME-Kalender (Menü der
#              Uhr, App „Kalender“, Erinnerungen als GNOME-Meldung). Link eintragen:
#              calendar-link (oder er ist schon da, weil ihn das KDE-Widget gespeichert hat)
#   Spotify-Menü (spotifyMenue) – grünes Symbol neben der Uhr. Steuert Spotify
#                               ganz ohne Fenster: Play/Pause, Zurück/Weiter,
#                               Lautstärke, Zufall, Wiederholen, Lieblingssongs,
#                               Playlists. Spielt über module/spotify-menue.nix.
#                               GNOME: pakete/spotify-menue-gnome.
#   Android-Menü (androidMenue) – grünes App-Raster neben der Uhr. Ein Klick
#                               zeigt alle installierten Android-Apps (Waydroid,
#                               auch Kindle) mit Symbol, Klick startet die App.
#                               Liest nur Dateien, Android muss nicht laufen.
#                               GNOME: pakete/android-menue-gnome.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";
  paket = name: quelle: pkgs.runCommand name { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.${name}
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${quelle}/metadata.json $ziel/metadata.json
    cp ${quelle}/ui/*.qml $ziel/contents/ui/
    cp ${quelle}/config/main.xml $ziel/contents/config/main.xml
  '';
  wetter = paket "wetter" ../pakete/wetter-widget;
  kalender = paket "kalender" ../pakete/kalender-widget;
  temperatur = paket "temperatur" ../pakete/temperatur-widget;
  temperaturAn = e.temperaturWidget or true;
  # PC Performance: Symbol (Tacho) rechts in der Leiste, Klick klappt es auf wie das
  # WLAN-Menü (dock-reset setzt es dorthin, Liste leisteMenues). Solange es zu ist,
  # läuft davon nichts (der Wächter misst ohnehin). Befehl pc-performance öffnet es
  # zusätzlich als eigenes Fenster.
  leistung = pkgs.runCommand "pc-performance" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.leistung
    mkdir -p $ziel/contents/ui $ziel/contents/config $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/leistung-widget}/metadata.json $ziel/metadata.json
    cp ${../pakete/leistung-widget}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/leistung-widget}/config/main.xml $ziel/contents/config/main.xml
    cp ${../pakete/leistung-widget}/symbol.svg $out/share/icons/hicolor/scalable/apps/nixos-pc-performance-tacho.svg
    install -Dm755 /dev/stdin $out/bin/pc-performance <<'ENDE'
    #!${pkgs.bash}/bin/bash
    if ${pkgs.procps}/bin/pkill -f '^plasmawindowed org.nixosconfig.leistung( |$)'; then exit 0; fi
    exec ${pkgs.util-linux}/bin/setsid plasmawindowed org.nixosconfig.leistung >/dev/null 2>&1 </dev/null
    ENDE
    install -Dm644 /dev/stdin $out/share/applications/pc-performance.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=PC Performance
    GenericName=CPU, RAM, Grafik, Temperatur
    Exec=$out/bin/pc-performance
    Icon=nixos-pc-performance-tacho
    Categories=System;Monitor;
    Keywords=leistung;cpu;ram;gpu;temperatur;performance;
    StartupWMClass=plasmawindowed
    ENDE
    substituteInPlace $out/share/applications/pc-performance.desktop --replace-fail '$out' "$out"
  '';
  leistungAn = e.leistungWidget or true;
  # Eigene Uhr für die Leiste (Städte, Wetter, Kalender), nutzt das Wettersymbol mit
  uhr = pkgs.runCommand "uhr-widget" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.uhr
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/uhr-widget}/metadata.json $ziel/metadata.json
    cp ${../pakete/uhr-widget}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/wetter-widget}/ui/WetterSymbol.qml $ziel/contents/ui/
    cp ${../pakete/uhr-widget}/config/main.xml $ziel/contents/config/main.xml
  '';

  proton = pkgs.runCommand "proton-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.proton
    mkdir -p $ziel/contents/ui $ziel/contents/config $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/proton-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/proton-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/proton-menue}/config/main.xml $ziel/contents/config/main.xml
    cp ${../pakete/proton-menue}/ui/symbol.svg $out/share/icons/hicolor/scalable/apps/nixos-proton-menue.svg
    # Dock-Symbol „Proton“: klappt das Menü als kleines Fenster über dem Dock auf,
    # ein zweiter Klick schließt es (wie das KI-Menü)
    install -Dm755 /dev/stdin $out/bin/proton-menu-dock <<'ENDE'
    #!${pkgs.bash}/bin/bash
    if ${pkgs.procps}/bin/pkill -f '^plasmawindowed org.nixosconfig.proton( |$)'; then exit 0; fi
    exec ${pkgs.util-linux}/bin/setsid plasmawindowed org.nixosconfig.proton >/dev/null 2>&1 </dev/null
    ENDE
    install -Dm644 /dev/stdin $out/share/applications/proton-apps.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=Proton
    GenericName=Proton Mail, Calendar, Drive, Docs
    Exec=$out/bin/proton-menu-dock
    Icon=nixos-proton-menue
    Categories=Network;
    Keywords=proton;mail;calendar;kalender;drive;
    StartupWMClass=plasmawindowed
    ENDE
    substituteInPlace $out/share/applications/proton-apps.desktop --replace-fail '$out' "$out"
  '';

  spotify = pkgs.runCommand "spotify-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.spotify
    mkdir -p $ziel/contents/ui $ziel/contents/config $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/spotify-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/spotify-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/spotify-menue}/config/main.xml $ziel/contents/config/main.xml
    cp ${../pakete/spotify-menue}/ui/symbol.svg $out/share/icons/hicolor/scalable/apps/nixos-spotify-menue.svg
  '';
  spotifyMenue = e.spotifyMenue or true;

  android = pkgs.runCommand "android-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.android
    mkdir -p $ziel/contents/ui $ziel/contents/config $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/android-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/android-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/android-menue}/config/main.xml $ziel/contents/config/main.xml
  '';
  androidMenue = (e.androidMenue or true) && (e.kindleApp or false);

  # Holt die Termine (nur lesen) und gibt sie dem Widget als JSON
  kalenderAbruf = pkgs.writers.writePython3Bin "kalender-abruf"
    { libraries = with pkgs.python3Packages; [ icalendar recurring-ical-events ]; flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/kalender-abruf.py);

  # Erinnerung als KDE-Benachrichtigung mit Ton. Titel/Text kommen als %XX-kodierter Text.
  kalenderMelden = pkgs.writeShellApplication {
    name = "kalender-melden";
    runtimeInputs = with pkgs; [ libnotify pipewire coreutils ];
    text = ''
      titel="$(printf '%b' "''${1//%/\\x}")"
      text="$(printf '%b' "''${2//%/\\x}")"
      notify-send -a "Kalender" -i view-calendar -u critical -- "$titel" "$text" || true
      ton=/run/current-system/sw/share/sounds/ocean/stereo/alarm-clock-elapsed.oga
      if [ -e "$ton" ]; then pw-play "$ton" >/dev/null 2>&1 || true; fi
    '';
  };

  # ── GNOME ──
  wetterGnome = pkgs.runCommand "gnome-shell-extension-wetter" { passthru.extensionUuid = "wetter@nixos-vamous"; } ''
    ziel=$out/share/gnome-shell/extensions/wetter@nixos-vamous
    mkdir -p $ziel
    cp ${../pakete/gnome-widgets/wetter}/* $ziel/
  '';
  temperaturGnome = pkgs.runCommand "gnome-shell-extension-temperatur" { passthru.extensionUuid = "temperatur@nixos-vamous"; } ''
    ziel=$out/share/gnome-shell/extensions/temperatur@nixos-vamous
    mkdir -p $ziel
    cp ${../pakete/gnome-widgets/temperatur}/* $ziel/
  '';
  kalenderGnome = pkgs.writers.writePython3Bin "kalender-gnome" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/kalender-gnome.py);
  kalenderLink = pkgs.writeShellApplication {
    name = "calendar-link";
    runtimeInputs = [ kalenderGnome ];
    text = ''exec kalender-gnome --link "$@"'';
  };
in
{
  # GNOME: Kalender-Link bei jeder Anmeldung in den GNOME-Kalender übernehmen
  systemd.user.services.kalender-gnome = lib.mkIf (gnome && (e.kalenderWidget or true)) {
    description = "Kalender-Freigabe-Link in den GNOME-Kalender übernehmen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    path = [ pkgs.systemd ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${kalenderGnome}/bin/kalender-gnome"; };
  };

  environment.systemPackages =
    lib.optionals kde (
      lib.optional (e.wetterWidget or true) wetter
      ++ lib.optionals (e.kalenderWidget or true) [ kalender kalenderAbruf kalenderMelden ]
      ++ lib.optional (e.protonMenue or true) proton
      ++ lib.optional spotifyMenue spotify
      ++ lib.optional androidMenue android
      ++ lib.optional temperaturAn temperatur
      ++ lib.optional leistungAn leistung
      ++ lib.optional (e.eigeneUhr or true) uhr
    )
    # GNOME: dieselben Proton-Apps als Erweiterung oben rechts (eingeschaltet in desktop.nix)
    ++ lib.optional (gnome && (e.protonMenue or true)) (pkgs.callPackage ../pakete/proton-menue-gnome { })
    ++ lib.optional (gnome && (e.wetterWidget or true)) wetterGnome
    ++ lib.optional (gnome && (temperaturAn || leistungAn)) temperaturGnome
    ++ lib.optionals (gnome && (e.kalenderWidget or true)) [ kalenderGnome kalenderLink pkgs.gnome-calendar ]
    ++ lib.optional (gnome && spotifyMenue) (pkgs.callPackage ../pakete/spotify-menue-gnome { })
    ++ lib.optional (gnome && androidMenue) (pkgs.callPackage ../pakete/android-menue-gnome { });
}
