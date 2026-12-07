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
  sierra = e.sierraKuerzel or [ ];
  # Sierra-Kürzel zu zweit pro Zeile, damit die Notiz kurz bleibt
  sierraEintrag = k: "${lib.escapeXML k.taste} ${lib.escapeXML k.aktion}";
  sierraZeilen = lib.concatMapStrings
    (i: "<p>" + lib.concatStringsSep " · " (map sierraEintrag (lib.sublist i 2 sierra)) + "</p>\n")
    (lib.genList (n: n * 2) ((lib.length sierra + 1) / 2));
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
    # v4: Übersetzer-Symbol (Crow Translate) unten rechts in der Leiste immer
    # sichtbar, nicht im Pfeil-Menü versteckt. Deine anderen Symbole bleiben so.
    if [ ! -e "$stand/schreibtisch-v4" ]; then
      ${skriptAusfuehren ''
        var namen = ["crow-translate", "Crow Translate", "org.kde.CrowTranslate", "crow"];
        panels().forEach(function (p) {
          p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
            var c = desktopById(t.readConfig("SystrayContainmentId"));
            if (!c) { return; }
            c.currentConfigGroup = ["General"];
            var zeigen = String(c.readConfig("shownItems", "")).split(",").filter(function (x) { return x; });
            var versteckt = String(c.readConfig("hiddenItems", "")).split(",").filter(function (x) { return namen.indexOf(x) < 0 && x; });
            namen.forEach(function (n) { if (zeigen.indexOf(n) < 0) { zeigen.push(n); } });
            c.writeConfig("shownItems", zeigen);
            c.writeConfig("hiddenItems", versteckt);
            c.reloadConfig();
          });
        });
      ''} && touch "$stand/schreibtisch-v4"
    fi
    # Haftnotiz "Wichtige Befehle": ersetzt an gleicher Stelle die alte Notiz mit den
    # Update-Schritten bzw. die vorige Fassung des Spickzettels (Original als .alt).
    # Eigene Notizen bleiben unberührt. Neue Fassung = neue Kennung (${notizId}).
    notizen="$HOME/.local/share/plasma_notes"
    mkdir -p "$notizen"
    [ -e "$notizen/${notizId}" ] || install -m 644 ${spickzettel} "$notizen/${notizId}"
    alte=""
    for f in "$notizen"/*; do
      [ -f "$f" ] || continue
      n="$(basename "$f")"
      case "$n" in *.alt|${notizId}) continue ;; esac
      case "$n" in
        nixos-befehle*) ;;
        *) grep -qE 'zip-uebernehmen|system-anwenden' "$f" || continue ;;
      esac
      [ -e "$f.alt" ] || cp -f "$f" "$f.alt"
      alte="$alte\"$n\","
    done
    if [ -n "$alte" ] || [ ! -e "$stand/notiz-${notizId}" ]; then
      ${skriptAusfuehren ''
        var alte = ['"$alte"'];
        var neu = "${notizId}";
        var hat = false, x = 340, y = 40, b = 420, h = 760, ersetzt = false;
        d.widgets("org.kde.plasma.notes").forEach(function (w) {
          w.currentConfigGroup = ["General"];
          var id = String(w.readConfig("noteId", ""));
          if (id == neu) { hat = true; return; }
          if (alte.indexOf(id) >= 0) {
            var g = w.geometry;
            if (!ersetzt) { x = g.x; y = g.y; b = Math.max(g.width, 420); h = Math.max(g.height, 760); }
            w.remove();
            ersetzt = true;
          }
        });
        if (!hat && (ersetzt || alte.length == 0)) {
          var n = d.addWidget("org.kde.plasma.notes", x, y, b, h);
          n.currentConfigGroup = ["General"];
          n.writeConfig("noteId", neu);
          n.reloadConfig();
        }
      ''} && touch "$stand/notiz-${notizId}"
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
  spickzettelText = ''
    <html><body>
    <p><b>WICHTIGE BEFEHLE</b> (im Terminal)</p>
    <p><b>nixos-config-update</b> – neue ZIP aus Dokumente einspielen</p>
    <p><b>system-rollback</b> – zurück zur letzten Version</p>
    <p><b>system-help</b> – alle Befehle · <b>system-health</b> – Gesundheitscheck</p>
    <p><b>system-log</b> – was zuletzt geändert wurde</p>
    <p><b>pc-customize</b> – Claude passt den PC an</p>
    <p><b>freetube-repair</b> – FreeTube spielt nichts ab · <b>video</b> Link – Video in mpv</p>
    <p><b>translator-repair</b> – Übersetzer meldet „rate limited“</p>
    <p><b>wave-log</b> – Wave-Fehler sammeln</p>
    <p><b>note</b> – Notizen · <b>wallpaper-dynamic list</b> – Hintergründe</p>
    <p><b>TASTEN</b></p>
    <p>Alt+S Screenshot · Meta+Umschalt+R Video (Bereich, nochmal = Stopp)</p>
    <p>Meta+Alt+R Video (ganzer Bildschirm) · Meta+H Diktieren</p>
    <p>Meta+G Fenster anordnen · Meta+Y übersetzen · Meta+A Arbeitsfenster</p>
    <p>Meta+Shift+Y – im Chat Deutsch tippen → wird Englisch (dann Enter)</p>
    <p>Meta+B Brave · Meta+S Sierra Chart · Meta+Esc nur Sierra Chart</p>
    <p><b>NOTFALL</b>: Rettungsstick, RETTUNG.md auf GitHub · Anmeldename: ${e.benutzername}</p>
    ${lib.optionalString (sierra != [ ]) ("<p><b>SIERRA CHART</b></p>\n" + sierraZeilen)}
    </body></html>
  '';
  spickzettel = pkgs.writeText "nixos-befehle" spickzettelText;
  # Neuer Inhalt = neue Kennung, so wird die Notiz bei jeder Änderung einmal erneuert
  notizId = "nixos-befehle-${builtins.substring 0 8 (builtins.hashString "sha256" spickzettelText)}";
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
