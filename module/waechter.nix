# ──────────────────────────────────────────────────────────────────────
# PC-Wächter: kleiner Hintergrund-Dienst, der sich nur meldet, wenn etwas
# nicht stimmt. Sieht alle 20 Sekunden nach, braucht praktisch keine Leistung.
#   Hitze  (hitzeWarnung, hitzeWarnungAb): Meldung, wenn die CPU zu heiß wird,
#          mit dem Programm, das gerade am meisten rechnet.
#   Sierra (sierraWaechter): Meldung, wenn Sierra Chart beendet wurde oder
#          abgestürzt ist, nicht mehr reagiert oder keine Kursdaten mehr kommen.
#          "Reagiert nicht" und "Position war offen" brauchen die Trade-Aufnahme
#          (tradeAufnahme), weil sie die Verbindung zu Sierra Chart hält.
# Nachsehen, was der Wächter gemeldet hat:  journalctl --user -u system-waechter
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  hitze = e.hitzeWarnung or true;
  sierra = (e.sierraWaechter or true) && (e.sierraChart or true);
  waechter = pkgs.writers.writePython3Bin "system-waechter" { flakeIgnore = [ "E501" "W503" ]; }
    (builtins.readFile ../werkzeuge/system-waechter.py);
in
lib.mkIf (hitze || sierra) {
  systemd.user.services.system-waechter = {
    description = "PC-Wächter: warnt bei Hitze und bei Problemen mit Sierra Chart";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    path = with pkgs; [ libnotify procps ];
    environment = {
      HITZE = if hitze then "1" else "0";
      HITZE_AB = toString (e.hitzeWarnungAb or 92);
      SIERRA = if sierra then "1" else "0";
    };
    serviceConfig = {
      ExecStart = "${waechter}/bin/system-waechter";
      Restart = "always";
      RestartSec = 30;
      Nice = 10;
    };
  };
}
