# ──────────────────────────────────────────────────────────────────────
# PC-Wächter: kleiner Hintergrund-Dienst, der sich nur meldet, wenn etwas
# nicht stimmt. Sieht alle 20 Sekunden nach, braucht praktisch keine Leistung.
#   Hitze  (hitzeWarnung, hitzeWarnungAb): Meldung, wenn die CPU zu heiß wird,
#          mit dem Programm, das gerade am meisten rechnet.
#   Sierra (sierraWaechter): Meldung, wenn Sierra Chart beendet wurde oder
#          abgestürzt ist, nicht mehr reagiert oder keine Kursdaten mehr kommen.
#          "Reagiert nicht" und "Position war offen" brauchen die Trade-Aufnahme
#          (tradeAufnahme), weil sie die Verbindung zu Sierra Chart hält.
# Hitze-Bericht: Klick auf die Hitze-Meldung, oder im Terminal  heat-report
#   (auch: hitze-bericht). Kurzer Bericht ohne Persönliches (Temperatur-Verlauf,
#   größte CPU-Verbraucher, Drosselung, Lüfter, Update ja/nein) → Zwischenablage
#   und Dokumente/Berichte/ (Datum im Namen), einfach bei Claude einfügen.
# Temperatur-Kurve (temperaturWidget): der Wächter schreibt alle 5 Sekunden
#   Temperatur + CPU-Last der letzten 10 Minuten in eine winzige Datei im
#   Arbeitsspeicher. Daraus zeichnen das Schreibtisch-Widget, die GNOME-Leiste
#   und  heat-watch  (Wave-Knopf "Hitze") ihre Kurve. Gemessen wird nur einmal.
# Hitze-Woche (hitzeAufzeichnung): aus derselben Messung je Minute eine Zeile
#   (Temperatur, P-/E-Kerne, Drosselung, Verursacher, lief Update/Sierra/Android/
#   Web-Widgets) in ~/.local/state/nixos-config/hitze-woche/, 14 Tage aufgehoben,
#   etwa 1,5 MB pro Woche. Wochenbericht jeden Sonntag ab 18 Uhr von selbst nach
#   Dokumente/Berichte/ (alte bleiben), jederzeit:  heat-week  (auch hitze-woche).
# Nachsehen, was der Wächter gemeldet hat:  journalctl --user -u system-waechter
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  hitze = e.hitzeWarnung or true;
  sierra = (e.sierraWaechter or true) && (e.sierraChart or true);
  temperatur = (e.temperaturWidget or true) || (e.leistungWidget or true);
  woche = e.hitzeAufzeichnung or true;
  waechter = pkgs.writers.writePython3Bin "system-waechter" { flakeIgnore = [ "E501" "W503" ]; }
    (builtins.readFile ../werkzeuge/system-waechter.py);
  werkzeuge = with pkgs; [ libnotify procps wl-clipboard ];
  bericht = name: pkgs.writeShellScriptBin name ''
    export PATH=${lib.makeBinPath werkzeuge}:$PATH:/run/current-system/sw/bin
    export HITZE_AB=${toString (e.hitzeWarnungAb or 92)}
    exec ${waechter}/bin/system-waechter --bericht "$@"
  '';
  # Wochenbericht aus der Langzeit-Aufzeichnung
  wochenBericht = name: pkgs.writeShellScriptBin name ''
    export PATH=${lib.makeBinPath werkzeuge}:$PATH:/run/current-system/sw/bin
    export HITZE_AB=${toString (e.hitzeWarnungAb or 92)}
    exec ${waechter}/bin/system-waechter --woche "$@"
  '';
  # Temperatur-Kurve im Terminal (Wave-Knopf "Hitze")
  kurve = name: pkgs.writeShellScriptBin name ''
    export HITZE_AB=${toString (e.hitzeWarnungAb or 92)}
    exec ${waechter}/bin/system-waechter --live "$@"
  '';
in
lib.mkIf (hitze || sierra || temperatur || woche) {
  environment.systemPackages = lib.optionals (hitze || temperatur) [ (bericht "heat-report") (bericht "hitze-bericht") ]
    ++ lib.optionals temperatur [ (kurve "heat-watch") (kurve "hitze-kurve") ]
    ++ lib.optionals woche [ (wochenBericht "heat-week") (wochenBericht "hitze-woche") ];

  # Watt-Anzeige im Leistungs-Widget: die CPU-Energie darf nur root lesen (Schutz vor
  # Messangriffen). Dieser kleine Dienst schreibt nur ein 5-Sekunden-Mittel nach /run/pc-watt.
  systemd.services.pc-watt = lib.mkIf (e.leistungWidget or true) {
    description = "CPU-Leistung in Watt für das Leistungs-Widget (5-Sekunden-Mittel)";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${waechter}/bin/system-waechter --watt-dienst";
      Restart = "always";
      RestartSec = 30;
      Nice = 10;
      ProtectSystem = "strict";
      ReadWritePaths = [ "/run" ];
      ProtectHome = true;
      PrivateNetwork = true;
      NoNewPrivileges = true;
    };
  };

  systemd.user.services.system-waechter = {
    description = "PC-Wächter: warnt bei Hitze und bei Problemen mit Sierra Chart";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    path = werkzeuge ++ [ "/run/current-system/sw" ]; # powerprofilesctl, falls vorhanden
    environment = {
      HITZE = if hitze then "1" else "0";
      HITZE_AB = toString (e.hitzeWarnungAb or 92);
      SIERRA = if sierra then "1" else "0";
      TEMPERATUR = if temperatur then "1" else "0";
      AUFZEICHNUNG = if woche then "1" else "0";
    };
    serviceConfig = {
      ExecStart = "${waechter}/bin/system-waechter";
      Restart = "always";
      RestartSec = 30;
      Nice = 10;
    };
  };
}
