# ──────────────────────────────────────────────────────────────────────
# Spotify ohne Fenster (spotifyMenue): das grüne Spotify-Menü neben der Uhr
# steuert alles selbst: Play/Pause, Weiter/Zurück, Lauter/Leiser, Zufall,
# Wiederholen, Lieblingssongs und deine Playlists.
# Abgespielt wird von "spotify_player" im Hintergrund: ein kleiner offizieller
# Spotify-Connect-Player (librespot) ohne Fenster, ca. 30–60 MB Arbeitsspeicher
# statt 300–500 MB der großen App. Braucht Spotify Premium.
# Er startet erst beim ersten Play im Menü und erscheint als Gerät „NixOS“ in
# Spotify (Handy, große App), du kannst also auch vom Handy aus hierher spielen.
# Einmalig anmelden: im Menü „Einmal anmelden“ oder Befehl spotify-login.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: spotifyMenue in einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  geraet = "NixOS";

  # Eigene Einstellungen für spotify_player (nur lesen, aus dem Nix-Store)
  konfig = pkgs.writeTextDir "app.toml" ''
    client_port = 8091
    enable_notify = false
    enable_media_control = true
    [device]
    name = "${geraet}"
    device_type = "computer"
    volume = 60
    bitrate = 320
    audio_cache = false
    normalization = true
  '';

  menue = pkgs.writeShellApplication {
    name = "spotify-menu";
    runtimeInputs = with pkgs; [ spotify-player jq coreutils systemd util-linux ];
    excludeShellChecks = [ "SC2016" ];
    text = ''
      export SPOTIFY_MENU_CONFIG=${konfig}
      export SPOTIFY_MENU_DEVICE=${lib.escapeShellArg geraet}
    '' + builtins.readFile ../werkzeuge/spotify-menu.sh;
  };

  anmelden = pkgs.writeShellScriptBin "spotify-login" ''
    echo "Spotify einmal anmelden: Im Browser zweimal auf Zustimmen klicken."
    ${pkgs.spotify-player}/bin/spotify_player -c ${konfig} authenticate \
      && systemctl --user restart spotify-hintergrund.service \
      && echo "Fertig. Das Spotify-Menü neben der Uhr spielt jetzt ohne Fenster."
  '';
in
lib.mkIf (e.spotifyMenue or true) {
  environment.systemPackages = [ menue anmelden ];

  # Der Hintergrund-Player. Startet erst, wenn du im Menü auf Play drückst.
  systemd.user.services.spotify-hintergrund = {
    description = "Spotify im Hintergrund für das Spotify-Menü (spotify_player)";
    unitConfig.ConditionPathExists = "%h/.cache/spotify-player/credentials.json";
    serviceConfig = {
      Type = "forking";
      ExecStart = "${pkgs.spotify-player}/bin/spotify_player -c ${konfig} -d";
      Restart = "on-failure";
      RestartSec = 10;
    };
  };
}
