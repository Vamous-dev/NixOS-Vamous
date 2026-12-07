# screen-record: Bildschirmaufnahme für das Aufnahme-Menü neben der Uhr (KDE und GNOME).
# Nimmt mit gpu-screen-recorder auf (Grafikkarte kodiert, braucht kaum Prozessor).
#
#   screen-record start screen [audio] [mic] [5min]   ganzer Hauptbildschirm
#   screen-record start pick   [audio] [mic] [5min]   Bereich/Fenster/Bildschirm im System-Dialog wählen
#   screen-record stop                                Aufnahme beenden (Video wird gespeichert)
#   screen-record status                              JSON für das Menü
#   screen-record open-last | open-folder             letzte Aufnahme / Ordner öffnen
#
# Videos: ~/Videos/7.12.26_04:35_Aufnahme.mp4 (gleiches Schema wie Spectacle).
# Die Trade-Aufnahme (Sierra Chart) läuft davon getrennt weiter.

# gpu-screen-recorder vom System (mit dem Rechte-Helfer für Aufnahmen ohne Nachfrage)
export PATH="/run/wrappers/bin:/run/current-system/sw/bin:$PATH"

zustand="${XDG_RUNTIME_DIR:-/tmp}/screen-record"
mkdir -p "$zustand"
pidDatei="$zustand/pid"
dateiDatei="$zustand/datei"
startDatei="$zustand/start"
letzteDatei="${XDG_STATE_HOME:-$HOME/.local/state}/nixos-config/screen-record-letzte"
mkdir -p "$(dirname "$letzteDatei")"

videos="$(xdg-user-dir VIDEOS 2>/dev/null || true)"
[ -n "$videos" ] && [ "$videos" != "$HOME" ] || videos="$HOME/Videos"

laeuft() {
  [ -s "$pidDatei" ] && kill -0 "$(cat "$pidDatei")" 2>/dev/null
}

json_text() { # "…" mit Escapes
  local s="${1//\\/\\\\}"; s="${s//\"/\\\"}"; printf '"%s"' "$s"
}

hauptmonitor() {
  # KDE: Hauptmonitor laut kscreen-doctor, sonst der erste, den gpu-screen-recorder kennt
  if command -v kscreen-doctor >/dev/null && [ "${XDG_CURRENT_DESKTOP:-}" = KDE ]; then
    local m
    m="$(kscreen-doctor -j 2>/dev/null | jq -r '[.outputs[] | select(.enabled and .connected)] | (map(select(.priority == 1)) + .)[0].name // empty' 2>/dev/null || true)"
    [ -n "$m" ] && { echo "$m"; return; }
  fi
  local erster
  erster="$(gpu-screen-recorder --list-monitors 2>/dev/null | head -n 1 | cut -d'|' -f1)"
  echo "${erster:-screen}"
}

case "${1:-status}" in
  start)
    if laeuft; then echo "läuft schon"; exit 0; fi
    art="${2:-screen}"; shift; [ $# -gt 0 ] && shift
    ton=(); limit=0
    for o in "$@"; do
      case "$o" in
        audio) ton+=(-a default_output) ;;
        mic) ton+=(-a default_input) ;;
        5min) limit=300 ;;
      esac
    done
    # PC-Ton und Mikro zusammen in eine Spur
    if [ "${#ton[@]}" -eq 4 ]; then ton=(-a "default_output|default_input"); fi
    mkdir -p "$videos"
    name="$(date +%-d.%-m.%y_%H:%M)_Aufnahme"
    datei="$videos/$name.mp4"; n=2
    while [ -e "$datei" ]; do datei="$videos/${name}_$n.mp4"; n=$((n + 1)); done
    if [ "$art" = pick ]; then
      quelle=(-w portal -restore-portal-session yes)
    else
      quelle=(-w "$(hauptmonitor)")
    fi
    log="$zustand/log"
    setsid gpu-screen-recorder "${quelle[@]}" -f 60 -q high -c mp4 "${ton[@]}" -o "$datei" >"$log" 2>&1 < /dev/null &
    echo $! > "$pidDatei"
    echo "$datei" > "$dateiDatei"
    date +%s > "$startDatei"
    if [ "$limit" -gt 0 ]; then
      # nach 5 Minuten von selbst stoppen
      (sleep "$limit"; [ "$(cat "$pidDatei" 2>/dev/null)" = "$(cat "$pidDatei.limit" 2>/dev/null)" ] && "$0" stop) >/dev/null 2>&1 &
      cp "$pidDatei" "$pidDatei.limit"
    fi
    sleep 1
    if ! laeuft; then
      rm -f "$pidDatei"
      notify-send -a Aufnahme -i media-record "Aufnahme ging nicht" "$(tail -n 3 "$log")" || true
      exit 1
    fi
    ;;
  stop)
    if laeuft; then
      pid="$(cat "$pidDatei")"
      kill -INT "$pid" 2>/dev/null || true
      for _ in $(seq 1 100); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
      datei="$(cat "$dateiDatei" 2>/dev/null || true)"
      rm -f "$pidDatei" "$pidDatei.limit"
      if [ -s "$datei" ]; then
        echo "$datei" > "$letzteDatei"
        notify-send -a Aufnahme -i video-x-generic "Aufnahme gespeichert" "$(basename "$datei")" || true
      fi
    fi
    ;;
  status)
    if laeuft; then
      seit=$(( $(date +%s) - $(cat "$startDatei" 2>/dev/null || date +%s) ))
      printf '{"laeuft":true,"sekunden":%d,"datei":%s,"letzte":%s}\n' "$seit" \
        "$(json_text "$(cat "$dateiDatei" 2>/dev/null)")" "$(json_text "$(cat "$letzteDatei" 2>/dev/null)")"
    else
      printf '{"laeuft":false,"sekunden":0,"datei":"","letzte":%s}\n' "$(json_text "$(cat "$letzteDatei" 2>/dev/null)")"
    fi
    ;;
  open-last)
    letzte="$(cat "$letzteDatei" 2>/dev/null || true)"
    if [ -n "$letzte" ] && [ -e "$letzte" ]; then xdg-open "$letzte" >/dev/null 2>&1 &
    else xdg-open "$videos" >/dev/null 2>&1 & fi
    ;;
  open-folder)
    xdg-open "$videos" >/dev/null 2>&1 &
    ;;
  *)
    echo "Benutzung: screen-record start screen|pick [audio] [mic] [5min] | stop | status | open-last | open-folder"
    exit 1
    ;;
esac
