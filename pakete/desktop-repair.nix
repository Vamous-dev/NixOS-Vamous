# Arbeitsfläche (plasmashell) sicher neu starten und notfalls reparieren.
# Wird von dock-reset, leiste-aufraeumen und widgets-reload benutzt, damit nie zwei
# Neustarts gleichzeitig laufen, und ist als Befehl "desktop-repair" für dich da:
# holt eine verschwundene Leiste/Arbeitsfläche zurück.
{ pkgs }:
pkgs.writeShellApplication {
  name = "desktop-repair";
  runtimeInputs = with pkgs; [ coreutils gnugrep procps util-linux systemd kdePackages.qttools ];
  text = ''
    # Gemeinsamer Pfad für Webseiten-Widgets (siehe module/plasma-webengine.nix)
    qmlpfad="${pkgs.kdePackages.qtwebengine}/lib/qt-6/qml"
    datei="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
    sicherungen="$HOME/.local/state/nixos-config/appletsrc-sicherung"
    muster='(^|/)\.?plasmashell(-wrapped)?( |$)'
    me="$(id -u)"

    laeuft() { pgrep -u "$me" -f "$muster" >/dev/null 2>&1; }
    erreichbar() { qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; }
    leisten() {
      qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print("LEISTEN=" + panels().length)' 2>/dev/null \
        | grep -o 'LEISTEN=[0-9]*' | cut -d= -f2 || true
    }

    sichern() {
      [ -s "$datei" ] || return 0
      mkdir -p "$sicherungen"
      cp -p "$datei" "$sicherungen/appletsrc-$(date +%Y%m%d-%H%M%S)"
      # nur die letzten 15 behalten
      find "$sicherungen" -maxdepth 1 -name 'appletsrc-*' -printf '%T@ %p\n' | sort -rn | tail -n +16 | cut -d' ' -f2- | xargs -r rm -f
    }
    # neueste Sicherung, in der eine Leiste steht
    beste_sicherung() {
      local f
      for f in $(find "$sicherungen" -maxdepth 1 -name 'appletsrc-*' -printf '%T@ %p\n' 2>/dev/null | sort -rn | cut -d' ' -f2-); do
        if grep -q '^plugin=org.kde.panel$' "$f" && grep -q '^plugin=org.kde.plasma.icontasks$\|^plugin=org.kde.plasma.taskmanager$' "$f"; then
          echo "$f"; return 0
        fi
      done
      return 1
    }

    stoppen() {
      local i
      systemctl --user stop plasma-plasmashell.service >/dev/null 2>&1 || true
      for i in $(seq 1 24); do
        laeuft || return 0
        [ "$i" = 8 ] && pkill -u "$me" -f "$muster" 2>/dev/null
        [ "$i" = 18 ] && pkill -9 -u "$me" -f "$muster" 2>/dev/null
        sleep 0.5
      done
      true
    }

    # Startet über systemd (bleibt bestehen, egal wer den Befehl aufgerufen hat)
    starten() {
      local i
      for _ in 1 2; do
        systemctl --user reset-failed plasma-plasmashell.service >/dev/null 2>&1 || true
        systemctl --user start plasma-plasmashell.service >/dev/null 2>&1 || true
        for i in $(seq 1 30); do erreichbar && return 0; sleep 1; done
      done
      # Notlösung: eigener systemd-Dienst, damit die Arbeitsfläche nicht mit dem
      # aufrufenden Dienst beendet wird
      systemctl --user stop nixos-plasmashell-notfall.service >/dev/null 2>&1 || true
      systemctl --user reset-failed nixos-plasmashell-notfall.service >/dev/null 2>&1 || true
      systemd-run --user --quiet --unit=nixos-plasmashell-notfall \
        --setenv=NIXPKGS_QT6_QML_IMPORT_PATH="$qmlpfad" plasmashell >/dev/null 2>&1 || true
      for i in $(seq 1 30); do erreichbar && return 0; sleep 1; done
      return 1
    }

    # läuft und hat eine Leiste?
    gesund() {
      local n
      erreichbar || return 1
      sleep 2
      n="$(leisten)"
      # keine Antwort = nicht prüfbar, dann nicht eingreifen
      [ -z "$n" ] || [ "$n" -gt 0 ]
    }

    zurueckspielen() {
      local s="$1"
      echo "↺ Stelle die Leiste aus der Sicherung $(basename "$s") wieder her ..."
      stoppen
      cp -p "$datei" "$datei.kaputt-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
      cp -p "$s" "$datei"
      starten
    }

    case "''${1:-}" in
      --restart)
        # desktop-repair --restart [Befehl ...]: Neustart, dazwischen optional die
        # Datei bearbeiten. Vorher Sicherung, danach Prüfung, sonst Sicherung zurück.
        shift
        exec 9>"''${XDG_RUNTIME_DIR:-/tmp}/nixos-arbeitsflaeche.lock"
        flock -w 120 9 || true
        sichern
        vorher="$(find "$sicherungen" -maxdepth 1 -name 'appletsrc-*' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -n 1 | cut -d' ' -f2-)"
        stoppen
        if [ "$#" -gt 0 ]; then "$@" || true; fi
        if starten && gesund; then exit 0; fi
        if [ "$#" -gt 0 ] && [ -n "$vorher" ]; then
          zurueckspielen "$vorher"
          if gesund; then echo "⚠️  Änderung an der Leiste zurückgenommen (Sicherung wiederhergestellt)."; exit 1; fi
        fi
        echo "⚠️  Arbeitsfläche startet nicht. Bitte ausführen: desktop-repair"
        exit 1 ;;
      "" | --repair)
        exec 9>"''${XDG_RUNTIME_DIR:-/tmp}/nixos-arbeitsflaeche.lock"
        flock -w 120 9 || true
        echo "▶ Prüfe die Arbeitsfläche ..."
        if laeuft && gesund; then
          echo "✅ Arbeitsfläche läuft und hat eine Leiste. Nichts zu tun."
          exit 0
        fi
        if ! laeuft || ! erreichbar; then
          echo "↻ Starte die Arbeitsfläche ..."
          stoppen
          starten || true
          if gesund; then echo "✅ Arbeitsfläche ist wieder da."; exit 0; fi
        fi
        if s="$(beste_sicherung)"; then
          zurueckspielen "$s"
          if gesund; then echo "✅ Leiste aus der Sicherung wiederhergestellt."; exit 0; fi
        fi
        echo "↺ Keine brauchbare Sicherung: Plasma legt eine Standard-Leiste an, dann ordnet dock-reset sie neu ..."
        stoppen
        [ -e "$datei" ] && mv "$datei" "$datei.kaputt-$(date +%Y%m%d-%H%M%S)"
        starten || true
        if erreichbar; then
          exec 9>&-
          command -v dock-reset >/dev/null 2>&1 && dock-reset || true
          echo "✅ Arbeitsfläche neu aufgebaut. Deine alte Datei liegt als $(basename "$datei").kaputt-* daneben."
          exit 0
        fi
        echo "❌ Arbeitsfläche startet nicht. Bitte ab- und wieder anmelden und dann: system-log"
        exit 1 ;;
      *)
        echo "desktop-repair            Arbeitsfläche/Leiste zurückholen"
        echo "desktop-repair --restart  (intern) sicher neu starten"
        exit 2 ;;
    esac
  '';
}
