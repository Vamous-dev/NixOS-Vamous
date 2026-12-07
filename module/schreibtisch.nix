# ──────────────────────────────────────────────────────────────────────
# KDE-Schreibtisch (Hintergrund) auf dem Hauptmonitor:
#   Papierkorb, Taschenrechner, Haftnotiz "Wichtige Befehle", Symbol "PC anpassen (Claude)"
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
    # v3: Papierkorb festsetzen, damit "Papierkorb entfernen" nicht mehr im
    # Rechtsklick-Menü steht (die anderen Elemente bleiben frei beweglich)
    if [ ! -e "$stand/schreibtisch-v3" ]; then
      ${skriptAusfuehren ''
        d.widgets("org.kde.plasma.trash").forEach(function (w) { w.locked = true; });
      ''} && touch "$stand/schreibtisch-v3"
    fi
    # v4: Haftnotiz "Wichtige Befehle". Eine Notiz mit den alten Update-Schritten
    # wird an gleicher Stelle durch den Spickzettel ersetzt (Original als .alt).
    if [ ! -e "$stand/schreibtisch-v4" ]; then
      notizen="$HOME/.local/share/plasma_notes"
      mkdir -p "$notizen"
      alte=""
      for f in "$notizen"/*; do
        [ -f "$f" ] || continue
        case "$f" in *.alt|*/nixos-befehle) continue ;; esac
        if grep -qE 'zip-uebernehmen|system-anwenden' "$f"; then
          cp -f "$f" "$f.alt"
          alte="$alte\"$(basename "$f")\","
        fi
      done
      install -m 644 ${spickzettel} "$notizen/nixos-befehle"
      ${skriptAusfuehren ''
        var alte = ['"$alte"'];
        var hat = false, x = 340, y = 40, b = 380, h = 440, ersetzt = false;
        d.widgets("org.kde.plasma.notes").forEach(function (w) {
          w.currentConfigGroup = ["General"];
          var id = String(w.readConfig("noteId", ""));
          if (id == "nixos-befehle") hat = true;
          if (!ersetzt && alte.indexOf(id) >= 0) {
            var g = w.geometry;
            x = g.x; y = g.y; b = Math.max(g.width, 380); h = Math.max(g.height, 440);
            w.remove();
            ersetzt = true;
          }
        });
        if (!hat) {
          var n = d.addWidget("org.kde.plasma.notes", x, y, b, h);
          n.currentConfigGroup = ["General"];
          n.writeConfig("noteId", "nixos-befehle");
          n.reloadConfig();
        }
      ''} && touch "$stand/schreibtisch-v4"
    fi
  '';

  # Rechtsklick auf den Papierkorb: "Papierkorb leeren" statt nur "Leeren".
  # Dafür eine eigene deutsche Übersetzung des Papierkorb-Widgets (nur dieser Eintrag
  # ist anders), die in ~/.local/share/locale liegt und Vorrang hat.
  papierkorbText = pkgs.runCommand "papierkorb-uebersetzung" { nativeBuildInputs = [ pkgs.gettext pkgs.gawk ]; } ''
    mo=${pkgs.kdePackages.plasma-desktop}/share/locale/de/LC_MESSAGES/plasma_applet_org.kde.plasma.trash.mo
    msgunfmt "$mo" -o alt.po
    awk '
      /^msgctxt "@action:inmenu Empty the trash"$/ { treffer = 1 }
      treffer && /^msgstr / { print "msgstr \"Papierkorb leeren\""; treffer = 0; next }
      { print }
    ' alt.po > neu.po
    grep -q 'Papierkorb leeren' neu.po
    mkdir -p $out/de/LC_MESSAGES
    msgfmt neu.po -o $out/de/LC_MESSAGES/plasma_applet_org.kde.plasma.trash.mo
  '';

  # Gelbe Haftnotiz "Wichtige Befehle" (Spickzettel). Ersetzt einmalig die alte
  # Notiz mit den vier Update-Schritten. Die alte Notiz wird als .alt aufgehoben.
  spickzettel = pkgs.writeText "nixos-befehle" ''
    <html><body>
    <p><b>WICHTIGE BEFEHLE</b> (im Terminal)</p>
    <p><b>nixos-config-update</b> – neue ZIP aus Dokumente einspielen</p>
    <p><b>system-rollback</b> – zurück zur letzten Version</p>
    <p><b>system-help</b> – alle Befehle</p>
    <p><b>system-health</b> – Gesundheitscheck</p>
    <p><b>system-log</b> – was zuletzt geändert wurde</p>
    <p><b>pc-customize</b> – Claude passt den PC an</p>
    <p><b>note</b> – Notizen · <b>wallpaper-dynamic list</b> – Hintergründe</p>
    <p><b>TASTEN</b>: Meta+G Fenster anordnen · Meta+Y übersetzen · Alt+S Screenshot</p>
    <p><b>NOTFALL</b>: Rettungsstick, RETTUNG.md auf GitHub · Anmeldename: ${e.benutzername}</p>
    </body></html>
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

  # Übersetzung "Papierkorb leeren" vor dem Start von Plasma verlinken
  systemd.user.services.papierkorb-text = {
    description = "Papierkorb-Rechtsklick: Papierkorb leeren";
    wantedBy = [ "plasma-plasmashell.service" ];
    before = [ "plasma-plasmashell.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ziel="$HOME/.local/share/locale/de/LC_MESSAGES"
      ${pkgs.coreutils}/bin/mkdir -p "$ziel"
      ${pkgs.coreutils}/bin/ln -sfn ${papierkorbText}/de/LC_MESSAGES/plasma_applet_org.kde.plasma.trash.mo "$ziel/"
    '';
  };

}
