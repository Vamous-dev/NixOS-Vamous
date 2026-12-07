# ──────────────────────────────────────────────────────────────────────
# KDE-Schreibtisch (Hintergrund) auf dem Hauptmonitor:
#   Papierkorb, Taschenrechner, Haftnotiz, Symbol "PC anpassen (Claude)"
#   und je eine beschriftete Uhr pro Eintrag in schreibtischUhren
#   (einstellungen.nix).
# Jedes Element wird nur EINMAL angelegt. Verschieben, Größe ändern oder
# Löschen machst du danach selbst, das System legt nichts neu an.
# Mehr Haftnotizen: Rechtsklick auf den Hintergrund → "Miniprogramme
# hinzufügen" → "Notizen". HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  uhren = e.schreibtischUhren or [ ];
  qdbus = "${pkgs.kdePackages.qttools}/bin/qdbus";
  skriptAusfuehren = js: ''${qdbus} org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
      var d = desktopForScreen(0) || desktops()[0];
      ${js}
    ' '';

  # v1: Papierkorb, Rechner, Haftnotiz (seit 4.30)
  # v2: "PC anpassen (Claude)" und die Uhren (seit 4.53)
  skript = pkgs.writeShellScript "schreibtisch-einrichten" ''
    stand="$HOME/.local/state/nixos-config"
    mkdir -p "$stand"
    if [ ! -e "$stand/schreibtisch-v1" ]; then
      ${skriptAusfuehren ''
        function neu(typ, x, y, b, h) {
          if (d.widgets(typ).length == 0) d.addWidget(typ, x, y, b, h);
        }
        neu("org.kde.plasma.trash", 40, 40, 96, 110);
        neu("org.kde.plasma.calculator", 40, 180, 260, 340);
        neu("org.kde.plasma.notes", 340, 40, 320, 320);
      ''} && touch "$stand/schreibtisch-v1"
    fi
    if [ ! -e "$stand/schreibtisch-v2" ]; then
      ${skriptAusfuehren ''
        ${lib.optionalString e.claudeCode ''
        // Symbol "PC anpassen (Claude)"
        var url = "file:///run/current-system/sw/share/applications/pc-customize.desktop";
        var da = false;
        d.widgets("org.kde.plasma.icon").forEach(function (w) {
          w.currentConfigGroup = [];
          if (String(w.readConfig("url", "")).indexOf("pc-customize") >= 0) da = true;
          w.currentConfigGroup = ["General"];
          if (String(w.readConfig("url", "")).indexOf("pc-customize") >= 0) da = true;
        });
        if (!da) {
          var s = d.addWidget("org.kde.plasma.icon", 160, 40, 110, 120);
          s.currentConfigGroup = [];
          s.writeConfig("url", url);
          s.currentConfigGroup = ["General"];
          s.writeConfig("url", url);
          s.reloadConfig();
        }
        ''}
        // Uhren: eine pro Zeitzone, mit Städtenamen beschriftet
        var zonen = ${builtins.toJSON uhren};
        var vorhanden = {};
        d.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
          w.currentConfigGroup = ["Appearance"];
          vorhanden[String(w.readConfig("lastSelectedTimezone", ""))] = true;
        });
        for (var i = 0; i < zonen.length; i++) {
          if (vorhanden[zonen[i]]) continue;
          var u = d.addWidget("org.kde.plasma.digitalclock", 700 + i * 250, 40, 230, 130);
          u.currentConfigGroup = ["Appearance"];
          u.writeConfig("selectedTimeZones", [zonen[i]]);
          u.writeConfig("lastSelectedTimezone", zonen[i]);
          u.writeConfig("displayTimezoneFormat", 1);
          u.writeConfig("showLocalTimezone", true);
          u.writeConfig("wheelChangesTimezone", false);
          u.writeConfig("showDate", false);
          u.reloadConfig();
        }
      ''} && touch "$stand/schreibtisch-v2"
    fi
  '';

  # Alte Haftnotiz "UPDATE NixOS" auf den neuen Ein-Befehl umstellen.
  # Nur wenn sie NUR die alten Update-Schritte enthält. Sonst bleibt sie,
  # wie sie ist. Das Original wird als <datei>.alt aufgehoben.
  notizAuffrischen = pkgs.writers.writePython3 "haftnotiz-auffrischen" { flakeIgnore = [ "E501" ]; } ''
    import html
    import os
    import re
    import shutil

    ordner = os.path.expanduser("~/.local/share/plasma_notes")
    alt = re.compile(r"^(update nixos|.*(/tmp/neu|nix-shell|unzip|zip-uebernehmen|zip-import|system-anwenden|system-apply|config-uebernehmen|nixos-config\.zip|nixos-config/).*|[\d.)\s-]*)$", re.I)
    neu = ("<html><body>"
           "<p><b>UPDATE NixOS</b></p>"
           "<p>1. ZIP in Dokumente speichern</p>"
           "<p>2. Terminal öffnen und eingeben:</p>"
           "<p><b>nixos-config-update</b></p>"
           "</body></html>")


    def text_von(roh):
        roh = re.sub(r"(?is)<head.*?</head>", "", roh)
        roh = re.sub(r"(?i)<br\s*/?>|</p>|</div>|</li>", "\n", roh)
        roh = re.sub(r"<[^>]+>", "", roh)
        return html.unescape(roh).replace("\xa0", " ")


    if os.path.isdir(ordner):
        for name in os.listdir(ordner):
            pfad = os.path.join(ordner, name)
            if not os.path.isfile(pfad) or name.endswith(".alt"):
                continue
            try:
                with open(pfad, encoding="utf-8") as f:
                    roh = f.read()
            except (OSError, UnicodeDecodeError):
                continue
            zeilen = [z.strip() for z in text_von(roh).splitlines() if z.strip()]
            if not any("zip-uebernehmen" in z or "system-anwenden" in z for z in zeilen):
                continue
            if not all(alt.match(z) for z in zeilen):
                continue
            shutil.copy2(pfad, pfad + ".alt")
            with open(pfad, "w", encoding="utf-8") as f:
                f.write(neu)
            print("Haftnotiz aktualisiert:", pfad)
  '';
in
lib.mkIf (e.desktop == "kde") {
  systemd.user.services.schreibtisch-einrichten = {
    description = "Papierkorb, Rechner, Haftnotiz, Claude-Symbol und Uhren auf den Schreibtisch";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 25"; # warten, bis Plasma da ist
      ExecStart = skript;
    };
  };

  # Läuft VOR dem Schreibtisch, damit die Haftnotiz den neuen Text gleich anzeigt
  systemd.user.services.haftnotiz-auffrischen = {
    description = "Alte Update-Haftnotiz auf nixos-config-update umstellen";
    wantedBy = [ "plasma-plasmashell.service" ];
    before = [ "plasma-plasmashell.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = notizAuffrischen;
    };
  };
}
