# ──────────────────────────────────────────────────────────────────────
# Bildschirm aufnehmen
#   Von Hand:   Spectacle (in KDE eingebaut). Meta+Umschalt+R = Bereich,
#               Meta+Alt+R = ganzer Bildschirm. Nochmal drücken = Stopp.
#               Speichert in Videos als  5.12.26_16:04_Aufnahme.mp4
#   Automatisch (tradeAufnahme): Sobald in Sierra Chart eine Position offen ist,
#               läuft eine unsichtbare Aufnahme des Hauptmonitors. Bei "flat" stoppt
#               sie und heißt  5.12.26_16:04_Trade-1.mp4  (Videos/Trades).
#               Jeder Trade landet auch in Videos/Trades/trades.jsonl (Tab "Trades").
#               Sierra Chart muss dafür einmal eingestellt werden: anleitung/06.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  tradeAufnahme = pkgs.writers.writePython3Bin "trade-aufnahme" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/trade-aufnahme.py);

  spectacleVorlage = pkgs.writeShellScript "spectacle-vorlage" ''
    export PATH=${lib.makeBinPath [ pkgs.kdePackages.kconfig pkgs.xdg-user-dirs pkgs.coreutils ]}
    vid="$(xdg-user-dir VIDEOS 2>/dev/null || true)"
    [ -n "$vid" ] && [ "$vid" != "$HOME" ] || vid="$HOME/Videos"
    mkdir -p "$vid"
    # Nur setzen, wenn du es noch nie selbst geändert hast
    if [ -z "$(kreadconfig6 --file spectaclerc --group VideoSave --key videoFilenameTemplate)" ]; then
      kwriteconfig6 --file spectaclerc --group VideoSave --key videoFilenameTemplate "<d>.<M>.<yy>_<HH>:<mm>_Aufnahme"
      kwriteconfig6 --file spectaclerc --group VideoSave --key videoSaveLocation "file://$vid/"
    fi
  '';
in
lib.mkMerge [
  (lib.mkIf (kde && e.bildschirmvideo) {
    environment.systemPackages = [ pkgs.kdePackages.spectacle ];
    systemd.user.services.spectacle-vorlage = {
      description = "Spectacle: Videos in Videos/ mit Datum_Uhrzeit speichern";
      wantedBy = [ "default.target" ];
      serviceConfig = { Type = "oneshot"; ExecStart = spectacleVorlage; };
    };
  })

  (lib.mkIf (e.tradeAufnahme or false) {
    # Aufnahme ohne Nachfrage-Fenster (braucht dieses Rechte-Programm)
    programs.gpu-screen-recorder.enable = true;
    environment.systemPackages = [ tradeAufnahme pkgs.libnotify ];

    systemd.user.services.trade-aufnahme = {
      description = "Trade-Aufnahme: nimmt auf, solange in Sierra Chart eine Position offen ist";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      environment.PATH = lib.mkForce "/run/wrappers/bin:/run/current-system/sw/bin";
      serviceConfig = {
        ExecStart = "${tradeAufnahme}/bin/trade-aufnahme";
        Restart = "always";
        RestartSec = 10;
        KillSignal = "SIGINT"; # Abmelden/Neustart: laufende Aufnahme sauber beenden
        TimeoutStopSec = 60;
        LimitCORE = 0; # kscreen-doctor-Aussetzer nicht als "Dienstabsturz" melden
      };
    };
  })
]
