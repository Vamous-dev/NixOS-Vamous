# spotify-menu: Hintergrund-Spotify für das Spotify-Menü (KDE + GNOME).
# Spielt über spotify_player (schlanker Spotify-Connect-Player ohne Fenster,
# braucht Spotify Premium). Das Menü ruft diesen Befehl auf und bekommt den
# Stand als eine JSON-Zeile zurück.
#   spotify-menu status | play-pause | next | previous | shuffle | repeat
#   spotify-menu volume-up | volume-down | volume <0-100>
#   spotify-menu liked | playlist <id> | playlists | login | stop | app
# Konfiguration: SPOTIFY_MENU_CONFIG (von NixOS gesetzt), Gerätename in der Konfiguration.

cfg="${SPOTIFY_MENU_CONFIG:?}"
geraet="${SPOTIFY_MENU_DEVICE:-NixOS}"
cache="$HOME/.cache/spotify-player"
dienst="spotify-hintergrund.service"

sp() { timeout 15 spotify_player -c "$cfg" "$@"; }

angemeldet() {
  [ -s "$cache/credentials.json" ] && compgen -G "$cache/*_token.json" >/dev/null
}
laeuft() { systemctl --user is-active --quiet "$dienst"; }

# Startet den Hintergrund-Player und wartet, bis er antwortet und sich als
# Gerät angemeldet hat (dauert beim ersten Mal ein paar Sekunden).
starten() {
  angemeldet || return 1
  if ! laeuft; then
    systemctl --user start "$dienst" || return 1
    sleep 2
  fi
  for _ in $(seq 1 20); do
    if sp get key devices 2>/dev/null | jq -e --arg g "$geraet" 'any(.[]?; .name == $g)' >/dev/null; then
      return 0
    fi
    sleep 0.5
  done
  return 0
}

wiedergabe() { sp get key playback 2>/dev/null || echo null; }

# Spielt auf einem anderen Gerät (Handy, große App)? Dann hierher holen.
hierher() {
  local wo
  wo="$(wiedergabe | jq -r '.device.name // ""')"
  if [ "$wo" != "$geraet" ]; then
    sp connect --name "$geraet" >/dev/null 2>&1 || true
    sleep 1
  fi
}

status() {
  if ! angemeldet; then
    echo '{"angemeldet":false,"laeuft":false}'
    return
  fi
  if ! laeuft; then
    echo '{"angemeldet":true,"laeuft":false}'
    return
  fi
  wiedergabe | jq -c --arg g "$geraet" '{
    angemeldet: true,
    laeuft: true,
    spielt: (.is_playing // false),
    titel: (.item.name // ""),
    kuenstler: ([.item.artists[]?.name] | join(", ")),
    cover: (.item.album.images[0].url // ""),
    zufall: (.shuffle_state // false),
    wiederholen: (.repeat_state // "off"),
    lautstaerke: (.device.volume_percent // -1),
    geraet: (.device.name // ""),
    hier: ((.device.name // $g) == $g)
  }' 2>/dev/null || echo '{"angemeldet":true,"laeuft":true}'
}

# Nach einem Knopfdruck kurz warten, damit der neue Stand schon stimmt
fertig() { sleep 0.6; status; }

befehl="${1:-status}"
case "$befehl" in
  status) status ;;
  play-pause)
    starten || { status; exit 0; }
    if [ "$(wiedergabe | jq -r '.is_playing // false')" = "true" ]; then
      sp playback pause >/dev/null 2>&1 || true
    else
      hierher
      # Nichts geladen (ganz neu)? Dann die Lieblingssongs gemischt.
      sp playback play >/dev/null 2>&1 \
        || sp playback start liked --random >/dev/null 2>&1 || true
    fi
    fertig ;;
  next | previous | shuffle | repeat)
    starten && sp playback "$befehl" >/dev/null 2>&1
    fertig ;;
  volume-up) starten && sp playback volume --offset 5 >/dev/null 2>&1; fertig ;;
  volume-down) starten && sp playback volume --offset -- -5 >/dev/null 2>&1; fertig ;;
  volume)
    wert="${2:-50}"
    case "$wert" in '' | *[!0-9]*) wert=50 ;; esac
    [ "$wert" -gt 100 ] && wert=100
    starten && sp playback volume "$wert" >/dev/null 2>&1
    fertig ;;
  liked)
    starten && { hierher; sp playback start liked --random >/dev/null 2>&1; }
    sleep 1; status ;;
  playlist)
    id="${2:?Playlist-ID fehlt}"
    starten && { hierher; sp playback start context playlist --id "$id" >/dev/null 2>&1; }
    sleep 1; status ;;
  playlists)
    if ! angemeldet; then echo '[]'; exit 0; fi
    starten >/dev/null 2>&1 || true
    sp get key user-playlists 2>/dev/null | jq -c '[.[]? | {
      name,
      id: ((.id | if type == "string" then . else (.id // .uri // tostring) end) | split(":") | last)
    }] | .[:60]' 2>/dev/null || echo '[]' ;;
  login)
    # Einmalig: zwei Freigaben im Browser (Steuerung + Abspielen)
    skript="echo 'Spotify einmal anmelden: Im Browser zweimal auf Zustimmen klicken.'; echo
spotify_player -c '$cfg' authenticate && systemctl --user restart $dienst && echo && echo 'Fertig. Das Fenster kann zu.'
read -r -p 'Enter zum Schließen' _"
    if command -v konsole >/dev/null; then konsole -e bash -c "$skript" &
    elif command -v kgx >/dev/null; then kgx -- bash -c "$skript" &
    elif command -v gnome-terminal >/dev/null; then gnome-terminal -- bash -c "$skript" &
    else bash -c "$skript"; fi
    status ;;
  stop) systemctl --user stop "$dienst"; status ;;
  app) (setsid spotify >/dev/null 2>&1 &) ; status ;;
  *) echo "Unbekannt: $befehl" >&2; exit 1 ;;
esac
