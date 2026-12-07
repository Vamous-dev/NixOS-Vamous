# ──────────────────────────────────────────────────────────────────────
# Nachtlicht (Blaulichtfilter) und Wecker (z.B. "NY-Opening").
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  zweistellig = n: lib.fixedWidthNumber 2 n;

  weckerSkript = pkgs.writeShellApplication {
    name = "wecker-klingeln";
    runtimeInputs = with pkgs; [ libnotify pipewire coreutils ];
    text = ''
      text="$1"
      # Wecker auf PC + Handy (weckerSync): dort klingeln beide, Aus gilt für beide
      if [ -x /run/current-system/sw/bin/wecker-sync ] && /run/current-system/sw/bin/wecker-sync status; then
        exec /run/current-system/sw/bin/wecker-sync jetzt "$text"
      fi
      ton="${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
      # Meldung bleibt stehen, bis du sie wegklickst
      notify-send -u critical -a "Wecker" -i alarm-symbolic "⏰ $text" "Es ist Zeit: $text" &
      # Laut, dreimal hintereinander
      for _ in 1 2 3; do
        pw-play --volume 1.0 "$ton" || true
      done
    '';
  };

  name = i: "wecker-${toString i}";
in
{
  # ── Nachtlicht ──
  # KDE: Grundeinstellung für alle Benutzer (in den Systemeinstellungen änderbar).
  # Abends warmes Licht (3400 K statt 6500 K tagsüber), sanfter Übergang über eine Stunde.
  environment.etc."xdg/kwinrc" = lib.mkIf (e.nachtlicht && e.desktop == "kde") {
    text = ''
      [NightColor]
      Active=true
      Mode=Times
      EveningBeginFixed=${zweistellig e.nachtlichtAb}00
      MorningBeginFixed=${zweistellig e.nachtlichtBis}00
      TransitionTime=60
      DayTemperature=6500
      NightTemperature=3400
    '';
  };
  # GNOME
  programs.dconf.profiles.user.databases = lib.mkIf (e.nachtlicht && e.desktop == "gnome") [
    {
      settings."org/gnome/settings-daemon/plugins/color" = {
        night-light-enabled = true;
        night-light-schedule-automatic = false;
        night-light-schedule-from = 1.0 * e.nachtlichtAb;
        night-light-schedule-to = 1.0 * e.nachtlichtBis;
        night-light-temperature = lib.gvariant.mkUint32 3500;
      };
    }
  ];

  # ── Wecker (Mo–Fr) ──
  systemd.user.services = lib.listToAttrs (lib.imap1 (i: w: lib.nameValuePair (name i) {
    description = "Wecker: ${w.text}";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${weckerSkript}/bin/wecker-klingeln ${lib.escapeShellArg w.text}";
    };
  }) e.wecker);

  systemd.user.timers = lib.listToAttrs (lib.imap1 (i: w: lib.nameValuePair (name i) {
    description = "Wecker: ${w.text}";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Mon..Fri ${w.zeit} ${w.zeitzone}";
      AccuracySec = "1s";
    };
  }) e.wecker);

  environment.systemPackages = lib.optional (e.wecker != [ ] || e.newsWecker) weckerSkript;
}
