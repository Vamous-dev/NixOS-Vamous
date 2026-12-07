# ──────────────────────────────────────────────────────────────────────
# Wave Terminal als Haupt-Terminal (Schalter: waveTerminal).
#   Suche "terminal" oder "console" → terminal-wave / console-wave (Wave)
#                                     terminal-original / console-original (Konsole)
#   Dock: terminal-wave (Datei waveterm.desktop). Konsole bleibt komplett erhalten (Dolphin, Claude-Reiter).
#   Telemetrie und Auto-Update von Wave sind aus.
#   Probleme mit Wave? Befehl  wave-log  sammelt die Meldungen für Claude.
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

  # wave-log: die letzten Meldungen von Wave in eine Datei in Dokumente und in die
  # Zwischenablage, damit du sie Claude schicken kannst
  # net-watch: Netzwerk fürs Trading, jede Sekunde eine Zeile:
  # Ping zum Router und ins Internet (ms), Download/Upload. Braucht kaum Leistung.
  # Optional eigenes Ziel (z. B. Broker-Server): net-watch HOST
  # GPU-Anzeige für den Knopf "GPU" (passend zur Grafikkarte des Geräts)
  gpuAnzeige =
    let g = e.grafikkarte or "intel"; in
    if lib.hasPrefix "nvidia" g then pkgs.nvtopPackages.nvidia
    else if g == "amd" then pkgs.nvtopPackages.amd
    else pkgs.nvtopPackages.intel;

  netzAnzeige = pkgs.writeShellApplication {
    name = "net-watch";
    runtimeInputs = with pkgs; [ coreutils iputils iproute2 gawk ];
    text = ''
      ziel="''${1:-1.1.1.1}"
      gw="$(ip route show default 2>/dev/null | awk '/default/ {print $3; exit}')"
      dev="$(ip route show default 2>/dev/null | awk '/default/ {print $5; exit}')"
      [ -n "$dev" ] || { echo "Keine Netzwerkverbindung."; exit 1; }
      bytes() { awk -v d="$dev:" '$1==d {print $2, $10}' /proc/net/dev; }
      ms() {
        local r
        r="$(ping -n -c1 -W1 "$1" 2>/dev/null | awk -F'time=' '/time=/{split($2,a," "); print a[1]; exit}')"
        if [ -z "$r" ]; then printf '\033[1;31m  weg \033[0m'
        else
          local f=32; awk -v x="$r" 'BEGIN{exit !(x>=50)}' && f=33; awk -v x="$r" 'BEGIN{exit !(x>=150)}' && f=31
          printf '\033[1;%sm%5.1f ms\033[0m' "$f" "$r"
        fi
      }
      rate() { awk -v b="$1" 'BEGIN{ if (b>=1048576) printf "%6.1f MB/s", b/1048576; else printf "%6.0f KB/s", b/1024 }'; }
      echo "Netz ($dev)   Router: ''${gw:-?}   Internet: $ziel   (Strg+C = Ende)"
      read -r rx0 tx0 < <(bytes)
      while true; do
        sleep 1
        read -r rx1 tx1 < <(bytes)
        printf '\r%s  Router %s  Internet %s  ↓ %s  ↑ %s   ' "$(date +%H:%M:%S)" \
          "$( [ -n "$gw" ] && ms "$gw" || echo '   - ')" "$(ms "$ziel")" \
          "$(rate $((rx1 - rx0)))" "$(rate $((tx1 - tx0)))"
        rx0=$rx1; tx0=$tx1
      done
    '';
  };

  waveLog = pkgs.writeShellApplication {
    name = "wave-log";
    runtimeInputs = with pkgs; [ coreutils gawk xdg-user-dirs wl-clipboard procps ];
    text = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      log="''${XDG_DATA_HOME:-$HOME/.local/share}/waveterm/waveapp.log"
      mkdir -p "$dok"
      ziel="$dok/wave-fehler.txt"
      {
        echo "Wave-Meldungen vom $(date '+%d.%m.%Y %H:%M')"
        echo "--- Speicher/CPU der Wave-Prozesse ---"
        ps -eo rss=,pcpu=,comm= | awk '$3 ~ /wave/ && $3 != "wave-log" {printf "%6.0f MB  %5s %%  %s\n", $1/1024, $2, $3}' || true
        echo "--- Letzte 300 Zeilen aus waveapp.log ---"
        tail -n 300 "$log" 2>/dev/null || echo "(keine Log-Datei gefunden: $log)"
      } > "$ziel"
      wl-copy < "$ziel" 2>/dev/null || true
      echo "Gespeichert: $ziel (auch in der Zwischenablage, einfach bei Claude einfügen)"
    '';
  };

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
    # Wave: Telemetrie und Auto-Update aus, Web-Startseite X. Sparsam: nur die 3 zuletzt
    # benutzten Tabs bleiben im Speicher, keine Durchsichtigkeit/Unschärfe. Deine Tabs, Fenster
    # und Einstellungen bleiben. Wave AI bleibt (Alt+Umschalt+A), Claude gibt es als Knopf.
    if jq '. + {"telemetry:enabled": false, "autoupdate:enabled": false,
        "web:defaulturl": "https://x.com", "web:defaultsearch": "https://duckduckgo.com/?q={query}",
        "window:maxtabcachesize": 3, "window:transparent": false, "window:blur": false,
        "window:magnifiedblockblurprimarypx": 0, "window:magnifiedblockblursecondarypx": 0}' "$conf/settings.json" > "$conf/settings.json.neu"; then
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
      "widget@x": { "display:order": 1, "icon": "brands@x-twitter", "label": "X",
        "blockdef": { "meta": { "view": "web", "url": "https://x.com" } } },
      "widget@claude": { "display:order": 2, "icon": "solid@asterisk", "label": "Claude",
        "blockdef": { "meta": { "view": "web", "url": "https://claude.ai", "web:useragenttype": "mobile:android" } } },
      "widget@claude-chat": { "display:order": 3, "icon": "solid@terminal", "label": "Claude Chat",
        "blockdef": { "meta": { "view": "term", "controller": "cmd", "cmd": "bash -lc 'cd ~/Dokumente; claude; exec bash -l'" } } },
      "widget@netz": { "display:order": 4, "icon": "solid@wifi", "label": "Netz",
        "blockdef": { "meta": { "view": "term", "controller": "cmd", "cmd": "net-watch" } } },
      "widget@leistung": { "display:order": 5, "icon": "solid@gauge-high", "label": "Leistung",
        "blockdef": { "meta": { "view": "term", "controller": "cmd", "cmd": "btop" } } },
      "widget@gpu": { "display:order": 6, "icon": "solid@microchip", "label": "GPU",
        "blockdef": { "meta": { "view": "term", "controller": "cmd", "cmd": "nvtop" } } },
      "widget@hitze": { "display:order": 7, "icon": "solid@temperature-half", "label": "Hitze",
        "blockdef": { "meta": { "view": "term", "controller": "cmd", "cmd": "heat-watch" } } }
    }
    ENDE
    fi
    # Knöpfe "X" und "Claude" in der rechten Leiste (fehlende ergänzen, sonst nichts ändern)
    [ -s "$conf/widgets.json" ] || echo '{}' > "$conf/widgets.json"
    if jq '
        .["widget@x"] //= {"display:order": 1, "icon": "brands@x-twitter", "label": "X",
          "blockdef": {"meta": {"view": "web", "url": "https://x.com"}}}
        | .["widget@claude"] //= {"display:order": 2, "icon": "solid@asterisk", "label": "Claude",
          "blockdef": {"meta": {"view": "web", "url": "https://claude.ai"}}}
        # Knopf "Claude Chat": Claude Code direkt in Wave (nur Dokumente + Sierra-Ordner)
        | .["widget@claude-chat"] //= {"display:order": 3, "icon": "solid@terminal", "label": "Claude Chat",
          "blockdef": {"meta": {"view": "term", "controller": "cmd",
            "cmd": "bash -lc \"cd ~/Dokumente; claude; exec bash -l\""}}}
        # Knopf "Netz": Ping und Download/Upload laufend (net-watch)
        | .["widget@netz"] //= {"display:order": 4, "icon": "solid@wifi", "label": "Netz",
          "blockdef": {"meta": {"view": "term", "controller": "cmd", "cmd": "net-watch"}}}
        # Knopf "Leistung": CPU, RAM, Temperatur, Prozesse (btop)
        | .["widget@leistung"] //= {"display:order": 5, "icon": "solid@gauge-high", "label": "Leistung",
          "blockdef": {"meta": {"view": "term", "controller": "cmd", "cmd": "btop"}}}
        # Knopf "GPU": Auslastung der Grafik, auch je Programm (nvtop)
        | .["widget@gpu"] //= {"display:order": 6, "icon": "solid@microchip", "label": "GPU",
          "blockdef": {"meta": {"view": "term", "controller": "cmd", "cmd": "nvtop"}}}
        # Knopf "Hitze": CPU-Temperatur als Kurve der letzten 10 Minuten (heat-watch)
        | .["widget@hitze"] //= {"display:order": 7, "icon": "solid@temperature-half", "label": "Hitze",
          "blockdef": {"meta": {"view": "term", "controller": "cmd", "cmd": "heat-watch"}}}
        # Symbole: X-Logo (Marken-Symbol), Claude-Stern. Nur unsere alten Symbole
        # werden ersetzt, selbst gewählte bleiben.
        | if .["widget@x"].icon == "x-twitter" then .["widget@x"].icon = "brands@x-twitter" else . end
        | if .["widget@claude"].icon == "comment" then .["widget@claude"].icon = "solid@asterisk" else . end
        | if .["widget@claude-chat"].icon == "robot" then .["widget@claude-chat"].icon = "solid@terminal" else . end
        # claude.ai lehnt Wave als "nicht verifizierten Browser" ab → als Handy-Chrome melden
        | if .["widget@claude"].blockdef.meta.url == "https://claude.ai"
          then .["widget@claude"].blockdef.meta["web:useragenttype"] //= "mobile:android" else . end
      ' "$conf/widgets.json" > "$conf/widgets.json.neu"; then
      mv "$conf/widgets.json.neu" "$conf/widgets.json"
    else
      rm -f "$conf/widgets.json.neu"
    fi
  '';
in
lib.mkIf (e.waveTerminal or false) {
  environment.systemPackages = [ wave waveLog netzAnzeige gpuAnzeige ] ++ eintraege;

  systemd.user.services.wave-einrichten = {
    description = "Wave Terminal: Suche und Datenschutz einrichten";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = einrichten; };
  };
}
