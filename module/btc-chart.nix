# ──────────────────────────────────────────────────────────────────────
# Live-Chart als Hintergrund (nur KDE), Schalter: btcChart
#   Auf JEDEM Bildschirm füllt ein Live-Chart den Schreibtisch. Es liegt hinter
#   allen Fenstern wie ein Hintergrund, lässt sich aber anklicken, zoomen
#   (Mausrad), verschieben und umstellen. Deine Schreibtisch-Widgets (Uhren,
#   Wetter, Notizen) liegen darüber.
#   Knopf neben der Uhr UND im Dock („Hintergrund“, Bild mit Chart-Linie):
#     BTC-Chart             – Chart auf allen Bildschirmen (Standard)
#     Bilder alle 30 Min    – Bilder statt Chart, alle 30 Minuten ein anderes
#     Nur dynamisch / Gemischt / Nur statisch – welche Bilder dabei sind
#     Nächstes Bild / Zufallsbild – sofort ein anderes Bild
#   Dasselbe im Terminal: wallpaper-mode chart | rotate | dynamisch | gemischt |
#                         statisch | next | random | list | status
#   Welche Seite: btcChartAdresse (eigene Seite, z.B. ein anderer Chart) oder
#   der TradingView-Chart mit btcChartSymbol und btcChartZeitrahmen.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an und Seite: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.desktop == "kde" && e.btcChart;

  # TradingView "Advanced Chart"-Widget: kostenlos, ohne Konto, live, mit
  # Zeichenwerkzeugen und Zeitrahmen-Wahl. Dunkel, deutsch.
  einstellungJson = builtins.toJSON {
    autosize = true;
    symbol = e.btcChartSymbol;
    interval = e.btcChartZeitrahmen;
    timezone = e.zeitzone;
    theme = "dark";
    style = "1";
    locale = "de_DE";
    allow_symbol_change = true;
    hide_side_toolbar = false;
    save_image = false;
    calendar = false;
    support_host = "https://www.tradingview.com";
  };
  seitenHtml = ''
    <!DOCTYPE html>
    <html lang="de">
    <head>
      <meta charset="utf-8">
      <title>BTC-Chart</title>
      <style>
        html, body { margin: 0; height: 100%; background: #131722; overflow: hidden; }
        .tradingview-widget-container, .tradingview-widget-container__widget { height: 100%; width: 100%; }
      </style>
    </head>
    <body>
      <div class="tradingview-widget-container">
        <div class="tradingview-widget-container__widget"></div>
        <script type="text/javascript" src="https://s3.tradingview.com/external-embedding/embed-widget-advanced-chart.js" async>
        ${einstellungJson}
        </script>
      </div>
    </body>
    </html>
  '';
  # auch als Datei, zum Ansehen im Browser: /run/current-system/sw/share/btc-chart/chart.html
  seite = pkgs.writeTextDir "share/btc-chart/chart.html" seitenHtml;

  widget = pkgs.runCommand "btc-chart-widget" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.btcchart
    mkdir -p $ziel/contents/ui
    cp ${../pakete/btc-chart-widget}/metadata.json $ziel/metadata.json
    substitute ${../pakete/btc-chart-widget}/ui/main.qml $ziel/contents/ui/main.qml \
      --replace-fail '@STARTSEITE@' ${lib.escapeShellArg (builtins.toJSON e.btcChartAdresse)} \
      --replace-fail '@SEITENHTML@' ${lib.escapeShellArg (builtins.toJSON seitenHtml)}
  '';

  menue = pkgs.runCommand "hintergrund-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.hintergrund
    mkdir -p $ziel/contents/ui
    cp ${../pakete/hintergrund-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/hintergrund-menue}/ui/*.qml $ziel/contents/ui/
    install -Dm644 ${../pakete/hintergrund-menue/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-hintergrund-menue.svg
  '';

  # Dock-Symbol "Hintergrund": klappt dasselbe Menü als kleines Fenster über dem
  # Dock auf, nochmal klicken schließt es (wie KI und Android-Apps).
  dockEintrag = pkgs.makeDesktopItem {
    name = "hintergrund-menue";
    desktopName = "Hintergrund";
    genericName = "BTC-Chart oder Bilder als Hintergrund";
    exec = "wallpaper-mode menu";
    icon = "nixos-hintergrund-menue";
    startupWMClass = "plasmawindowed"; # Fenster gehört zum Dock-Symbol
    categories = [ "Settings" "DesktopSettings" ];
    keywords = [ "hintergrund" "wallpaper" "chart" "btc" "bild" "bilder" ];
  };

  typ = "org.nixosconfig.btcchart";
  # Plasma-Skripte (laufen in der Plasma-Oberfläche, nicht im Browser)
  jsChartAn = pkgs.writeText "chart-an.js" ''
    var n = 0;
    desktops().forEach(function (dd) {
      if (dd.screen < 0) { return; }
      var g = screenGeometry(dd.screen);
      var w = dd.widgets("${typ}");
      if (w.length === 0) { dd.addWidget("${typ}", 0, 0, g.width, g.height); }
      else { w.forEach(function (x) { try { x.geometry = new QRectF(0, 0, g.width, g.height); } catch (err) { print(err); } }); }
      n++;
    });
    print("CHART-OK " + n);
  '';
  jsChartAus = pkgs.writeText "chart-aus.js" ''
    desktops().forEach(function (dd) {
      dd.widgets("${typ}").forEach(function (w) { w.remove(); });
    });
    print("CHART-AUS");
  '';
  jsMenueEinrichten = pkgs.writeText "hintergrund-menue.js" ''
    var typ = "org.nixosconfig.hintergrund";
    var da = false;
    function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
    panels().forEach(function (p) {
      p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
        var c = desktopById(t.readConfig("SystrayContainmentId"));
        if (!c) { return; }
        c.currentConfigGroup = ["General"];
        var extra = liste(c, "extraItems");
        var zeigen = liste(c, "shownItems");
        var versteckt = liste(c, "hiddenItems").filter(function (x) { return x !== typ; });
        if (extra.indexOf(typ) < 0) { extra.push(typ); }
        if (zeigen.indexOf(typ) < 0) { zeigen.push(typ); }
        c.writeConfig("extraItems", extra);
        c.writeConfig("shownItems", zeigen);
        c.writeConfig("hiddenItems", versteckt);
        c.reloadConfig();
        da = true;
      });
    });
    if (!da) { panels().forEach(function (p) { if (!da && p.addWidget(typ)) { da = true; } }); }
    print(da ? "MENUE-OK" : "MENUE-FEHLT");
  '';

  befehl = pkgs.writeShellApplication {
    name = "wallpaper-mode";
    runtimeInputs = with pkgs; [ coreutils findutils gnugrep procps util-linux systemd kdePackages.qttools kdePackages.plasma-workspace ];
    text = ''
      stand="$HOME/.local/state/nixos-config"
      datei="$stand/hintergrund-modus"      # chart | wechsel
      auswahlDatei="$stand/hintergrund-auswahl"  # dynamisch | gemischt | statisch
      nrDatei="$stand/hintergrund-nummer"   # Position für "Nächstes Bild"
      mkdir -p "$stand"
      plasma() { qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$1")"; }
      auswahl() { cat "$auswahlDatei" 2>/dev/null || echo dynamisch; }

      # Alle Bilder der aktuellen Auswahl, eins pro Zeile:
      #   d:Name  = dynamisches Bild (folgt der Sonne)
      #   s:Pfad  = statisches Bild (Sammlung und KDE-Bilder)
      liste() {
        local a; a="$(auswahl)"
        if [ "$a" != statisch ]; then
          wallpaper-dynamic list 2>/dev/null | sed -n 's/^  \(.*\)$/d:\1/p' | grep -vx 'd:Mojave' || true
        fi
        if [ "$a" != dynamisch ]; then
          find /run/current-system/sw/share/backgrounds/sammlung/ -maxdepth 1 -type f 2>/dev/null | sort | sed 's/^/s:/'
          for d in /run/current-system/sw/share/wallpapers/*/; do
            [ -d "$d/contents/images" ] && [ ! -e "$d/contents/images/dynamic.avif" ] && echo "s:''${d%/}"
          done
        fi
      }
      setzen() {
        case "$1" in
          d:*) wallpaper-dynamic "''${1#d:}" >/dev/null ;;
          s:*) plasma-apply-wallpaperimage "''${1#s:}" >/dev/null ;;
        esac
        echo "Bild: $(basename "''${1#?:}")"
      }
      bilderAn() {
        echo wechsel > "$datei"
        plasma ${jsChartAus} >/dev/null || true
        systemctl --user restart hintergrund-dynamisch.timer 2>/dev/null || true
      }
      zufall() { setzen "$(liste | shuf -n 1)"; }
      naechstes() {
        local alle n
        mapfile -t alle < <(liste)
        [ "''${#alle[@]}" -gt 0 ] || { echo "Keine Bilder gefunden" >&2; return 1; }
        n="$(cat "$nrDatei" 2>/dev/null || echo -1)"
        n=$(( (n + 1) % ''${#alle[@]} ))
        echo "$n" > "$nrDatei"
        setzen "''${alle[$n]}"
      }

      case "''${1:-status}" in
        status)
          echo "$(cat "$datei" 2>/dev/null || echo chart) $(auswahl)" ;;
        menu)
          # Dock-Symbol: Menü-Fenster auf, beim zweiten Klick zu
          if ! pkill -f '^plasmawindowed org.nixosconfig.hintergrund' 2>/dev/null; then
            setsid plasmawindowed org.nixosconfig.hintergrund >/dev/null 2>&1 &
          fi ;;
        menu-close)
          pkill -f '^plasmawindowed org.nixosconfig.hintergrund' 2>/dev/null || true ;;
        chart)
          echo chart > "$datei"
          plasma ${jsChartAn}
          echo "✅ Hintergrund: Live-Chart auf allen Bildschirmen" ;;
        rotate|wechseln)
          bilderAn; zufall
          echo "✅ Hintergrund: Bilder ($(auswahl)), alle ${toString e.hintergrundDiashowMinuten} Minuten ein anderes" ;;
        dynamisch|dynamic|gemischt|mixed|statisch|static)
          case "$1" in dynamic) a=dynamisch ;; mixed) a=gemischt ;; static) a=statisch ;; *) a="$1" ;; esac
          echo "$a" > "$auswahlDatei"; rm -f "$nrDatei"
          bilderAn; zufall
          echo "✅ Auswahl: $a, alle ${toString e.hintergrundDiashowMinuten} Minuten ein anderes" ;;
        next|weiter|naechstes)
          bilderAn; naechstes ;;
        random|zufall|Zufall)
          bilderAn; zufall ;;
        tick)
          # vom 30-Minuten-Wechsel: nur im Bilder-Modus
          [ "$(cat "$datei" 2>/dev/null || echo chart)" = chart ] && exit 0
          zufall ;;
        list)
          liste ;;
        login)
          # nach dem Anmelden: Knopf neben die Uhr (einmal) und letzten Modus wiederherstellen
          if [ ! -e "$stand/hintergrund-menue-v2" ]; then
            case "$(plasma ${jsMenueEinrichten} 2>&1)" in *MENUE-OK*) touch "$stand/hintergrund-menue-v2" ;; esac
          fi
          if [ "$(cat "$datei" 2>/dev/null || echo chart)" = chart ]; then plasma ${jsChartAn}; else plasma ${jsChartAus}; fi ;;
        *)
          echo "wallpaper-mode chart | rotate | dynamisch | gemischt | statisch | next | random | list | status" >&2
          exit 1 ;;
      esac
    '';
  };
in
{
  config = lib.mkIf an {
    environment.systemPackages = [ seite widget menue dockEintrag befehl pkgs.kdePackages.qtwebengine ];

    systemd.user.services.hintergrund-modus = {
      description = "Live-Chart bzw. Bilder als Hintergrund (letzte Wahl wiederherstellen)";
      wantedBy = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      path = [ "/run/current-system/sw" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 20"; # warten, bis Plasma da ist
        ExecStart = "${befehl}/bin/wallpaper-mode login";
      };
    };
  };
}
