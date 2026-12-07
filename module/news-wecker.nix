# ──────────────────────────────────────────────────────────────────────
# US-News + Wecker (Schalter newsWecker): rote US-News von Forex Factory,
# schön dargestellt, mit Wecker X Minuten vor jeder News.
#   - Mini-Programm auf dem Schreibtisch (KDE-Widget „US-News“,
#     org.nixosconfig.news): Countdown zur nächsten News, Liste der Woche,
#     Glocke je News (einzeln stumm schalten), Zahnrad = alle Einstellungen.
#   - Dasselbe neben der Uhr (klein: Symbol + „42 Min“, Klick klappt auf).
#   - Eigenes Fenster / Dock-Symbol „US-News“ (Befehl news-wecker fenster).
#   - Hintergrund-Dienst news-wecker: holt den offiziellen Wochen-Export von
#     Forex Factory alle 2 Stunden (nie öfter als alle 5 Minuten, sonst sperrt
#     Forex Factory) und klingelt rechtzeitig. Fällt der Feed aus, gilt die
#     letzte Liste und das Widget zeigt eine Warnung.
#   - Ist der gemeinsame Wecker Handy + PC (wecker-sync) eingerichtet, trägt der
#     Dienst die News dort ein und klingelt nicht selbst: es klingelt auf PC und
#     Handy, Aus auf einem Gerät schaltet beide aus.
# Einstellungen ändert man im Widget (Zahnrad); die Werte unten in
# einstellungen.nix sind nur der Start. Inoffiziell, kein Produkt von Forex Factory.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";

  vorgabe = pkgs.writeText "news-wecker-vorgabe.json" (builtins.toJSON {
    minuten = e.newsVorlaufMinuten or 10;
    waehrungen = e.newsWaehrungen or [ "USD" ];
    wichtigkeit = e.newsWichtigkeit or [ "High" ];
  });

  werkzeug = pkgs.runCommand "news-wecker" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    install -Dm644 ${../werkzeuge/news-wecker.py} $out/libexec/news-wecker.py
    makeWrapper ${pkgs.python3}/bin/python3 $out/bin/news-wecker \
      --add-flags "-I $out/libexec/news-wecker.py" \
      --set NEWS_VORGABE ${vorgabe} \
      --set NEWS_TOENE ${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo \
      --suffix PATH : ${lib.makeBinPath (with pkgs; [ libnotify pipewire procps coreutils ])}:/run/current-system/sw/bin
    install -Dm644 ${../pakete/news-widget/ui/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-news-wecker.svg
    # Dock-Symbol / Startmenü: das Widget als eigenes Fenster, nochmal klicken schließt es
    install -Dm644 /dev/stdin $out/share/applications/nixos-news-wecker.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=US-News
    GenericName=Wirtschafts-News mit Wecker
    Comment=Rote US-News von Forex Factory mit Countdown und Wecker (inoffiziell)
    Exec=news-wecker fenster
    Icon=nixos-news-wecker
    Categories=Office;Finance;
    Keywords=news;forex;factory;wecker;alarm;cpi;fomc;nfp;kalender;
    StartupWMClass=plasmawindowed
    ENDE
  '';

  plasmoid = pkgs.runCommand "news-widget" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.news
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/news-widget}/metadata.json $ziel/metadata.json
    cp ${../pakete/news-widget}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/news-widget}/config/main.xml $ziel/contents/config/main.xml
  '';
in
lib.mkIf (e.newsWecker or true) {
  environment.systemPackages = [ werkzeug ] ++ lib.optional kde plasmoid;
  # Benutzer-Dienste laufen auch, wenn gerade niemand angemeldet ist
  users.users.${e.benutzername}.linger = true;

  # Läuft dauerhaft, braucht kaum etwas (wacht alle 15 Sekunden kurz auf)
  systemd.user.services.news-wecker = {
    description = "US-News: Forex-Factory-Liste holen und rechtzeitig klingeln";
    wantedBy = [ "default.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      # Alte Einzel-Wecker der früheren Fassung entfernen (sonst klingelt es doppelt)
      ExecStartPre = "-${pkgs.systemd}/bin/systemctl --user stop news-*.timer";
      ExecStart = "${werkzeug}/bin/news-wecker wache";
      Restart = "always";
      RestartSec = 30;
      Nice = 10;
      MemoryMax = "100M";
    };
  };
}
