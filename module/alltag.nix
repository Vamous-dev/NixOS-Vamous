# ──────────────────────────────────────────────────────────────────────
# Trading-Alltag: Handelszeit (kein Standby, Nicht stören), Autostart,
# Fensterplatz für Sierra Chart, automatische Updates am Wochenende,
# Hell/Dunkel nach Tageszeit, Weltuhren, Zwischenablage.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, config, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";

  # ── Handelszeit: blockiert Standby/Sperre und schaltet "Nicht stören" ein ──
  python = pkgs.python3.withPackages (ps: [ ps.pygobject3 ]);
  nichtStoerenKde = pkgs.writeScript "nicht-stoeren-kde" ''
    #!${python}/bin/python3
    # Hält "Nicht stören" in KDE, solange dieses Programm läuft.
    import sys, time
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    bus.call_sync("org.freedesktop.Notifications", "/org/freedesktop/Notifications",
                  "org.freedesktop.Notifications", "Inhibit",
                  GLib.Variant("(ssa{sv})", ("handelszeit", "Handelszeit", {})),
                  None, Gio.DBusCallFlags.NONE, -1, None)
    time.sleep(int(sys.argv[1]))
  '';

  handelszeit = pkgs.writeShellApplication {
    name = "handelszeit";
    runtimeInputs = with pkgs; [ coreutils glib ] ++ lib.optional kde kdePackages.kde-cli-tools;
    text = ''
      # Nur Mo–Fr und nur innerhalb der Handelszeit
      tag="$(TZ=${e.handelszeitZone} date +%u)"
      [[ "$tag" -le 5 ]] || exit 0
      jetzt="$(date +%s)"
      von="$(TZ=${e.handelszeitZone} date -d "${e.handelszeitVon}" +%s)"
      bis="$(TZ=${e.handelszeitZone} date -d "${e.handelszeitBis}" +%s)"
      if (( jetzt < von - 60 || jetzt >= bis )); then exit 0; fi
      dauer=$(( bis - jetzt ))
      echo "Handelszeit: $dauer Sekunden kein Standby/keine Sperre."
      ${lib.optionalString (e.handelszeitNichtStoeren && kde) ''${nichtStoerenKde} "$dauer" &''}
      ${lib.optionalString (e.handelszeitNichtStoeren && gnome) ''
        gsettings set org.gnome.desktop.notifications show-banners false
        trap 'gsettings set org.gnome.desktop.notifications show-banners true' EXIT
      ''}
      ${if kde then ''kde-inhibit --power --screenSaver sleep "$dauer"''
        else if gnome then ''gnome-session-inhibit --inhibit idle:suspend --reason Handelszeit sleep "$dauer"''
        else ''systemd-inhibit --what=idle:sleep --why=Handelszeit sleep "$dauer"''}
    '';
  };

  # Bekannte Städte für die GNOME-Weltuhr (Wetterstation + Lage in Bogenmaß)
  staedte = {
    "America/Panama" = { name = "Panama"; code = "MPTO"; lat = 0.15833; lon = -1.38550; };
    "America/New_York" = { name = "New York"; code = "KNYC"; lat = 0.71171; lon = -1.29097; };
    "America/Chicago" = { name = "Chicago"; code = "KMDW"; lat = 0.72676; lon = -1.53126; };
    "Europe/London" = { name = "London"; code = "EGWU"; lat = 0.89797; lon = -0.00733; };
    "Europe/Berlin" = { name = "Berlin"; code = "EDDT"; lat = 0.91746; lon = 0.23143; };
    "Asia/Tokyo" = { name = "Tokyo"; code = "RJTI"; lat = 0.62191; lon = 2.43965; };
  };
  gnomeUhren = map (z: staedte.${z}) (lib.filter (z: staedte ? ${z}) e.weltuhren);

  # ── KDE-Fensterregeln ──
  hauptMonitor = lib.findFirst (m: (m.prioritaet or 0) == 1) null (e.monitore or [ ]);
  kwinRegeln =
    # Kooha liegt wie ein Schreibtisch-Element oben links unter allen Fenstern
    # (Startplatz unter dem Rechner; du kannst es verschieben).
    lib.optional ((e.kooha or false) && hauptMonitor != null) {
      id = "kooha";
      text = ''
        [kooha]
        Description=Kooha: auf dem Schreibtisch, unter allen Fenstern
        wmclass=.*[Kk]ooha.*
        wmclassmatch=3
        position=${toString (hauptMonitor.x + 40)},${toString (hauptMonitor.y + 560)}
        positionrule=3
        below=true
        belowrule=2
        skiptaskbar=true
        skiptaskbarrule=2
        skipswitcher=true
        skipswitcherrule=2
      '';
    }
    ++ lib.optional (e.sierraChart && e.sierraChartBildschirm >= 0) {
      id = "sierrachart";
      text = ''
        [sierrachart]
        Description=Sierra Chart: fester Bildschirm
        wmclass=sierrachart
        wmclassmatch=2
        screen=${toString e.sierraChartBildschirm}
        screenrule=3
        maximizehoriz=true
        maximizehorizrule=3
        maximizevert=true
        maximizevertrule=3
      '';
    };

  # Übersetzer (Crow Translate): Klick aufs Symbol unten rechts → Fenster geht
  # dort auf, wo die Maus ist (also direkt über der Leiste). Größe frei änderbar,
  # Crow merkt sich die Größe. Schließen = zurück ins Symbol.
  kwinRegelnUebersetzer = lib.optional (e.spotifyMini or false) {
    id = "spotifymini";
    text = ''
      [spotifymini]
      Description=Spotify Mini: kleines Fenster
      wmclass=brave-open.spotify.com__-Default
      wmclassmatch=1
      size=420,720
      sizerule=3
      placement=7
      placementrule=3
    '';
  } ++ lib.optional (e.cmeLiquiditaet or true) {
    id = "cmeliquiditaet";
    text = ''
      [cmeliquiditaet]
      Description=CME Liquidity Tool: Fenster an der Leiste
      wmclass=org.nixosconfig.CmeLiquiditaet
      wmclassmatch=1
      placement=7
      placementrule=2
    '';
  } ++ lib.optional ((e.androidMenue or true) && (e.kindleApp or false)) {
    id = "androidapps";
    text = ''
      [androidapps]
      Description=Android-Apps: kleines Menü-Fenster über dem Dock-Symbol
      wmclass=plasmawindowed
      wmclassmatch=1
      title=Android
      titlematch=2
      placement=7
      placementrule=2
      above=true
      aboverule=2
    '';
  } ++ lib.optional (e.protonMenue or true) {
    id = "protonapps";
    text = ''
      [protonapps]
      Description=Proton: kleines Menü-Fenster über dem Dock-Symbol
      wmclass=plasmawindowed
      wmclassmatch=1
      title=Proton
      titlematch=2
      placement=7
      placementrule=2
      above=true
      aboverule=2
    '';
  } ++ lib.optional (e.leistungWidget or true) {
    id = "pcperformance";
    text = ''
      [pcperformance]
      Description=PC Performance: kleines Fenster über dem Dock-Symbol
      wmclass=plasmawindowed
      wmclassmatch=1
      title=PC Performance
      titlematch=2
      placement=7
      placementrule=2
      above=true
      aboverule=2
    '';
  } ++ lib.optional (e.kiMenue or true) {
    id = "kiapps";
    text = ''
      [kiapps]
      Description=KI: kleines Menü-Fenster über dem Dock-Symbol
      wmclass=plasmawindowed
      wmclassmatch=1
      title=KI-Menü
      titlematch=2
      placement=7
      placementrule=2
      above=true
      aboverule=2
    '';
  } ++ lib.optional (e.uebersetzer or true) {
    id = "uebersetzer";
    text = ''
      [uebersetzer]
      Description=Übersetzer: Fenster an der Leiste
      wmclass=org.kde.CrowTranslate
      wmclassmatch=1
      placement=7
      placementrule=2
    '';
  };

  # Befehl "folders": was liegt wo (Erklärung + Baum von Dokumente)
  ordnerUebersicht = pkgs.writeShellApplication {
    name = "folders";
    runtimeInputs = with pkgs; [ eza xdg-user-dirs coreutils ];
    text = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      cat <<TEXT
      WAS LIEGT WO
        ~/nixos-config            die Konfiguration (Git, geht auf GitHub, ohne persoenlich.nix)
        Dokumente/Obsidian        ALLES von Claude (Obsidian-Tresor): Claude-Chats, -Projekte,
                                  -Gedächtnis, -Artefakte, -Exporte, Mini-Programme
        Dokumente/Skripte         ALLE Skripte der Config, nach Thema, je mit README (nur lesen)
        Dokumente/Mini-Programme  deine kleinen Skripte (pc-customize)
        Dokumente/Archive         alte Config-ZIPs (aufräumen: zip-cleanup)
        Dokumente/NixOS-Configs   hier die Config-ZIPs speichern (nixos-config-update)
        Dokumente/Books, Whitepapers  Bücher und Papers
        Dokumente/Kindle-Dokumente    PDFs vom Kindle (kindle-usb)
        Videos                    Bildschirm-Aufnahmen
        Bilder/Symbole            Symbole für Ferdium & Co.
        ~/Notizen                 Notizen von "note"
        ~/.local/share/wine-sierrachart/drive_c/SierraChart   Sierra Chart
        ~/.local/share/wine-ironbeam                          Ironbeam
        ~/.local/state/nixos-config                           Protokolle der Config-Befehle

      DOKUMENTE ($dok):
      TEXT
      eza --tree --level="''${1:-2}" --only-dirs --icons=auto "$dok" 2>/dev/null || ls -R "$dok"
      echo
      echo "Tiefer schauen: folders 3"
    '';
  };

  # Befehl "zip-cleanup": alte nixos-config-ZIPs in den Papierkorb (die neuesten bleiben)
  zipAufraeumen = pkgs.writeShellApplication {
    name = "zip-cleanup";
    runtimeInputs = with pkgs; [ findutils coreutils glib xdg-user-dirs ];
    text = ''
      behalten="''${1:-3}"
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      dl="$(xdg-user-dir DOWNLOAD 2>/dev/null || true)"
      [ -n "$dl" ] && [ "$dl" != "$HOME" ] || dl="$HOME/Downloads"
      mapfile -t alle < <(find "$dok" "$dl" -maxdepth 3 -type f -iname 'nixos-config*.zip' -printf '%T@\t%p\n' 2>/dev/null | sort -rn | cut -f2-)
      echo "Gefunden: ''${#alle[@]} Config-ZIPs. Die neuesten $behalten bleiben."
      n=0
      for f in "''${alle[@]}"; do
        n=$((n + 1))
        [ "$n" -le "$behalten" ] && { echo "  bleibt: $f"; continue; }
        gio trash "$f" && echo "  → Papierkorb: $f"
      done
      echo "Fertig. Versehentlich gelöscht? Im Papierkorb wiederherstellen."
    '';
  };

  # ── Autostart ──
  autostartBefehl = {
    claude = "claude-desktop-starten";
    brave = "brave";
    ironbeam = "ironbeam-start";
    obs = "obs";
    signal = "signal-desktop";
    thunderbird = "thunderbird";
    wave = "waveterm"; # öffnet deine Tabs vom letzten Mal wieder
  };
  autostartEintrag = a: pkgs.makeAutostartItem {
    name = "autostart-${a}";
    package = pkgs.makeDesktopItem {
      name = "autostart-${a}";
      desktopName = "Autostart: ${a}";
      exec = autostartBefehl.${a};
      noDisplay = true;
    };
  };

  # ── Automatische Updates (Sa/So nachts) ──
  benutzer = e.benutzername;
  konfig = "/home/${benutzer}/nixos-config";
  autoUpdate = pkgs.writeShellApplication {
    name = "auto-update";
    runtimeInputs = with pkgs; [ git nix nixos-rebuild-ng coreutils util-linux ];
    text = ''
      als() { runuser -u ${benutzer} -- "$@"; }
      cd ${konfig}
      log="/home/${benutzer}/.local/state/nixos-config/protokoll.log"
      schreib() { als sh -c "echo \"$(date '+%d.%m.%Y %H:%M')  AUTO-UPDATE $1\" >> $log"; }
      # Nur wenn keine eigenen, noch nicht angewendeten Änderungen offen sind
      if ! als git diff --quiet HEAD; then schreib "übersprungen: offene Änderungen"; exit 0; fi
      als nix flake update --flake ${konfig}
      # "path:" damit root den Ordner des Benutzers lesen darf
      if nixos-rebuild boot --flake "path:${konfig}#${e.geraet}"; then
        als git add flake.lock
        als git commit -q -m "Automatisches Update ($(date '+%d.%m.%Y'))" || true
        schreib "erfolgreich, aktiv nach dem nächsten Neustart"
      else
        als git checkout -- flake.lock
        schreib "FEHLGESCHLAGEN, nichts geändert"
      fi
    '';
  };
in
{
  # Handelszeit: beim Anmelden und Mo–Fr zum Beginn prüfen
  # Unterordner in "Dokumente" anlegen (nur wenn sie fehlen, nichts wird überschrieben)
  systemd.user.services.ordner-anlegen = {
    description = "Eigene Ordner in Dokumente und Symbole in Bilder anlegen";
    wantedBy = [ "default.target" ];
    serviceConfig.Type = "oneshot";
    path = with pkgs; [ coreutils xdg-user-dirs ];
    script = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      for n in ${lib.escapeShellArgs (e.dokumenteOrdner or [ ])}; do
        mkdir -p "$dok/$n"
      done
      # Symbole für Ferdium & Co. nach Bilder/Symbole (nur wenn sie fehlen)
      bil="$(xdg-user-dir PICTURES 2>/dev/null || true)"
      [ -n "$bil" ] && [ "$bil" != "$HOME" ] || bil="$HOME/Bilder"
      mkdir -p "$bil/Symbole"
      for f in ${../pakete/symbole}/*; do
        [ -e "$bil/Symbole/$(basename "$f")" ] || install -m 644 "$f" "$bil/Symbole/"
      done
    '';
  };

  systemd.user.services.handelszeit = lib.mkIf (e.handelszeit or true) {
    description = "Handelszeit: kein Standby, keine Sperre";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${handelszeit}/bin/handelszeit";
  };
  systemd.user.timers.handelszeit = lib.mkIf (e.handelszeit or true) {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Mon..Fri ${e.handelszeitVon} ${e.handelszeitZone}";
      AccuracySec = "1s";
    };
  };

  environment.systemPackages = [ ordnerUebersicht zipAufraeumen ] ++
    map autostartEintrag (lib.subtractLists ([ "sierrachart" ] ++ lib.optional (!(e.waveTerminal or false)) "wave") e.autostart)
    ++ lib.optionals gnome (with pkgs.gnomeExtensions; [ night-theme-switcher clipboard-indicator ]);

  # Sierra Chart: fester Bildschirm, maximiert (KDE-Fensterregel)
  environment.etc."xdg/kwinrulesrc" = lib.mkIf (kde && kwinRegeln ++ kwinRegelnUebersetzer != [ ]) {
    text = ''
      [General]
      count=${toString (builtins.length (kwinRegeln ++ kwinRegelnUebersetzer))}
      rules=${lib.concatMapStringsSep "," (r: r.id) (kwinRegeln ++ kwinRegelnUebersetzer)}

    '' + lib.concatMapStrings (r: r.text + "\n") (kwinRegeln ++ kwinRegelnUebersetzer);
  };

  # KDE: Hell/Dunkel nach Tageszeit (folgt dem Nachtlicht-Zeitplan)
  environment.etc."xdg/kdeglobals" = lib.mkIf (kde && e.hellDunkelAutomatisch) {
    text = ''
      [KDE]
      AutomaticLookAndFeel=true
      DefaultLightLookAndFeel=org.kde.breeze.desktop
      DefaultDarkLookAndFeel=org.kde.breezedark.desktop
    '';
  };
  # KDE: Zwischenablage
  environment.etc."xdg/klipperrc" = lib.mkIf kde {
    text = ''
      [General]
      MaxClipItems=${toString e.zwischenablageEintraege}
    '';
  };

  # GNOME: Hell/Dunkel nach Tageszeit, Zwischenablage (Erweiterungen werden in desktop.nix eingeschaltet)
  programs.dconf.profiles.user.databases = lib.mkIf gnome [
    {
      # Weltuhren im Kalender-Menü oben (bekannte Städte, Koordinaten in Bogenmaß)
      settings = lib.optionalAttrs (gnomeUhren != [ ]) {
        "org/gnome/shell/world-clocks".locations = map (o:
        lib.gvariant.mkVariant (lib.gvariant.mkTuple [
          (lib.gvariant.mkUint32 2)
          (lib.gvariant.mkVariant (lib.gvariant.mkTuple [
            o.name o.code true
            [ (lib.gvariant.mkTuple [ o.lat o.lon ]) ]
            [ (lib.gvariant.mkTuple [ o.lat o.lon ]) ]
          ]))
        ])) gnomeUhren;
      } // lib.optionalAttrs e.hellDunkelAutomatisch {
        "org/gnome/shell/extensions/nightthemeswitcher/time" = {
          manual-schedule = true;
          sunrise = 1.0 * e.nachtlichtBis;
          sunset = 1.0 * e.nachtlichtAb;
        };
      } // {
        "org/gnome/shell/extensions/clipboard-indicator".history-size = lib.gvariant.mkInt32 e.zwischenablageEintraege;
      };
    }
  ];

  # Weltuhren in KDE: Städte in die Uhr der Leiste eintragen (Klick auf die Uhr zeigt sie,
  # mit Städtenamen statt Kürzeln wie "GMT-5"). Einmal pro Fassung der Liste weltuhren.
  # Was du selbst in der Uhr hinzufügst (Klick auf die Uhr → "Wechseln …" →
  # "Zeitzonen hinzufügen …"), bleibt erhalten.
  systemd.user.services.weltuhren = lib.mkIf (kde && e.weltuhren != [ ] && !(e.eigeneUhr or true)) {
    description = "Weltuhren in die KDE-Uhr eintragen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15";
      ExecStart = pkgs.writeShellScript "weltuhren" ''
        merker="$HOME/.local/state/nixos-config/weltuhren-${builtins.hashString "md5" (builtins.toJSON e.weltuhren)}-v2"
        [ -e "$merker" ] && exit 0
        ausgabe="$(${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
          var neu = ${builtins.toJSON e.weltuhren};
          var n = 0;
          panels().forEach(function (p) {
            p.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
              w.currentConfigGroup = ["Appearance"];
              var alt = w.readConfig("selectedTimeZones", "");
              alt = (typeof alt === "string") ? (alt ? alt.split(",") : []) : alt;
              var liste = ["Local"].concat(neu);
              alt.forEach(function (z) { if (liste.indexOf(z) < 0) liste.push(z); });
              w.writeConfig("selectedTimeZones", liste);
              w.writeConfig("displayTimezoneFormat", 1); // Städtenamen statt Kürzel
              w.writeConfig("wheelChangesTimezone", true);
              w.reloadConfig();
              n++;
            });
          });
          print("WELTUHREN-OK " + n);' 2>&1)" || true
        echo "Weltuhren: $ausgabe"
        case "$ausgabe" in *"WELTUHREN-OK 0"*) ;; *WELTUHREN-OK*) ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$merker")" && ${pkgs.coreutils}/bin/touch "$merker" ;; esac
      '';
    };
  };

  # Automatische Updates
  systemd.services.auto-update = lib.mkIf e.autoUpdates {
    description = "Automatisches Update (wird beim nächsten Neustart aktiv)";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${autoUpdate}/bin/auto-update";
    };
  };
  systemd.timers.auto-update = lib.mkIf e.autoUpdates {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Sat,Sun 03:00";
      Persistent = false; # verpasst = einfach nächstes Mal
      RandomizedDelaySec = "20m";
    };
  };
}
