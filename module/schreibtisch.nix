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
    # v6: Die Uhren oben waagerecht in die Mitte ihres Bildschirms rücken
    if [ ! -e "$stand/schreibtisch-v6" ]; then
      ${skriptAusfuehren ''
        var zonen = ${builtins.toJSON uhren};
        desktops().forEach(function (dd) {
          var liste = [];
          dd.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
            w.currentConfigGroup = ["Appearance"];
            var z = String(w.readConfig("lastSelectedTimezone", ""));
            var i = zonen.indexOf(z);
            if (i >= 0) { liste.push({ w: w, i: i }); }
          });
          if (liste.length == 0) { return; }
          liste.sort(function (a, b) { return a.i - b.i; });
          var breite = screenGeometry(dd.screen).width;
          var abstand = 20, gesamt = 0;
          liste.forEach(function (e) { gesamt += e.w.geometry.width + abstand; });
          var x = Math.max(0, Math.round((breite - gesamt + abstand) / 2));
          liste.forEach(function (e) {
            var g = e.w.geometry;
            try { e.w.geometry = new QRectF(x, g.y, g.width, g.height); } catch (err) { print(err); }
            x += g.width + abstand;
          });
        });
      ''} && touch "$stand/schreibtisch-v6"
    fi
    # v5: Meldungen verschwinden nach 6 Sekunden von selbst (vorher blieben manche
    # stehen). Nur einmal gesetzt, in den Systemeinstellungen änderbar.
    if [ ! -e "$stand/schreibtisch-v5" ]; then
      ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupTimeout 6000 \
        && touch "$stand/schreibtisch-v5"
    fi
    # Haftnotiz "Wichtige Befehle".
    # Plasma speichert den Text jeder Notiz als Datei in ~/.local/share/plasma_notes
    # und lädt sie sofort neu, wenn sich die Datei ändert. Deshalb wird der Text der
    # vorhandenen Notiz direkt ersetzt (egal auf welchem Bildschirm sie liegt).
    # Betroffen sind nur Notizen mit den alten Update-Schritten oder einer früheren
    # Fassung des Spickzettels. Der alte Text bleibt als <datei>.alt erhalten.
    # Eigene Notizen bleiben unberührt. Neuer Inhalt = neue Kennung (${notizId}).
    notizen="$HOME/.local/share/plasma_notes"
    mkdir -p "$notizen"
    gefunden=0
    for f in "$notizen"/*; do
      [ -f "$f" ] || continue
      n="$(basename "$f")"
      case "$n" in *.alt|*.alt.*) continue ;; esac
      grep -qE 'zip-uebernehmen|system-anwenden|WICHTIGE BEFEHLE|nixos-config-update' "$f" || continue
      gefunden=1
      [ -e "$stand/notiz-${notizId}-$n" ] && continue
      [ -e "$f.alt" ] || cp -f "$f" "$f.alt"
      cp -f ${spickzettel} "$f.tmp" && mv -f "$f.tmp" "$f" && touch "$stand/notiz-${notizId}-$n"
      echo "Haftnotiz $n erneuert."
    done
    # Notizen mit dem Spickzettel groß genug machen (auf allen Bildschirmen),
    # bzw. eine neue Notiz anlegen, wenn es noch gar keine gibt.
    if [ ! -e "$stand/notiz-groesse-${notizId}" ]; then
      [ "$gefunden" = 1 ] || install -m 644 ${spickzettel} "$notizen/${notizId}"
      ids=""
      for f in "$notizen"/*; do
        n="$(basename "$f")"
        case "$n" in *.alt|*.tmp) continue ;; esac
        if [ -e "$stand/notiz-${notizId}-$n" ] || [ "$n" = "${notizId}" ]; then ids="$ids\"$n\","; fi
      done
      ${skriptAusfuehren ''
        var ids = ['"$ids"'];
        var hat = false;
        desktops().forEach(function (dd) {
          dd.widgets("org.kde.plasma.notes").forEach(function (w) {
            w.currentConfigGroup = ["General"];
            var id = String(w.readConfig("noteId", ""));
            if (ids.indexOf(id) < 0) { return; }
            hat = true;
            var g = w.geometry;
            if (g.width < 440 || g.height < 820) {
              try { w.geometry = new QRectF(g.x, g.y, Math.max(g.width, 440), Math.max(g.height, 820)); } catch (err) { print(err); }
            }
          });
        });
        if (!hat) {
          var n = d.addWidget("org.kde.plasma.notes", 340, 40, 440, 820);
          n.currentConfigGroup = ["General"];
          n.writeConfig("noteId", "${notizId}");
          n.reloadConfig();
        }
      ''} && touch "$stand/notiz-groesse-${notizId}"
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
    <p><b>claude</b> / <b>terminal-claude</b> – Claude nur in Dokumente (+ Sierra-Ordner)</p>
    <p><b>pc-customize</b> – Claude passt den PC an · <b>folders</b> – was liegt wo</p>
    <p><b>Dokumente/Obsidian</b> – alle Claude-Chats, Projekte, Gedächtnis, Artefakte · <b>zip-cleanup</b> – alte ZIPs weg</p>
    <p><b>freetube-repair</b> – FreeTube spielt nichts ab · <b>video</b> Link – Video in mpv</p>
    <p><b>translator-repair</b> – Übersetzer meldet „rate limited“</p>
    <p><b>system-backup</b> – Sicherung · <b>system-cleanup</b> – Platz schaffen</p>
    <p><b>disk-check</b> – Festplatte prüfen · <b>emergency-access</b> – Notfall-Passwort</p>
    <p><b>trading-log</b> – Sierra/Ironbeam-Fehler sammeln (kopiert)</p>
    <p><b>net-watch</b> – Ping und Download/Upload live (Wave-Knopf „Netz“)</p>
    <p><b>sierrachart-start</b> · <b>ironbeam-start</b> – Trading-Programme starten</p>
    <p><b>wave-log</b> – Wave-Fehler sammeln · <b>terminal-original</b> – Konsole</p>
    <p><b>note</b> – Notizen · <b>wallpaper-dynamic list</b> – Hintergründe</p>
    <p><b>TASTEN</b></p>
    <p>Alt+S Screenshot · Meta+Umschalt+R Video (Bereich, nochmal = Stopp)</p>
    <p>Kooha (Aufnahme) liegt auf dem Schreibtisch: Meta+D zeigt ihn</p>
    <p>Meta+Alt+R Video (ganzer Bildschirm) · Meta+H Diktieren</p>
    <p>Meta+G Fenster anordnen · Meta+Y übersetzen · Meta+A Arbeitsfenster</p>
    <p>Meta+Shift+Y – im Chat Deutsch tippen → wird Englisch (dann Enter)</p>
    <p>Meta+B Brave · Meta+S Sierra Chart · Meta+Esc nur Sierra Chart</p>
    <p>Meta+L sperren · Meta+D Schreibtisch · Meta+V Zwischenablage-Verlauf</p>
    <p>Meta+Pfeil Fenster an Rand · Meta+E Dateien · Strg+Alt+T Konsole</p>
    <p>Meta+W alle Fenster · Strg+Esc Systemmonitor · Meta+. Emojis</p>
    <p><b>NOTFALL</b>: Rettungsstick, RETTUNG.md auf GitHub · Anmeldename: ${e.benutzername}</p>
    ${lib.optionalString (sierra != [ ]) ("<p><b>SIERRA CHART</b></p>\n" + sierraZeilen)}
    </body></html>
  '';
  spickzettel = pkgs.writeText "nixos-befehle" spickzettelText;
  # Neuer Inhalt = neue Kennung, so wird die Notiz bei jeder Änderung einmal erneuert
  notizId = "nixos-befehle-${builtins.substring 0 8 (builtins.hashString "sha256" spickzettelText)}";
in
lib.mkIf (e.desktop == "kde") {
  # desktop-log: sammelt alles zur Haftnotiz/Schreibtisch-Einrichtung
  # → Dokumente/desktop-log.txt und Zwischenablage (zum Einfügen im Chat)
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "desktop-log";
      runtimeInputs = with pkgs; [ coreutils systemd wl-clipboard xdg-user-dirs gnugrep ];
      text = ''
        ziel="$(xdg-user-dir DOCUMENTS 2>/dev/null || echo "$HOME")/desktop-log.txt"
        {
          echo "=== desktop-log $(date '+%d.%m.%Y %H:%M') ==="
          echo "--- Dienst schreibtisch-einrichten ---"
          systemctl --user status schreibtisch-einrichten.service --no-pager 2>&1 | head -n 15 || true
          journalctl --user -u schreibtisch-einrichten.service -n 40 --no-pager 2>&1 || true
          echo "--- Merker ---"
          for m in "$HOME/.local/state/nixos-config"/schreibtisch-* "$HOME/.local/state/nixos-config"/notiz-*; do
            [ -e "$m" ] && basename "$m"
          done
          echo "--- Notizen ---"
          for f in "$HOME/.local/share/plasma_notes"/*; do
            [ -f "$f" ] || continue
            echo "## $(basename "$f") ($(stat -c %y "$f" | cut -d. -f1))"
            head -c 300 "$f" | tr '\n' ' '; echo
          done
          echo "--- Notiz-Widgets ---"
          grep -n 'noteId\|plugin=org.kde.plasma.notes' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>&1 || true
        } > "$ziel" 2>&1
        wl-copy < "$ziel" 2>/dev/null || true
        echo "Gespeichert in $ziel und in die Zwischenablage kopiert. Einfach im Chat einfügen."
      '';
    })
  ];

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
