# ──────────────────────────────────────────────────────────────────────
# Diktieren per Taste (Handy, läuft komplett auf deinem PC, nichts geht ins Internet).
# Meta+H drücken → sprechen → Meta+H nochmal → der Text steht im Fenster,
# in dem der Cursor blinkt. Deutsch und Englisch erkennt es von selbst.
# Befehl: dictate (alt: diktieren). Läuft Handy noch nicht, startet der Befehl es
# unsichtbar (Symbol im Systembereich) und schaltet dann das Diktat ein.
# Beim allerersten Mal öffnet sich Handy einmal: Modell „Parakeet V3“ wählen
# (≈ 0,5 GB, Deutsch + Englisch, schnell ohne Grafikkarte). Danach nie wieder.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: handy in einstellungen.nix.
# Anleitung: anleitung/08-programme.md ("Diktieren")
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;

  # Startwerte für Handy, nur wenn es noch nie lief. Fehlende Felder füllt Handy selbst.
  # paste_method ctrl_v: Text über die Zwischenablage einfügen (geht in fast allen Programmen).
  startwerte = pkgs.writeText "handy-startwerte.json" (builtins.toJSON {
    settings = {
      selected_language = "auto";
      paste_method = "ctrl_v";
      typing_tool = "auto";
      # unsichtbar starten macht der Befehl selbst (--start-hidden), so bleibt das
      # Einrichtungsfenster beim ersten Mal sichtbar
      start_hidden = false;
      autostart_enabled = false;
      overlay_position = "none";
    };
  });

  dictate = pkgs.writeShellApplication {
    name = "dictate";
    runtimeInputs = with pkgs; [ handy coreutils procps jq libnotify ];
    text = ''
      ordner="''${XDG_DATA_HOME:-$HOME/.local/share}/com.pais.handy"
      datei="$ordner/settings_store.json"

      laeuft() { pgrep -u "$(id -u)" -x '\.handy-wrapped|handy' >/dev/null 2>&1; }

      modell_da() { jq -e '(.settings.selected_model // "") != ""' "$datei" >/dev/null 2>&1; }
      einrichten() {
        notify-send -a Diktieren -i audio-input-microphone -t 20000 "Diktieren einmal einrichten" \
          "Im Handy-Fenster das Modell Parakeet V3 wählen und laden (≈ 0,5 GB). Danach geht Meta+H sofort." || true
        setsid -f handy >/dev/null 2>&1 < /dev/null
        exit 0
      }

      if ! laeuft; then
        mkdir -p "$ordner"
        if [ ! -s "$datei" ]; then
          install -m 644 ${startwerte} "$datei"
        else
          # Handy lief schon mal: kein eigener Autostart, Fenster nicht dauerhaft verstecken
          tmp="$(mktemp)"
          if jq '.settings.start_hidden = false | .settings.autostart_enabled = false' "$datei" > "$tmp"; then
            cat "$tmp" > "$datei"
          fi
          rm -f "$tmp"
        fi
        # Ohne Modell: Einrichtungsfenster zeigen (einmalig)
        modell_da || einrichten
        setsid -f handy --start-hidden >/dev/null 2>&1 < /dev/null
        # warten, bis Handy bereit ist (max. 10 Sekunden)
        for _ in $(seq 1 20); do
          sleep 0.5
          if laeuft; then
            sleep 1.5
            break
          fi
        done
      elif ! modell_da; then
        # läuft, aber noch kein Modell gewählt: Fenster nach vorn holen
        einrichten
      fi
      exec handy --toggle-transcription
    '';
  };
in
lib.mkIf e.handy {
  environment.systemPackages = [ dictate ];

  # Handy fügt den Text mit „dotool“ ein. dotool braucht Zugriff auf /dev/uinput
  # (virtuelle Tastatur). Die Gruppe richtet hardware.uinput ein (module/hardware.nix).
  hardware.uinput.enable = true;
  users.users.${e.benutzername}.extraGroups = [ "uinput" ];
}
