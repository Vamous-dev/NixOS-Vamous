# ──────────────────────────────────────────────────────────────────────
# Kooha: kleines Aufnahme-Programm, liegt immer auf dem Schreibtisch
# (wie Papierkorb, Haftnotiz und Rechner): startet mit dem PC, alle anderen
# Fenster liegen darüber. Videos landen in Videos/ und heißen z. B.
#   7.12.26_04:35_Kooha.mp4
# Spectacle (Meta+Umschalt+R) und die Trade-Aufnahme bleiben wie sie sind.
# Schalter: kooha in einstellungen.nix.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  # Kooha nennt Videos fest "Kooha-2026-12-07-04-35-30.mp4" (kein Einstellungsfeld).
  # Fertige Aufnahmen werden umbenannt in  7.12.26_04:35_Kooha.mp4
  umbenennen = pkgs.writeShellApplication {
    name = "kooha-rename";
    runtimeInputs = with pkgs; [ coreutils findutils psmisc xdg-user-dirs ];
    text = ''
      ordner="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")"
      [[ -d "$ordner" ]] || exit 0
      jetzt="$(date +%s)"
      find "$ordner" -maxdepth 2 -type f -name 'Kooha-*' -print0 | while IFS= read -r -d "" datei; do
        name="$(basename "$datei")"
        if [[ "$name" =~ ^Kooha-([0-9]{4})-([0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})\.(.+)$ ]]; then
          # noch in Arbeit? (gerade geändert oder noch geöffnet) → später
          (( jetzt - $(stat -c %Y "$datei") < 15 )) && continue
          fuser -s "$datei" 2>/dev/null && continue
          j="''${BASH_REMATCH[1]}"; m="''${BASH_REMATCH[2]}"; t="''${BASH_REMATCH[3]}"
          neu="$((10#$t)).$((10#$m)).''${j:2:2}_''${BASH_REMATCH[4]}:''${BASH_REMATCH[5]}_Kooha"
          endung="''${BASH_REMATCH[7]}"
          ziel="$(dirname "$datei")/$neu.$endung"
          n=2
          while [[ -e "$ziel" ]]; do ziel="$(dirname "$datei")/''${neu}_$n.$endung"; n=$((n + 1)); done
          mv -n "$datei" "$ziel"
        fi
      done
    '';
  };
in
lib.mkIf (e.kooha or false) {
  environment.systemPackages = [
    pkgs.kooha
    umbenennen
    # Startet mit dem PC, damit Kooha immer auf dem Schreibtisch liegt
    (pkgs.makeAutostartItem { name = "io.github.seadve.Kooha"; package = pkgs.kooha; })
  ];

  systemd.user.services.kooha-umbenennen = {
    description = "Kooha-Aufnahmen umbenennen (Datum_Uhrzeit_Kooha)";
    serviceConfig = { Type = "oneshot"; ExecStart = "${umbenennen}/bin/kooha-rename"; };
  };
  systemd.user.timers.kooha-umbenennen = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnStartupSec = "1min"; OnUnitActiveSec = "30s"; AccuracySec = "5s"; };
  };
}
