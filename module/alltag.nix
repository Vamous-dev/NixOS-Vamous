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

  # ── Kooha-Aufnahmen umbenennen ──
  # Kooha nennt Videos fest "Kooha-2026-12-04-20-41-30.mp4" (kein Einstellungsfeld dafür).
  # Dieses Skript benennt fertige Aufnahmen um in  4.12.26_20:41_Kooha.mp4
  koohaUmbenennen = pkgs.writeShellApplication {
    name = "kooha-umbenennen";
    runtimeInputs = with pkgs; [ coreutils findutils psmisc xdg-user-dirs ];
    text = ''
      ordner="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")"
      [[ -d "$ordner" ]] || exit 0
      jetzt="$(date +%s)"
      find "$ordner" -maxdepth 2 -type f -name 'Kooha-*' -print0 | while IFS= read -r -d "" datei; do
        name="$(basename "$datei")"
        if [[ "$name" =~ ^Kooha-([0-9]{4})-([0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})\.(.+)$ ]]; then
          # noch in Arbeit? (gerade geändert oder noch geöffnet) → später
          (( jetzt - $(stat -c %Y "$datei") < 15 )) && continue
          fuser -s "$datei" 2>/dev/null && continue
          j="''${BASH_REMATCH[1]}"; m="''${BASH_REMATCH[2]}"; t="''${BASH_REMATCH[3]}"
          neu="$((10#$t)).$((10#$m)).''${j:2:2}_''${BASH_REMATCH[4]}:''${BASH_REMATCH[5]}_Kooha"
          endung="''${BASH_REMATCH[7]}"
          ziel="$(dirname "$datei")/$neu.$endung"
          n=2
          while [[ -e "$ziel" ]]; do ziel="$(dirname "$datei")/''${neu}_$n.$endung"; n=$((n + 1)); done
          mv -n "$datei" "$ziel"
        fi
      done
    '';
  };

  # ── KDE-Fensterregeln ──
  hauptMonitor = lib.findFirst (m: (m.prioritaet or 0) == 1) null (e.monitore or [ ]);
  kwinRegeln =
    lib.optional (e.sierraChart && e.sierraChartBildschirm >= 0) {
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
    }
    # Kooha: klein, immer oben links auf dem Hauptbildschirm (fest), über anderen Fenstern
    ++ lib.optional (e.bildschirmvideo && hauptMonitor != null) {
      id = "kooha";
      text = ''
        [kooha]
        Description=Kooha oben links
        wmclass=kooha
        wmclassmatch=2
        position=${toString (hauptMonitor.x + 16)},${toString (hauptMonitor.y + 16)}
        positionrule=2
        above=true
        aboverule=3
      '';
    };

  # ── Autostart ──
  autostartBefehl = {
    claude = "claude-desktop-starten";
    brave = "brave";
    ironbeam = "ironbeam-starten";
    obs = "obs";
    signal = "signal-desktop";
    thunderbird = "thunderbird";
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

  systemd.user.services.handelszeit = {
    description = "Handelszeit: kein Standby, keine Sperre";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${handelszeit}/bin/handelszeit";
  };
  systemd.user.services.kooha-umbenennen = lib.mkIf e.bildschirmvideo {
    description = "Kooha-Aufnahmen umbenennen (Datum_Uhrzeit_Kooha)";
    serviceConfig = { Type = "oneshot"; ExecStart = "${koohaUmbenennen}/bin/kooha-umbenennen"; };
  };
  systemd.user.timers.kooha-umbenennen = lib.mkIf e.bildschirmvideo {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnStartupSec = "1min"; OnUnitActiveSec = "30s"; AccuracySec = "5s"; };
  };

  systemd.user.timers.handelszeit = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Mon..Fri ${e.handelszeitVon} ${e.handelszeitZone}";
      AccuracySec = "1s";
    };
  };

  environment.systemPackages =
    map autostartEintrag (lib.remove "sierrachart" e.autostart)
    ++ lib.optionals gnome (with pkgs.gnomeExtensions; [ night-theme-switcher clipboard-indicator ]);

  # Sierra Chart: fester Bildschirm, maximiert (KDE-Fensterregel)
  # KDE-Fensterregeln: Sierra Chart fester Bildschirm, Kooha oben rechts
  environment.etc."xdg/kwinrulesrc" = lib.mkIf (kde && kwinRegeln != [ ]) {
    text = ''
      [General]
      count=${toString (builtins.length kwinRegeln)}
      rules=${lib.concatMapStringsSep "," (r: r.id) kwinRegeln}

    '' + lib.concatMapStrings (r: r.text + "\n") kwinRegeln;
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

  # Weltuhren in KDE: einmalig nach dem Anmelden in die Uhr der Leiste eintragen
  systemd.user.services.weltuhren = lib.mkIf (kde && e.weltuhren != [ ]) {
    description = "Weltuhren in die KDE-Uhr eintragen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15";
      ExecStart = pkgs.writeShellScript "weltuhren" ''
        ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
          panels().forEach(function (p) {
            p.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
              w.currentConfigGroup = ["Appearance"];
              w.writeConfig("selectedTimeZones", ${builtins.toJSON ([ "Local" ] ++ e.weltuhren)});
              w.writeConfig("wheelChangesTimezone", true);
            });
          });' || true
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
