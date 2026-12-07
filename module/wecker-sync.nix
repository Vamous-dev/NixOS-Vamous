# ──────────────────────────────────────────────────────────────────────
# Wecker auf PC UND Handy (weckerSync): Symbol „Wecker“ neben der Uhr.
# Du stellst eine Erinnerung (z. B. 14:30 „Zahnarzt anrufen“). Zur Zeit
# klingeln PC und Handy. Aus am PC → Handy verstummt auch. „Aus“-Knopf in
# der Handy-Meldung → PC verstummt auch. Die roten US-News (News-Wecker)
# und die festen Wecker (NY-Opening) laufen automatisch mit.
#
# Technik: ntfy (kostenloser Benachrichtigungsdienst, App für Android/iPhone).
# Der geheime Kanalname wird auf deinem PC zufällig erzeugt und liegt nur in
# ~/.config/nixos-config/wecker-sync.json, nie auf GitHub.
# Handy einmal verbinden: Wecker-Symbol → „Handy verbinden“ → QR-Code scannen.
#
# Für andere Programme: wecker-sync set/remove/list/status (siehe
# werkzeuge/wecker-sync.py oben). HIER MUSST DU NICHTS ÄNDERN.
# Aus/an: weckerSync in einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.weckerSync or true;
  qdbus = "${pkgs.kdePackages.qttools}/bin/qdbus";

  python = pkgs.writers.writePython3 "wecker-sync-py" { flakeIgnore = [ "E501" "E731" "W503" ]; }
    (builtins.readFile ../werkzeuge/wecker-sync.py);

  befehl = pkgs.writeShellApplication {
    name = "wecker-sync";
    runtimeInputs = with pkgs; [ libnotify pipewire systemd qrencode glib coreutils ];
    text = ''
      export WECKER_SERVER=${lib.escapeShellArg (e.weckerServer or "https://ntfy.sh")}
      export WECKER_TON=${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga
      exec ${python} "$@"
    '';
  };

  kde = pkgs.runCommand "wecker-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.wecker
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/wecker-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/wecker-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/wecker-menue}/config/main.xml $ziel/contents/config/main.xml
  '';

  # Einmal in den Symbolbereich neben der Uhr setzen (immer sichtbar), wie das Aufnahme-Menü
  einrichten = pkgs.writeShellScript "wecker-menue-einrichten" ''
    stand="$HOME/.local/state/nixos-config"
    mkdir -p "$stand"
    [ -e "$stand/wecker-menue-v1" ] && exit 0
    ausgabe="$(${qdbus} org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      var typ = "org.nixosconfig.wecker";
      var da = false;
      function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
      panels().forEach(function (p) {
        p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
          var c = desktopById(t.readConfig("SystrayContainmentId"));
          if (!c) { return; }
          c.currentConfigGroup = ["General"];
          var extra = liste(c, "extraItems");
          var zeigen = liste(c, "shownItems");
          var versteckt = liste(c, "hiddenItems").filter(function (x) { return x !== typ; });
          if (extra.indexOf(typ) < 0) { extra.push(typ); }
          if (zeigen.indexOf(typ) < 0) { zeigen.push(typ); }
          c.writeConfig("extraItems", extra);
          c.writeConfig("shownItems", zeigen);
          c.writeConfig("hiddenItems", versteckt);
          c.reloadConfig();
          da = true;
        });
      });
      if (!da) { panels().forEach(function (p) { if (!da && p.addWidget(typ)) { da = true; } }); }
      print(da ? "WECKER-OK" : "WECKER-FEHLT");
    ' 2>&1)" || true
    echo "Wecker-Menü: $ausgabe"
    case "$ausgabe" in *WECKER-OK*) touch "$stand/wecker-menue-v1" ;; esac
  '';
in
lib.mkIf an {
  environment.systemPackages = [ befehl ] ++ lib.optional (e.desktop == "kde") kde;
  # Zeitgeber laufen auch, wenn gerade niemand angemeldet ist
  users.users.${e.benutzername}.linger = true;

  # Nach Neustart/Anmeldung und jede Stunde: Zeitgeber neu setzen, Handy-Meldungen
  # für die nächsten 3 Tage planen (ntfy plant höchstens 3 Tage voraus).
  systemd.user.services.wecker-sync-nachplanen = {
    description = "Wecker (PC + Handy): Zeitgeber und Handy-Meldungen nachplanen";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 20"; # warten, bis das Internet da ist
      ExecStart = "${befehl}/bin/wecker-sync nachplanen";
    };
  };
  systemd.user.timers.wecker-sync-nachplanen = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "hourly";
      Persistent = true;
    };
  };

  systemd.user.services.wecker-menue-einrichten = lib.mkIf (e.desktop == "kde") {
    description = "Wecker-Symbol neben die Uhr setzen (einmal)";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 30"; # warten, bis Plasma da ist
      ExecStart = einrichten;
    };
  };
}
