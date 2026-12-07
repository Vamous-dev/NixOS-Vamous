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
#   Backup-PC (tradeAufnahmeOrt = "backup-pc" oder "beide"): Dieser PC sagt dem Backup-PC
#               im Heimnetz Start und Stopp, dort nimmt OBS das Bild der Elgato auf.
#               Ist der Backup-PC aus, gibt es kein Video und eine dringende Meldung
#               (mit tradeAufnahmeRueckfall = true nimmt dann dieser PC auf).
#               Anleitung: anleitung/19-trade-aufnahme-backup-pc.md
#   Empfänger (tradeAufnahmeEmpfaenger): wenn DIESER PC der Backup-PC mit der Elgato ist.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  ort = e.tradeAufnahmeOrt or "trading-pc";
  tradeTon = pkgs.writers.writePython3Bin "trade-sound" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/trade-ton.py);
  tonAn = (e.tradeAufnahme or false) && ort != "trading-pc" && (e.tradeAufnahmeTon or true);
  empfaenger = pkgs.writers.writePython3Bin "trade-aufnahme-empfaenger" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/trade-aufnahme-empfaenger.py);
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
      environment = {
        PATH = lib.mkForce "/run/wrappers/bin:/run/current-system/sw/bin";
        ORT = ort;
        RUECKFALL = if (e.tradeAufnahmeRueckfall or false) then "1" else "0";
        VORLAUF = if (e.tradeAufnahmeVorlauf or false) then "1" else "0";
      };
      serviceConfig = {
        ExecStart = "${tradeAufnahme}/bin/trade-aufnahme";
        Restart = "always";
        RestartSec = 10;
        KillSignal = "SIGINT"; # Abmelden/Neustart: laufende Aufnahme sauber beenden
        TimeoutStopSec = 60;
        LimitCORE = 0; # kscreen-doctor-Aussetzer nicht als "Dienstabsturz" melden
      };
    };
    # Rückmeldungen des Backup-PCs (nur Status, nur im Heimnetz)
    networking.firewall.allowedUDPPorts = lib.mkIf (ort != "trading-pc") [ 47812 ];
  })

  # Ton fürs Trade-Video: der Ton dieses PCs geht ZUSÄTZLICH an den Elgato-Ausgang
  # (Headset & Co. bleiben unverändert). Aus: tradeAufnahmeTon = false;
  (lib.mkIf tonAn {
    environment.systemPackages = [ tradeTon ];
    systemd.user.services.trade-ton = {
      description = "Trade-Ton: Ton zusätzlich an die Elgato schicken (für die Videos am Backup-PC)";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" "pipewire.service" ];
      path = [ pkgs.pipewire pkgs.pulseaudio pkgs.libnotify pkgs.systemd ];
      serviceConfig = {
        ExecStart = "${tradeTon}/bin/trade-sound";
        Restart = "always";
        RestartSec = 10;
        Nice = 5;
      };
    };
  })

  # Dieser PC ist der Backup-PC mit der Elgato: nimmt auf, wenn der Trading-PC es sagt
  (lib.mkIf (e.tradeAufnahmeEmpfaenger or false) {
    environment.systemPackages = [ empfaenger pkgs.v4l-utils ];
    networking.firewall.allowedUDPPorts = [ 47812 ];
    systemd.user.services.trade-aufnahme-empfaenger = {
      description = "Trade-Aufnahme-Empfänger: nimmt die Elgato auf, solange am Trading-PC ein Trade offen ist";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      path = [ pkgs.ffmpeg-full pkgs.libnotify pkgs.xdg-user-dirs ];
      serviceConfig = {
        ExecStart = "${empfaenger}/bin/trade-aufnahme-empfaenger";
        Restart = "always";
        RestartSec = 10;
        KillSignal = "SIGINT"; # laufende Aufnahme sauber beenden
        TimeoutStopSec = 60;
      };
    };
  })
]
