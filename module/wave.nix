# ──────────────────────────────────────────────────────────────────────
# Wave Terminal als Haupt-Terminal (Schalter: waveTerminal).
#   Suche "terminal" oder "console" → terminal-wave / console-wave (Wave)
#                                     terminal-original / console-original (Konsole)
#   Dock: terminal-wave (Datei waveterm.desktop). Konsole bleibt komplett erhalten (Dolphin, Claude-Reiter).
#   Telemetrie und Auto-Update von Wave sind aus.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  wave = import ../pakete/waveterm.nix { inherit pkgs; };

  # datei = Name der .desktop-Datei. "waveterm" passt zur Fensterkennung von Wave,
  # so landet ein offenes Wave-Fenster auf seinem Dock-Symbol statt daneben.
  eintrag = { name, datei ? name, exec, icon, klasse, kommentar }: pkgs.makeDesktopItem {
    inherit exec icon;
    name = datei;
    desktopName = name;
    genericName = "Terminal";
    comment = kommentar;
    keywords = [ "terminal" "console" "konsole" "shell" "bash" "cmd" ];
    startupWMClass = klasse;
    categories = [ "System" "TerminalEmulator" ];
  };

  eintraege = [
    (eintrag { name = "terminal-wave"; datei = "waveterm"; exec = "waveterm"; icon = "waveterm"; klasse = "Wave"; kommentar = "Wave Terminal"; })
    (eintrag { name = "console-wave"; exec = "waveterm"; icon = "waveterm"; klasse = "Wave"; kommentar = "Wave Terminal"; })
    (eintrag { name = "terminal-original"; exec = "konsole"; icon = "utilities-terminal"; klasse = "konsole"; kommentar = "KDE Konsole (original)"; })
    (eintrag { name = "console-original"; exec = "konsole"; icon = "utilities-terminal"; klasse = "konsole"; kommentar = "KDE Konsole (original)"; })
  ];

  # Den Standard-Eintrag "Konsole" in der Suche ausblenden (dafür gibt es
  # terminal-original / console-original). Programm und Tastenkürzel bleiben.
  einrichten = pkgs.writeShellScript "wave-einrichten" ''
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.jq pkgs.gnugrep pkgs.gnused ]}:$PATH
    apps="$HOME/.local/share/applications"
    mkdir -p "$apps"
    orig=/run/current-system/sw/share/applications/org.kde.konsole.desktop
    if [ -f "$orig" ]; then
      { grep -v '^NoDisplay=' "$orig" | sed '/^\[Desktop Entry\]/a NoDisplay=true'; } > "$apps/org.kde.konsole.desktop"
    fi
    conf="$HOME/.config/waveterm"
    mkdir -p "$conf"
    [ -s "$conf/settings.json" ] || echo '{}' > "$conf/settings.json"
    # Wave: Telemetrie und Auto-Update aus, Web-Startseite X. Deine Tabs, Fenster
    # und Einstellungen bleiben. Wave AI bleibt (Alt+Umschalt+A), Claude gibt es als Knopf.
    if jq '. + {"telemetry:enabled": false, "autoupdate:enabled": false,
        "web:defaulturl": "https://x.com", "web:defaultsearch": "https://duckduckgo.com/?q={query}"}' "$conf/settings.json" > "$conf/settings.json.neu"; then
      mv "$conf/settings.json.neu" "$conf/settings.json"
    else
      rm -f "$conf/settings.json.neu"
    fi
    # Nur bei einer FRISCHEN Installation (Wave noch nie gestartet): schlichter Start.
    # Keine Hilfe-Widgets, nur eigene Wave-AI-Modi, rechte Leiste: Terminal,
    # CPU+Speicher, X und Claude.
    if [ ! -e "''${XDG_DATA_HOME:-$HOME/.local/share}/waveterm" ] && [ ! -e "$conf/widgets.json" ]; then
      if jq '. + {
          "widget:showhelp": false,
          "waveai:showcloudmodes": false
        }' "$conf/settings.json" > "$conf/settings.json.neu"; then
        mv "$conf/settings.json.neu" "$conf/settings.json"
      else
        rm -f "$conf/settings.json.neu"
      fi
      cat > "$conf/widgets.json" <<'ENDE'
    {
      "defwidget@files": { "display:hidden": true },
      "defwidget@web": { "display:hidden": true },
      "defwidget@sysinfo": { "display:order": -2, "icon": "chart-line", "label": "sysinfo",
        "blockdef": { "meta": { "view": "sysinfo", "sysinfo:type": "CPU + Mem" } } },
      "defwidget@processviewer": { "display:hidden": true },
      "widget@x": { "display:order": 1, "icon": "x-twitter", "label": "X",
        "blockdef": { "meta": { "view": "web", "url": "https://x.com" } } },
      "widget@claude": { "display:order": 2, "icon": "comment", "label": "Claude",
        "blockdef": { "meta": { "view": "web", "url": "https://claude.ai" } } }
    }
    ENDE
    fi
    # Knöpfe "X" und "Claude" in der rechten Leiste (fehlende ergänzen, sonst nichts ändern)
    [ -s "$conf/widgets.json" ] || echo '{}' > "$conf/widgets.json"
    if jq '
        .["widget@x"] //= {"display:order": 1, "icon": "x-twitter", "label": "X",
          "blockdef": {"meta": {"view": "web", "url": "https://x.com"}}}
        | .["widget@claude"] //= {"display:order": 2, "icon": "comment", "label": "Claude",
          "blockdef": {"meta": {"view": "web", "url": "https://claude.ai"}}}
      ' "$conf/widgets.json" > "$conf/widgets.json.neu"; then
      mv "$conf/widgets.json.neu" "$conf/widgets.json"
    else
      rm -f "$conf/widgets.json.neu"
    fi
  '';
in
lib.mkIf (e.waveTerminal or false) {
  environment.systemPackages = [ wave ] ++ eintraege;

  systemd.user.services.wave-einrichten = {
    description = "Wave Terminal: Suche und Datenschutz einrichten";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = einrichten; };
  };
}
