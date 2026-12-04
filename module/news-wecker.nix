# ──────────────────────────────────────────────────────────────────────
# News-Wecker: Alarm X Minuten vor wichtigen Wirtschaftsdaten
# (ForexFactory-Kalender, öffentlicher Wochen-Feed).
# Holt den Kalender beim Anmelden und alle 4 Stunden, plant für jedes
# passende Event einen Einmal-Alarm. Fällt der Feed aus, kommt eine
# Warnung und die letzte gespeicherte Liste wird benutzt.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  skript = pkgs.writers.writePython3Bin "news-wecker" { flakeIgnore = [ "E501" ]; } ''
    import hashlib
    import json
    import os
    import subprocess
    import urllib.request
    from datetime import datetime, timedelta, timezone

    FEED = "https://nfs.faireconomy.media/ff_calendar_thisweek.json"
    VORLAUF = ${toString e.newsVorlaufMinuten}
    WAEHRUNGEN = json.loads(r"""${builtins.toJSON e.newsWaehrungen}""")
    WICHTIG = json.loads(r"""${builtins.toJSON e.newsWichtigkeit}""")
    CACHE = os.path.expanduser("~/.cache/news-wecker.json")


    def melden(titel, text):
        subprocess.run(["notify-send", "-a", "News-Wecker", titel, text], check=False)


    def laden():
        try:
            req = urllib.request.Request(FEED, headers={"User-Agent": "news-wecker"})
            with urllib.request.urlopen(req, timeout=30) as r:
                daten = json.load(r)
            os.makedirs(os.path.dirname(CACHE), exist_ok=True)
            with open(CACHE, "w") as f:
                json.dump(daten, f)
            return daten
        except Exception as fehler:
            melden("⚠ News-Wecker", f"Kalender nicht erreichbar ({fehler}). Ich nutze die letzte Liste.")
            try:
                with open(CACHE) as f:
                    return json.load(f)
            except Exception:
                return []


    def main():
        jetzt = datetime.now(timezone.utc)
        geplant = 0
        for ev in laden():
            if ev.get("country") not in WAEHRUNGEN or ev.get("impact") not in WICHTIG:
                continue
            try:
                zeit = datetime.fromisoformat(ev["date"])
            except Exception:
                continue
            alarm = zeit - timedelta(minutes=VORLAUF)
            if alarm <= jetzt:
                continue
            lokal = zeit.astimezone().strftime("%H:%M")
            text = f"{ev.get('country')} {ev.get('title', 'News')} um {lokal} (in {VORLAUF} Min.)"
            name = "news-" + hashlib.sha1((ev["date"] + ev.get("title", "")).encode()).hexdigest()[:12]
            wann = alarm.astimezone(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")
            r = subprocess.run(
                ["systemd-run", "--user", "--collect", f"--unit={name}", f"--on-calendar={wann}",
                 "--timer-property=AccuracySec=1s", "/run/current-system/sw/bin/wecker-klingeln", text],
                capture_output=True, check=False)
            if r.returncode == 0:
                geplant += 1
        print(f"{geplant} neue News-Alarme geplant.")


    main()
  '';
in
lib.mkIf e.newsWecker {
  environment.systemPackages = [ skript ];
  # Benutzer-Dienste laufen auch, wenn gerade niemand angemeldet ist
  users.users.${e.benutzername}.linger = true;

  systemd.user.services.news-wecker = {
    description = "News-Wecker: Kalender holen und Alarme planen";
    wantedBy = [ "graphical-session.target" ];
    path = with pkgs; [ libnotify systemd ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 30"; # warten, bis das Internet da ist
      ExecStart = "${skript}/bin/news-wecker";
    };
  };
  systemd.user.timers.news-wecker = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 00/4:05:00";
      Persistent = true;
    };
  };
}
