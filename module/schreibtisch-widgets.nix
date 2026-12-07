# ──────────────────────────────────────────────────────────────────────
# Eigene Schreibtisch-Widgets (klein und sparsam, nur QtQuick):
#   Wetter   (wetterWidget)   – ohne Ortsanzeige, gut zum Streamen. Daten von
#                               Open-Meteo, ohne Konto. Den Ort tippst du einmal
#                               im Widget ein; er wird nur grob gespeichert.
#   Kalender (kalenderWidget) – zeigt die Termine aus einem Freigabe-Link (z. B.
#                               Proton Calendar) als Tag/Woche/Liste und erinnert.
#                               Nur lesen. Den Link fügst du im Widget ein, er
#                               bleibt auf diesem PC (nie im Config-Repo).
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  paket = name: quelle: pkgs.runCommand name { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.${name}
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${quelle}/metadata.json $ziel/metadata.json
    cp ${quelle}/ui/*.qml $ziel/contents/ui/
    cp ${quelle}/config/main.xml $ziel/contents/config/main.xml
  '';
  wetter = paket "wetter" ../pakete/wetter-widget;
  kalender = paket "kalender" ../pakete/kalender-widget;

  # Holt die Termine (nur lesen) und gibt sie dem Widget als JSON
  kalenderAbruf = pkgs.writers.writePython3Bin "kalender-abruf"
    { libraries = with pkgs.python3Packages; [ icalendar recurring-ical-events ]; flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/kalender-abruf.py);

  # Erinnerung als KDE-Benachrichtigung mit Ton. Titel/Text kommen als %XX-kodierter Text.
  kalenderMelden = pkgs.writeShellApplication {
    name = "kalender-melden";
    runtimeInputs = with pkgs; [ libnotify pipewire coreutils ];
    text = ''
      titel="$(printf '%b' "''${1//%/\\x}")"
      text="$(printf '%b' "''${2//%/\\x}")"
      notify-send -a "Kalender" -i view-calendar -u critical -- "$titel" "$text" || true
      ton=/run/current-system/sw/share/sounds/ocean/stereo/alarm-clock-elapsed.oga
      if [ -e "$ton" ]; then pw-play "$ton" >/dev/null 2>&1 || true; fi
    '';
  };
in
lib.mkIf kde {
  environment.systemPackages =
    lib.optional (e.wetterWidget or true) wetter
    ++ lib.optionals (e.kalenderWidget or true) [ kalender kalenderAbruf kalenderMelden ];
}
