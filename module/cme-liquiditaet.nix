# ──────────────────────────────────────────────────────────────────────
# CME Liquidity Tool (Schalter cmeLiquiditaet):
#   - Dock-Programm „CME Liquidity Tool“ (Befehl cme-liquidity): kleines eigenes
#     Fenster (WebKit, eigenes Profil, kein Brave). Stellt beim Öffnen deine Ansicht
#     ein (cmeStart: ES, Cost To Trade, Lot Size cmeMenge, Chicago) und drückt
#     „View Chart“. Danach kannst du frei herumklicken.
#   - Schreibtisch-Widget (KDE): zeigt die Charts OHNE Webseite, als fertige Bilder.
#     Jeden Abend (cmeSammelnUm, Standard 20:00) holt der PC sie unsichtbar ab:
#     alle Produkte aus cmeProdukte, je Cost To Trade, Bid-Ask Spread, Book Depth.
#     Das Tool zeigt immer Werte bis zum Vortag (CME rechnet nachts nach), darum
#     reicht ein Abruf pro Tag. Im Widget oben Produkt und Analyse umschalten.
#     Befehl jetzt sofort holen: cme-refresh
#   - Einmal im Fenster mit dem (kostenlosen) CME-Konto anmelden, dann klappt das
#     abendliche Abholen. GNOME: Symbol oben rechts öffnet das Fenster.
# Inoffiziell, kein Produkt von CME Group.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an und Werte: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.cmeLiquiditaet or true;
  menge = e.cmeMenge or 100;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";

  # Kürzel → Anfang des Namens in der Produktliste des Tools
  produktNamen = {
    ES = "E-mini S&P 500"; NQ = "E-mini Nasdaq"; GC = "Gold"; CL = "Crude Oil";
    NG = "Natural Gas"; "6E" = "Euro FX";
    # Zinsen (US-Staatsanleihen): mehrere mögliche Namen, der erste passende gewinnt
    ZT = [ "2-Year T-Note" "2-Year U.S. Treasury Note" "2-Year" ];
    ZF = [ "5-Year T-Note" "5-Year U.S. Treasury Note" "5-Year" ];
    ZN = [ "10-Year T-Note" "10-Year U.S. Treasury Note" "10-Year" ];
    TN = [ "Ultra 10-Year" "Ultra 10" ];
    ZB = [ "U.S. Treasury Bond" "Treasury Bond" "30-Year" ];
    UB = [ "Ultra U.S. Treasury Bond" "Ultra T-Bond" "Ultra Bond" ];
  };
  produkte = e.cmeProdukte or [ "ES" "NQ" "GC" "CL" ];
  analysen = [
    { kurz = "kosten"; name = "Cost To Trade"; }
    { kurz = "spread"; name = "Bid"; }   # „Bid Ask Spread“
    { kurz = "tiefe"; name = "Book Depth"; }
  ];
  name = p: produktNamen.${p} or p;
  grund = {
    mengen = [ menge ];
    produkt = name (e.cmeStart or "ES");
    analyse = "Cost To Trade";
    zeitzone = e.cmeZeitzone or "Chicago";
  };
  vorgabe = pkgs.writeText "cme-vorgabe.js" "window.__nixosCme = ${builtins.toJSON grund};";
  sammelVorgabe = pkgs.writeText "cme-sammel-vorgabe.js" "window.__nixosCme = ${builtins.toJSON (grund // {
    auftrag = lib.concatMap (p: map (a: { produkt = name p; analyse = a.name; name = "${p}-${a.kurz}"; }) analysen) produkte;
  })};";
  skript = ../pakete/cme-liquiditaet/automatik.js;
  ablage = "\\$HOME/.local/share/nixos-config/cme"; # \$ = erst beim Aufruf einsetzen

  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  fenster = pkgs.stdenv.mkDerivation {
    pname = "cme-liquiditaet";
    version = "2";
    dontUnpack = true;
    nativeBuildInputs = with pkgs; [ wrapGAppsHook4 gobject-introspection ];
    buildInputs = with pkgs; [ gtk4 webkitgtk_6_0 glib-networking libnotify gdk-pixbuf librsvg ];
    installPhase = ''
      install -Dm755 ${../werkzeuge/cme-liquiditaet.py} $out/libexec/cme-liquiditaet
      substituteInPlace $out/libexec/cme-liquiditaet --replace-fail "#!/usr/bin/env python3" "#!${python}/bin/python3"
      mkdir -p $out/bin
      cat > $out/bin/cme-liquidity <<ENDE
      #!${pkgs.runtimeShell}
      exec $out/libexec/cme-liquiditaet --vorgabe ${vorgabe} --skript ${skript} "\$@"
      ENDE
      # Charts für das Widget holen: unsichtbar auf einem virtuellen Bildschirm
      cat > $out/bin/cme-sammeln <<ENDE
      #!${pkgs.runtimeShell}
      exec ${pkgs.xvfb-run}/bin/xvfb-run -a -s "-screen 0 2560x2200x24" \
        env GDK_BACKEND=x11 GDK_SCALE=2 $out/libexec/cme-liquiditaet --vorgabe ${sammelVorgabe} --skript ${skript} \
        --sammeln "${ablage}" "\$@"
      ENDE
      cat > $out/bin/cme-refresh <<ENDE
      #!${pkgs.runtimeShell}
      echo "CME: hole die Charts jetzt (dauert 1-3 Minuten) ..."
      exec $out/bin/cme-sammeln --immer
      ENDE
      # cme-log: alles zur Fehlersuche in Dokumente/cme-log.txt und in die Zwischenablage
      cat > $out/bin/cme-log <<ENDE
      #!${pkgs.runtimeShell}
      ziel="\$HOME/Dokumente/cme-log.txt"
      mkdir -p "\$HOME/Dokumente"
      {
        echo "== CME-Log \$(date '+%d.%m.%Y %H:%M') =="
        echo "== Dateien =="; ls -la "${ablage}" 2>&1
        echo "== stand.json =="; cat "${ablage}/stand.json" 2>&1
        echo "== letzte Läufe =="
        journalctl --user -u cme-sammeln.service -u cme-sammeln-jetzt.service -n 120 --no-pager 2>&1 | ${pkgs.gnugrep}/bin/grep -v '"status": "bild"' | cut -c1-400
        echo "== Bild-Meldungen (gekürzt) =="
        journalctl --user -u cme-sammeln.service -u cme-sammeln-jetzt.service -n 400 --no-pager 2>&1 | ${pkgs.gnugrep}/bin/grep '"status": "bild"' | tail -6 | cut -c1-600
      } > "\$ziel"
      ${pkgs.wl-clipboard}/bin/wl-copy < "\$ziel" 2>/dev/null || true
      echo "Gespeichert in \$ziel und in die Zwischenablage kopiert (Strg+V zum Einfügen)."
      ENDE
      chmod +x $out/bin/*
      ln -s cme-liquidity $out/bin/cme-liquiditaet
      install -Dm644 ${../pakete/cme-liquiditaet/ui/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-cme-liquiditaet.svg
      install -Dm644 /dev/stdin $out/share/applications/nixos-cme-liquiditaet.desktop <<'ENDE'
      [Desktop Entry]
      Type=Application
      Name=CME Liquidity Tool
      GenericName=Markttiefe / Liquidität
      Comment=Kleines eigenes Fenster, getrennt von Brave, deine Ansicht voreingestellt (inoffiziell)
      Exec=cme-liquidity
      Icon=nixos-cme-liquiditaet
      Categories=Office;Finance;
      Keywords=CME;Liquidity;Liquidität;Orderbuch;Markttiefe;Futures;
      StartupWMClass=org.nixosconfig.CmeLiquiditaet
      ENDE
    '';
    # Nur das Python-Programm in libexec bekommt die GTK/WebKit-Umgebung
    dontWrapGApps = true;
    postFixup = ''
      wrapGApp $out/libexec/cme-liquiditaet
    '';
    meta.mainProgram = "cme-liquidity";
  };

  # Schreibtisch-Widget (KDE): reines QML, zeigt die gespeicherten Bilder
  plasmoid = pkgs.runCommand "cme-liquiditaet-widget" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.cme
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/cme-liquiditaet}/metadata.json $ziel/metadata.json
    cp ${../pakete/cme-liquiditaet}/ui/*.qml $ziel/contents/ui/
    cat > $ziel/contents/ui/Produkte.qml <<'ENDE'
    import QtQuick
    QtObject {
        readonly property var liste: ${builtins.toJSON produkte}
        readonly property string start: ${builtins.toJSON (e.cmeStart or "ES")}
        readonly property string zeit: ${builtins.toJSON (e.cmeSammelnUm or "20:00")}
    }
    ENDE
    cp ${../pakete/cme-liquiditaet}/config/main.xml $ziel/contents/config/main.xml
  '';
in
lib.mkIf an {
  environment.systemPackages = [ fenster ]
    ++ lib.optional kde plasmoid
    ++ lib.optional gnome (pkgs.callPackage ../pakete/cme-liquiditaet-gnome { });

  # Jeden Abend die Charts für das Widget holen (holt verpasste Abende nach dem
  # Einschalten nach; überspringt, wenn die Werte jünger als 12 Stunden sind)
  systemd.user.services.cme-sammeln = lib.mkIf kde {
    description = "CME Liquidity Tool: Charts für das Schreibtisch-Widget holen";
    serviceConfig = { Type = "oneshot"; ExecStart = "${fenster}/bin/cme-sammeln"; TimeoutStartSec = "15min"; Nice = 10; };
  };
  # Knopf ⟳ im Widget: sofort neu holen
  systemd.user.services.cme-sammeln-jetzt = lib.mkIf kde {
    description = "CME Liquidity Tool: Charts jetzt holen";
    serviceConfig = { Type = "oneshot"; ExecStart = "${fenster}/bin/cme-sammeln --immer"; TimeoutStartSec = "15min"; };
  };
  systemd.user.timers.cme-sammeln = lib.mkIf kde {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* ${e.cmeSammelnUm or "20:00"}:00 ${e.zeitzone}";
      Persistent = true;
      OnStartupSec = "5min";
    };
  };
}
