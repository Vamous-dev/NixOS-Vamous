# ──────────────────────────────────────────────────────────────────────
# YouTube-Fenster: YouTube als eigene App im Dock (Platz von FreeTube).
#
# Warum: Seit Mitte November 2026 bricht FreeTube bei vielen Videos mit
# „[BAD_HTTP_STATUS: 403]“ ab (YouTube hat seine Wiedergabe umgebaut, bei
# FreeTube gibt es noch keinen Fix). FreeTube bleibt installiert und holt sich
# alle 3 Stunden die neueste Version. Sobald es wieder läuft: Startmenü → FreeTube.
#
# Wie: Brave im App-Modus, aber mit EIGENEM Profil (~/.local/share/youtube-fenster):
#   - kein Brave-Verlauf, keine Brave-Lesezeichen, keine Erweiterungen aus Brave
#   - Brave Shields blockt die YouTube-Werbung (darum Brave und nicht WebKit:
#     im schlanken WebKit-Fenster würde jede Werbung laufen)
#   - dein YouTube-Login bleibt gespeichert, Passwörter speichert es nicht
#   - läuft nur, solange das Fenster offen ist
# Ein zweiter Klick holt das offene Fenster nach vorn.
# HIER MUSST DU NICHTS ÄNDERN. Abschalten: youtubeFenster = false in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.youtubeFenster or true;

  # Brave setzt bei --app die Fensterklasse aus der Adresse, so gehören
  # Dock-Symbol und Fenster zusammen.
  klasse = "brave-www.youtube.com__-Default";

  starter = pkgs.writeShellApplication {
    name = "youtube-fenster";
    runtimeInputs = with pkgs; [ coreutils python3 xdg-utils ];
    text = ''
      profil="''${XDG_DATA_HOME:-$HOME/.local/share}/youtube-fenster"
      url="''${1:-https://www.youtube.com/}"
      if ! command -v brave >/dev/null; then
        exec xdg-open "$url"
      fi
      # Beim ersten Start: Passwörter und Kreditkarten nicht speichern (wie in Brave)
      if [ ! -e "$profil/.eingerichtet" ]; then
        mkdir -p "$profil/Default"
        python3 - "$profil/Default/Preferences" <<'PY'
      import json, os, sys
      datei = sys.argv[1]
      prefs = {}
      if os.path.exists(datei):
          with open(datei, encoding="utf-8") as f:
              prefs = json.load(f)
      prefs["credentials_enable_service"] = False
      prefs["credentials_enable_autosignin"] = False
      prefs.setdefault("autofill", {})["credit_card_enabled"] = False
      with open(datei + ".neu", "w", encoding="utf-8") as f:
          json.dump(prefs, f)
      os.replace(datei + ".neu", datei)
      PY
        touch "$profil/.eingerichtet"
      fi
      exec brave --user-data-dir="$profil" --no-first-run --no-default-browser-check \
        --app="$url"
    '';
  };

  symbol = pkgs.writeText "nixos-youtube.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
      <rect x="4" y="12" width="56" height="40" rx="12" fill="#E5322D"/>
      <path d="M27 23 L42 32 L27 41 Z" fill="#FFFFFF"/>
    </svg>
  '';

  eintrag = pkgs.runCommand "youtube-fenster-eintrag" { } ''
    install -Dm644 ${symbol} $out/share/icons/hicolor/scalable/apps/nixos-youtube.svg
    install -Dm644 /dev/stdin $out/share/applications/youtube.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=YouTube
    GenericName=Videos
    Comment=YouTube im eigenen Fenster, getrennt von Brave, ohne Werbung
    Exec=${starter}/bin/youtube-fenster %u
    Icon=nixos-youtube
    Categories=AudioVideo;Video;Network;
    Keywords=youtube;video;videos;freetube;
    StartupWMClass=${klasse}
    ENDE
  '';
in
lib.mkIf an {
  environment.systemPackages = [ starter eintrag ];
}
