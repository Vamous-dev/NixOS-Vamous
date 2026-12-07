# ──────────────────────────────────────────────────────────────────────
# KDE-Schreibtisch (Hintergrund) auf dem Hauptmonitor:
#   Papierkorb, Taschenrechner, Befehls-Notiz (module/befehls-notiz.nix), Symbol "PC anpassen (Claude)"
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

  # Gespeicherte Positionen aller Schreibtisch-Widgets (desktop-save-layout).
  # Liegt nur auf diesem PC (nicht im Repo), überlebt jedes Update.
  layoutDatei = "$HOME/.local/state/nixos-config/schreibtisch-layout.json";

  # Schlüssel eines Widgets: Typ + Zeitzone (Uhren) bzw. Nummer unter gleichen Typen
  layoutJsSchluessel = ''
    function schluessel(dd) {
      var zaehler = {}, liste = [];
      dd.widgets().forEach(function (w) {
        var k = w.type;
        if (w.type == "org.kde.plasma.digitalclock") {
          w.currentConfigGroup = ["Appearance"];
          k += "|" + String(w.readConfig("lastSelectedTimezone", ""));
        } else {
          zaehler[k] = (zaehler[k] || 0) + 1;
          k += "|" + zaehler[k];
        }
        liste.push({ k: k, w: w });
      });
      return liste;
    }
  '';

  layoutWiederherstellen = pkgs.writeShellApplication {
    name = "desktop-restore-layout";
    runtimeInputs = with pkgs; [ coreutils ];
    text = ''
      datei="${layoutDatei}"
      if [ ! -s "$datei" ]; then
        echo "Noch nichts gespeichert. Erst Widgets hinschieben, dann: desktop-save-layout"
        exit 0
      fi
      daten="$(tr -d "'\\n" < "$datei")"
      ${skriptAusfuehren ''
        var gespeichert = '"$daten"';
        ${layoutJsSchluessel}
        var n = 0;
        desktops().forEach(function (dd) {
          var teil = gespeichert[String(dd.screen)];
          if (!teil) { return; }
          schluessel(dd).forEach(function (e) {
            var g = teil[e.k];
            if (!g) { return; }
            try { e.w.geometry = new QRectF(g[0], g[1], g[2], g[3]); n++; } catch (err) { print(err); }
          });
        });
        print(n + " Widgets an ihre gespeicherte Stelle gesetzt.");
      ''}
      echo
    '';
  };

  layoutSpeichern = pkgs.writeShellApplication {
    name = "desktop-save-layout";
    runtimeInputs = with pkgs; [ coreutils gnugrep ];
    text = ''
      datei="${layoutDatei}"
      mkdir -p "$(dirname "$datei")"
      json="$(${skriptAusfuehren ''
        ${layoutJsSchluessel}
        var alles = {};
        desktops().forEach(function (dd) {
          if (dd.screen < 0) { return; }
          var teil = {};
          schluessel(dd).forEach(function (e) {
            var g = e.w.geometry;
            teil[e.k] = [Math.round(g.x), Math.round(g.y), Math.round(g.width), Math.round(g.height)];
          });
          alles[String(dd.screen)] = teil;
        });
        print(JSON.stringify(alles));
      ''})"
      if ! grep -q '^{' <<<"$json"; then
        echo "Konnte die Positionen nicht lesen (läuft Plasma?): $json" >&2
        exit 1
      fi
      [ -s "$datei" ] && cp "$datei" "$datei.alt"
      printf '%s\n' "$json" > "$datei"
      echo "✅ Positionen aller Schreibtisch-Widgets gespeichert."
      echo "   Jede neue Config setzt sie genau so zurück, falls etwas verrutscht."
      echo "   Zurück auf diesen Stand:  desktop-restore-layout"
    '';
  };

  # Uhren exakt ausrichten: gleiche Größe, gleiche Höhe oben, gleiche Abstände,
  # als Gruppe mittig auf ihrem Bildschirm. Danach wird alles gespeichert.
  uhrenAusrichten = pkgs.writeShellApplication {
    name = "clocks-align";
    runtimeInputs = [ pkgs.coreutils layoutSpeichern ];
    text = ''
      abstand="''${1:-24}"
      oben="''${2:--1}"
      case "$abstand$oben" in *[!0-9-]*) echo "Aufruf: clocks-align [Abstand] [Abstand oben]   z. B. clocks-align 24 40"; exit 1 ;; esac
      ${skriptAusfuehren ''
        var abstand = '"$abstand"', oben = '"$oben"';
        var anzahl = 0;
        desktops().forEach(function (dd) {
          var uhren = dd.widgets("org.kde.plasma.digitalclock");
          if (uhren.length == 0) { return; }
          uhren.sort(function (a, b) { return a.geometry.x - b.geometry.x; });
          var b = 0, h = 0, y = 1e9;
          uhren.forEach(function (w) {
            var g = w.geometry;
            b = Math.max(b, g.width); h = Math.max(h, g.height); y = Math.min(y, g.y);
          });
          if (oben >= 0) { y = oben; }
          var breite = screenGeometry(dd.screen).width;
          var gesamt = uhren.length * b + (uhren.length - 1) * abstand;
          var x = Math.max(0, Math.round((breite - gesamt) / 2));
          print("Bildschirm " + dd.screen + ": Breite " + breite + ", " + uhren.length + " Uhren je " + b + " breit, erste bei x=" + x);
          uhren.forEach(function (w) {
            try { w.geometry = new QRectF(x, Math.round(y), b, h); anzahl++; } catch (err) { print(err); }
            x += b + abstand;
          });
        });
        print(anzahl + " Uhren ausgerichtet.");
      ''}
      echo
      desktop-save-layout
    '';
  };

  # v1: Papierkorb, Rechner, Haftnotiz (seit 4.30)
  # v2: "PC anpassen (Claude)" und die Uhren (seit 4.53)
  skript = pkgs.writeShellScript "schreibtisch-einrichten" ''
    stand="$HOME/.local/state/nixos-config"
    mkdir -p "$stand"
    vorher="$(ls "$stand")"
    # Am Ende: hat dieser Lauf etwas verschoben oder neu angelegt, kommen deine
    # gespeicherten Positionen (desktop-save-layout) wieder drüber.
    trap 'if [ "$(ls "$stand")" != "$vorher" ] && [ -s "$stand/schreibtisch-layout.json" ]; then ${layoutWiederherstellen}/bin/desktop-restore-layout || true; fi' EXIT
    if [ ! -e "$stand/schreibtisch-v1" ]; then
      ${skriptAusfuehren ''
        function neu(typ, x, y, b, h) {
          if (d.widgets(typ).length == 0) d.addWidget(typ, x, y, b, h);
        }
        neu("org.kde.plasma.trash", 40, 40, 96, 110);
        neu("org.kde.plasma.calculator", 40, 180, 260, 340);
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
    # v7: Medien-Steuerung (Vor/Zurück/Pause, z. B. für Spotify Mini) unten rechts
    # in der Leiste immer sichtbar, nicht im Pfeil-Menü versteckt.
    # (Nicht, wenn sie in leisteAusblenden steht: dann blendet dock-reset sie aus.)
    if [ ! -e "$stand/schreibtisch-v7" ] && ${if builtins.elem "org.kde.plasma.mediacontroller" (e.leisteAusblenden or [ ]) then "false" else "true"}; then
      ${skriptAusfuehren ''
        var name = "org.kde.plasma.mediacontroller";
        panels().forEach(function (p) {
          p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
            var c = desktopById(t.readConfig("SystrayContainmentId"));
            if (!c) { return; }
            c.currentConfigGroup = ["General"];
            var zeigen = String(c.readConfig("shownItems", "")).split(",").filter(function (x) { return x; });
            var versteckt = String(c.readConfig("hiddenItems", "")).split(",").filter(function (x) { return x && x != name; });
            if (zeigen.indexOf(name) < 0) { zeigen.push(name); }
            c.writeConfig("shownItems", zeigen);
            c.writeConfig("hiddenItems", versteckt);
            c.reloadConfig();
          });
        });
      ''} && touch "$stand/schreibtisch-v7"
    fi
    # Befehls-Notiz (eigenes Widget, module/befehls-notiz.nix) statt der gelben
    # Haftnotiz "Wichtige Befehle": einmal an derselben Stelle und in derselben Größe
    # einsetzen (auf jedem Bildschirm), danach die alte Notiz entfernen. Ihr Text
    # bleibt als Datei in ~/.local/share/plasma_notes. Eigene Notizen bleiben unberührt.
    # Gibt es keine alte Notiz, kommt die Befehls-Notiz auf den Hauptmonitor.
    if [ ! -e "$stand/befehls-notiz-v1" ]; then
      ids=""
      for f in "$HOME/.local/share/plasma_notes"/*; do
        [ -f "$f" ] || continue
        n="$(basename "$f")"
        case "$n" in *.alt|*.alt.*|*.tmp) continue ;; esac
        grep -qE 'zip-uebernehmen|system-anwenden|WICHTIGE BEFEHLE|nixos-config-update' "$f" || continue
        ids="$ids\"$n\","
      done
      ausgabe="$(${skriptAusfuehren ''
        var ids = ['"$ids"'];
        var typ = "org.nixosconfig.befehle";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        desktops().forEach(function (dd) {
          dd.widgets("org.kde.plasma.notes").forEach(function (w) {
            w.currentConfigGroup = ["General"];
            if (ids.indexOf(String(w.readConfig("noteId", ""))) < 0) return;
            var g = w.geometry;
            if (!da) {
              var b = dd.addWidget(typ, g.x, g.y, Math.max(g.width, 440), Math.max(g.height, 820));
              if (!b) { print("Befehls-Notiz konnte nicht angelegt werden"); return; }
              da = true;
            }
            w.remove();
          });
        });
        if (!da && d.addWidget(typ, 340, 40, 440, 820)) da = true;
        print(da ? "BEFEHLE-OK" : "BEFEHLE-FEHLT");
      ''} 2>&1)" || true
      echo "Befehls-Notiz: $ausgabe"
      case "$ausgabe" in *BEFEHLE-OK*) touch "$stand/befehls-notiz-v1" ;; esac
    fi
    ${lib.optionalString (e.wetterWidget or true) ''
    # Wetter-Widget ohne Ortsanzeige: ersetzt einmal das KDE-Wetter (Schreibtisch und
    # Leiste), sonst kommt es rechts neben die Befehls-Notiz. Danach frei verschiebbar.
    if [ ! -e "$stand/wetter-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.wetter";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        desktops().forEach(function (dd) {
          dd.widgets("org.kde.plasma.weather").forEach(function (w) {
            var g = w.geometry;
            if (!da) {
              if (!dd.addWidget(typ, g.x, g.y, Math.max(g.width, 320), Math.max(g.height, 330))) return;
              da = true;
            }
            w.remove();
          });
        });
        if (!da && d.addWidget(typ, 800, 140, 320, 330)) da = true;
        if (da) panels().forEach(function (p) { p.widgets("org.kde.plasma.weather").forEach(function (w) { w.remove(); }); });
        print(da ? "WETTER-OK" : "WETTER-FEHLT");
      ''} 2>&1)" || true
      echo "Wetter-Widget: $ausgabe"
      case "$ausgabe" in *WETTER-OK*) touch "$stand/wetter-v1" ;; esac
    fi
    ''}
    ${lib.optionalString (e.temperaturWidget or true) ''
    # Temperatur-Widget: einmal anlegen, direkt über dem Wetter (ist dort kein Platz:
    # links daneben). Danach frei verschiebbar.
    if [ ! -e "$stand/temperatur-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.temperatur";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        if (!da) {
          desktops().forEach(function (dd) {
            if (da) return;
            dd.widgets("org.nixosconfig.wetter").forEach(function (w) {
              if (da) return;
              var g = w.geometry;
              var x = g.x, y = g.y - 230;
              if (y < 0) { x = g.x - 340; y = g.y; }
              if (x < 0) { x = g.x; y = g.y + g.height + 10; }
              if (dd.addWidget(typ, x, y, 320, 210)) da = true;
            });
          });
        }
        if (!da && d.addWidget(typ, 1140, 140, 320, 210)) da = true;
        print(da ? "TEMPERATUR-OK" : "TEMPERATUR-FEHLT");
      ''} 2>&1)" || true
      echo "Temperatur-Widget: $ausgabe"
      case "$ausgabe" in *TEMPERATUR-OK*) touch "$stand/temperatur-v1" ;; esac
    fi
    ''}
    ${lib.optionalString (e.leistungWidget or true) ''
    # Leistungs-Widget: einmal anlegen, links neben dem Temperatur-Widget (sonst neben
    # dem Wetter). Danach frei verschiebbar.
    if [ ! -e "$stand/leistung-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.leistung";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        ["org.nixosconfig.temperatur", "org.nixosconfig.wetter"].forEach(function (nachbar) {
          desktops().forEach(function (dd) {
            if (da) return;
            dd.widgets(nachbar).forEach(function (w) {
              if (da) return;
              var g = w.geometry;
              var x = g.x - 380, y = g.y;
              if (x < 0) { x = g.x; y = g.y + g.height + 10; }
              if (dd.addWidget(typ, x, y, 360, 530)) da = true;
            });
          });
        });
        if (!da && d.addWidget(typ, 800, 140, 360, 530)) da = true;
        print(da ? "LEISTUNG-OK" : "LEISTUNG-FEHLT");
      ''} 2>&1)" || true
      echo "Leistungs-Widget: $ausgabe"
      case "$ausgabe" in *LEISTUNG-OK*) touch "$stand/leistung-v1" "$stand/leistung-v2" ;; esac
    fi
    # v2: das Widget ist größer geworden (mehr Details). Ein schon vorhandenes, kleines
    # einmal an derselben Stelle in der neuen Größe neu anlegen.
    if [ -e "$stand/leistung-v1" ] && [ ! -e "$stand/leistung-v2" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.leistung";
        var ok = true;
        desktops().forEach(function (dd) {
          dd.widgets(typ).forEach(function (w) {
            var g = w.geometry;
            if (g.height >= 500) return;
            w.remove();
            if (!dd.addWidget(typ, g.x, g.y, 360, 530)) ok = false;
          });
        });
        print(ok ? "LEISTUNG2-OK" : "LEISTUNG2-FEHLT");
      ''} 2>&1)" || true
      echo "Leistungs-Widget v2: $ausgabe"
      case "$ausgabe" in *LEISTUNG2-OK*) touch "$stand/leistung-v2" ;; esac
    fi
    ''}
    ${lib.optionalString (e.kalenderWidget or true) ''
    # Kalender-Widget: einmal anlegen (unter dem Wetter), danach frei verschiebbar.
    if [ ! -e "$stand/kalender-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.kalender";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        if (!da && d.addWidget(typ, 800, 490, 560, 600)) da = true;
        print(da ? "KALENDER-OK" : "KALENDER-FEHLT");
      ''} 2>&1)" || true
      echo "Kalender-Widget: $ausgabe"
      case "$ausgabe" in *KALENDER-OK*) touch "$stand/kalender-v1" ;; esac
    fi
    ''}
    ${lib.optionalString (e.protonMenue or true) ''
    # Proton-Menü: einmal in den Symbolbereich neben der Uhr setzen (immer sichtbar).
    # Gibt es keinen Symbolbereich, kommt es als eigenes Symbol in die Leiste.
    if [ ! -e "$stand/proton-menue-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.proton";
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
        print(da ? "PROTON-OK" : "PROTON-FEHLT");
      ''} 2>&1)" || true
      echo "Proton-Menü: $ausgabe"
      case "$ausgabe" in *PROTON-OK*) touch "$stand/proton-menue-v1" ;; esac
    fi
    ''}
    ${lib.optionalString (e.spotifyMenue or true) ''
    # Spotify-Menü: einmal in den Symbolbereich neben der Uhr setzen (immer sichtbar).
    # Gibt es keinen Symbolbereich, kommt es als eigenes Symbol in die Leiste.
    if [ ! -e "$stand/spotify-menue-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.spotify";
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
        print(da ? "SPOTIFY-OK" : "SPOTIFY-FEHLT");
      ''} 2>&1)" || true
      echo "Spotify-Menü: $ausgabe"
      case "$ausgabe" in *SPOTIFY-OK*) touch "$stand/spotify-menue-v1" ;; esac
    fi
    ''}
    ${lib.optionalString (e.cmeLiquiditaet or true) ''
    # CME Liquidity Tool: Widget einmal auf den Schreibtisch setzen (rechts neben dem
    # Kalender), danach frei verschiebbar. v2: noch einmal, falls es wegen des
    # QtWebEngine-Fehlers (bis 5.19) entfernt wurde. War es (Version 5.13) neben der Uhr, kommt
    # es dort weg.
    if [ ! -e "$stand/cme-widget-v2" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.cme";
        function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
        panels().forEach(function (p) {
          p.widgets(typ).forEach(function (w) { w.remove(); });
          p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
            var c = desktopById(t.readConfig("SystrayContainmentId"));
            if (!c) { return; }
            c.widgets(typ).forEach(function (w) { w.remove(); });
            c.currentConfigGroup = ["General"];
            ["extraItems", "shownItems", "hiddenItems"].forEach(function (n) {
              c.writeConfig(n, liste(c, n).filter(function (x) { return x !== typ; }));
            });
            c.reloadConfig();
          });
        });
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        if (!da && d.addWidget(typ, 1400, 140, 820, 640)) da = true;
        print(da ? "CME-OK" : "CME-FEHLT");
      ''} 2>&1)" || true
      echo "CME Liquidity Tool: $ausgabe"
      case "$ausgabe" in *CME-OK*) touch "$stand/cme-widget-v2" ;; esac
    fi
    ''}
    ${lib.optionalString (e.newsWecker or true) ''
    # US-News (Forex Factory + Wecker): einmal auf den oberen Schreibtisch legen, in die
    # erste freie Spalte von rechts (neben PC-Leistung/CME). Andere Miniprogramme werden
    # nie verschoben. Danach frei verschiebbar; desktop-save-layout merkt sich den Platz.
    if [ ! -e "$stand/news-widget-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.news";
        var da = false;
        desktops().forEach(function (dd) { if (dd.widgets(typ).length > 0) da = true; });
        if (!da) {
          var b = 380, h = 600, rand = 40;
          var sg = screenGeometry(d.screen);
          var belegt = d.widgets().map(function (w) { return w.geometry; });
          function frei(x, y) {
            return belegt.every(function (g) {
              return x + b + 10 <= g.x || g.x + g.width + 10 <= x || y + h + 10 <= g.y || g.y + g.height + 10 <= y;
            });
          }
          for (var x = sg.width - b - rand; x >= rand && !da; x -= 20) {
            for (var y = 140; y + h <= sg.height - 60 && !da; y += 40) {
              if (frei(x, y) && d.addWidget(typ, x, y, b, h)) da = true;
            }
          }
          if (!da && d.addWidget(typ, rand, 140, b, h)) da = true;
        }
        print(da ? "NEWS-OK" : "NEWS-FEHLT");
      ''} 2>&1)" || true
      echo "US-News: $ausgabe"
      case "$ausgabe" in *NEWS-OK*) touch "$stand/news-widget-v1" ;; esac
    fi
    ''}
    ${lib.optionalString ((e.androidMenue or true) && (e.kindleApp or false)) ''
    # Android-Menü: einmal in den Symbolbereich neben der Uhr setzen (immer sichtbar).
    # Gibt es keinen Symbolbereich, kommt es als eigenes Symbol in die Leiste.
    if [ ! -e "$stand/android-menue-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.android";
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
        print(da ? "ANDROID-OK" : "ANDROID-FEHLT");
      ''} 2>&1)" || true
      echo "Android-Menü: $ausgabe"
      case "$ausgabe" in *ANDROID-OK*) touch "$stand/android-menue-v1" ;; esac
    fi
    ''}
    # KI-Menü (7.12., Patrick): nur noch im Dock, NICHT mehr neben der Uhr.
    # Einmal aus dem Symbolbereich (und ggf. aus der Leiste) nehmen.
    if [ ! -e "$stand/ki-menue-raus-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.ki";
        var weg = 0;
        function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
        panels().forEach(function (p) {
          p.widgets(typ).forEach(function (w) { w.remove(); weg++; });
          p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
            var c = desktopById(t.readConfig("SystrayContainmentId"));
            if (!c) { return; }
            c.widgets(typ).forEach(function (w) { w.remove(); weg++; });
            c.currentConfigGroup = ["General"];
            ["extraItems", "shownItems", "hiddenItems"].forEach(function (n) {
              c.writeConfig(n, liste(c, n).filter(function (x) { return x !== typ; }));
            });
            c.reloadConfig();
          });
        });
        print("KI-RAUS-OK " + weg);
      ''} 2>&1)" || true
      echo "KI-Menü neben der Uhr entfernt: $ausgabe"
      case "$ausgabe" in *KI-RAUS-OK*) touch "$stand/ki-menue-raus-v1" ;; esac
    fi
    # Uhren v8: Die Berliner Uhr vom Schreibtisch nehmen (deutsche Zeit steht schon
    # unten rechts in der Leiste), wenn sie nicht mehr in schreibtischUhren steht.
    # Danach die übrigen Uhren gleich groß und genau mittig setzen und das merken.
    if [ ! -e "$stand/uhren-v8" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var zonen = ${builtins.toJSON uhren};
        var weg = 0;
        if (zonen.indexOf("Europe/Berlin") < 0) {
          desktops().forEach(function (dd) {
            dd.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
              w.currentConfigGroup = ["Appearance"];
              if (String(w.readConfig("lastSelectedTimezone", "")) == "Europe/Berlin") { w.remove(); weg++; }
            });
          });
        }
        print("UHREN-OK " + weg + " entfernt");
      ''} 2>&1)" || true
      echo "Uhren: $ausgabe"
      case "$ausgabe" in *UHREN-OK*)
        ${uhrenAusrichten}/bin/clocks-align || true
        touch "$stand/uhren-v8" ;;
      esac
    fi
    # Uhren v10: Schreibtisch-Uhren, die nicht (mehr) in schreibtischUhren stehen,
    # vom Schreibtisch nehmen. Die Städte stehen dann in der Uhr unten rechts
    # (Liste weltuhren, ein Klick auf die Uhr zeigt sie).
    if [ ! -e "$stand/uhren-v10-${builtins.hashString "md5" (builtins.toJSON uhren)}" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var zonen = ${builtins.toJSON uhren};
        var weg = 0;
        desktops().forEach(function (dd) {
          dd.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
            w.currentConfigGroup = ["Appearance"];
            if (zonen.indexOf(String(w.readConfig("lastSelectedTimezone", ""))) < 0) { w.remove(); weg++; }
          });
        });
        print("UHREN-OK " + weg + " entfernt");
      ''} 2>&1)" || true
      echo "Schreibtisch-Uhren: $ausgabe"
      case "$ausgabe" in *UHREN-OK*)
        ${uhrenAusrichten}/bin/clocks-align >/dev/null 2>&1 || true
        touch "$stand/uhren-v10-${builtins.hashString "md5" (builtins.toJSON uhren)}" ;;
      esac
    fi
    ${lib.optionalString (e.eigeneUhr or true) ''
    # Eigene Uhr (org.nixosconfig.uhr) an die Stelle der KDE-Uhr in der Leiste setzen.
    # Übernimmt die Städte aus weltuhren und die selbst hinzugefügten Zeitzonen der alten
    # Uhr, dazu den Wetter-Ort aus dem Wetter-Widget (nie angezeigt). Einmal.
    if [ ! -e "$stand/eigene-uhr-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.uhr";
        var staedte = ${builtins.toJSON e.weltuhren};
        // Wetter-Ort aus dem Wetter-Widget übernehmen
        var lage = "";
        desktops().forEach(function (dd) {
          dd.widgets("org.nixosconfig.wetter").forEach(function (w) {
            w.currentConfigGroup = ["General"];
            var l = String(w.readConfig("lage", ""));
            if (l && !lage) lage = l;
          });
        });
        var n = 0, schon = 0;
        panels().forEach(function (p) {
          if (p.widgets(typ).length > 0) { schon++; return; }
          p.widgets("org.kde.plasma.digitalclock").forEach(function (alt) {
            alt.currentConfigGroup = ["Appearance"];
            var z = alt.readConfig("selectedTimeZones", "");
            z = (typeof z === "string") ? (z ? z.split(",") : []) : z;
            var liste = staedte.slice();
            z.forEach(function (x) { if (x && x != "Local" && x != "Europe/Berlin" && liste.indexOf(x) < 0) liste.push(x); });
            var stelle = -1;
            try { stelle = alt.index; } catch (e) { }
            var neu = p.addWidget(typ);
            if (!neu) return;
            neu.currentConfigGroup = ["General"];
            neu.writeConfig("zonen", liste);
            if (lage) neu.writeConfig("lage", lage);
            neu.reloadConfig();
            // an die alte Stelle (direkt rechts neben den Symbolen) setzen
            var gesetzt = false;
            if (typeof stelle === "number" && stelle >= 0) {
              try { neu.index = stelle; gesetzt = true; } catch (e) { }
            }
            if (!gesetzt) {
              try {
                p.currentConfigGroup = ["General"];
                var ordnung = String(p.readConfig("AppletOrder", "")).split(";").filter(function (x) { return x; });
                var i = ordnung.indexOf(String(alt.id));
                if (i >= 0) {
                  ordnung = ordnung.filter(function (x) { return x != String(neu.id); });
                  ordnung.splice(ordnung.indexOf(String(alt.id)), 0, String(neu.id));
                  p.writeConfig("AppletOrder", ordnung.join(";"));
                }
              } catch (e) { print(e); }
            }
            alt.remove();
            n++;
          });
        });
        print("UHR-OK " + n + " ersetzt, " + schon + " schon da");
      ''} 2>&1)" || true
      echo "Eigene Uhr: $ausgabe"
      case "$ausgabe" in *"UHR-OK 0 ersetzt, 0 schon"*) ;; *UHR-OK*) touch "$stand/eigene-uhr-v1" ;; esac
    fi
    ''}
    # Uhren v9: einmal neu mittig ausrichten, auch wenn die Berliner Uhr schon von
    # Hand entfernt wurde (sonst bleibt an ihrer Stelle eine Lücke)
    if [ -e "$stand/uhren-v8" ] && [ ! -e "$stand/uhren-v9" ]; then
      ${uhrenAusrichten}/bin/clocks-align && touch "$stand/uhren-v9"
    fi
    ${lib.optionalString (e.aufnahmeMenue or true) ''
    # Aufnahme-Menü: einmal in den Symbolbereich neben der Uhr setzen (immer sichtbar).
    # Gibt es keinen Symbolbereich, kommt es als eigenes Symbol in die Leiste.
    if [ ! -e "$stand/aufnahme-menue-v1" ]; then
      ausgabe="$(${skriptAusfuehren ''
        var typ = "org.nixosconfig.aufnahme";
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
        print(da ? "AUFNAHME-OK" : "AUFNAHME-FEHLT");
      ''} 2>&1)" || true
      echo "Aufnahme-Menü: $ausgabe"
      case "$ausgabe" in *AUFNAHME-OK*) touch "$stand/aufnahme-menue-v1" ;; esac
    fi
    ''}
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

in
lib.mkIf (e.desktop == "kde") {
  # desktop-log: sammelt alles zur Befehls-Notiz/Schreibtisch-Einrichtung
  # → Dokumente/desktop-log.txt und Zwischenablage (zum Einfügen im Chat)
  environment.systemPackages = [
    uhrenAusrichten
    layoutSpeichern
    layoutWiederherstellen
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
          grep -n 'noteId\|plugin=org.kde.plasma.notes\|plugin=org.nixosconfig' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>&1 || true
          echo "--- Befehls-Widget: Fehlermeldungen von Plasma ---"
          ls -la /run/current-system/sw/share/plasma/plasmoids/org.nixosconfig.befehle/contents/ui 2>&1 || true
          journalctl --user -b --no-pager -o short 2>&1 | grep -iE 'befehle|Notiz\.qml|inhalt\.js' | tail -n 40 || true
        } > "$ziel" 2>&1
        wl-copy < "$ziel" 2>/dev/null || true
        echo "Gespeichert in $ziel und in die Zwischenablage kopiert. Einfach im Chat einfügen."
      '';
    })
  ];

  systemd.user.services.schreibtisch-einrichten = {
    description = "Papierkorb, Rechner, Befehls-Notiz, Claude-Symbol und Uhren auf den Schreibtisch";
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
