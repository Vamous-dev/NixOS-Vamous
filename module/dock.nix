# ──────────────────────────────────────────────────────────────────────
# Dock / Taskleiste: feste Programme (Liste "dockProgramme").
#   KDE:   genau in der Reihenfolge der Liste, deine eigenen dahinter.
#          Änderungen an der Liste gelten ab dem nächsten Anmelden.
#   GNOME: Favoriten im Dock (Dateien und Browser vorne, dann deine Liste).
# Programme, die (noch) nicht installiert sind, erscheinen erst danach.
# "abstand-1", "abstand-2" ... in der Liste = sichtbarer Trennstrich (nur KDE).
# HIER MUSST DU NICHTS ÄNDERN. Liste: dockProgramme in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  dockListe = e.dockProgramme;
  liste = map (p: "${p}.desktop") dockListe;
  # Trennstriche: unsichtbare Starter mit einem feinen senkrechten Strich als Symbol.
  # Ein Klick darauf tut nichts. Im Startmenü tauchen sie nicht auf.
  istAbstand = p: lib.hasPrefix "abstand-" p;
  abstaende = lib.filter istAbstand e.dockProgramme;
  abstandSymbol = pkgs.runCommand "dock-abstand-symbol" { } ''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/trading-symbole/nixos-dock-trenner.svg} $out/share/icons/hicolor/scalable/apps/nixos-dock-trenner.svg
  '';
  abstandStarter = map (id: pkgs.makeDesktopItem {
    name = id;
    desktopName = "Abstand";
    exec = "true";
    icon = "nixos-dock-trenner";
    noDisplay = true;
    startupNotify = false;
  }) abstaende;
  # Einträge, die frühere Versionen ins Dock gelegt haben (für den ersten Lauf)
  frueher = map (d: "applications:${d}.desktop") [
    "signal" "threema-desktop" "vesktop" "zapzap" "org.telegram.desktop" "org.kde.konsole"
    "com.obsproject.Studio" "helium" "proton-pass" "org.keepassxc.KeePassXC" "proton-mail-desktop"
    "arbeitsfenster" "proton-mail" "mullvad-browser" "webapp-loom" "webapp-kindle" "onlyoffice-desktopeditors"
    "codium" "webapp-x" "io.freetubeapp.FreeTube"
  ];
  kennung = builtins.hashString "sha256" (builtins.toJSON [ liste (e.leisteAusblenden or [ ]) ]);

  launcherListe = builtins.toJSON (map (d: "applications:${d}") liste);

  # dock-reset: bringt das Dock SOFORT in die Reihenfolge aus dockProgramme.
  #   dock-reset          → genau deine Liste, alles andere fliegt aus dem Dock
  #   (der Dienst beim Anmelden / nach system-apply ruft es mit --sanft auf:
  #    dann bleiben Symbole, die du selbst angeheftet hast, hinten dran)
  kdeSkript = pkgs.writeShellApplication {
    name = "dock-reset";
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused procps kdePackages.qttools kdePackages.kservice kdePackages.kconfig systemd ];
    text = ''
      sanft=0; nur_leiste=0; neustart=0
      [ "''${1:-}" = "--sanft" ] && sanft=1
      # --leiste: nur die Symbole neben der Uhr aufräumen (läuft nach dem Anmelden mehrmals,
      # weil Programme wie Bitwarden oder Claude ihr Symbol erst später anmelden)
      [ "''${1:-}" = "--leiste" ] && nur_leiste=1
      stand="$HOME/.local/state/nixos-config"
      merker="$stand/dock-${kennung}"
      mkdir -p "$stand"
      # Beim Anmelden nur einmal pro Listen-Version, dock-reset immer
      # Echte Programm-Symbole aus Sierra Chart/Ironbeam holen, sobald sie installiert sind
      # (vorher erst beim nächsten Start des Programms). Schnell, wenn schon erledigt.
      # Sierra-Starter früherer Versionen (falsches Bild, Zahl auf der Haupt-Instanz) weg;
      # trading-icons legt ihn gleich mit der Weltkugel neu an
      s="$HOME/.local/share/applications/sierrachart.desktop"
      if grep -qs 'icons/trading/sierrachart' "$s" && ! grep -qs 'sierrachart-v3.png' "$s"; then rm -f "$s"; fi
      # Nummern-Starter einer früheren Version (sierrachart-2 ...) gibt es nicht mehr
      rm -f "$HOME"/.local/share/applications/sierrachart-[0-9]*.desktop
      if [ "$nur_leiste" = 0 ] && [ -x /run/current-system/sw/bin/trading-icons ]; then
        /run/current-system/sw/bin/trading-icons || true
        kbuildsycoca6 >/dev/null 2>&1 || true
      fi
      if [ "$nur_leiste" = 0 ] && [ "$sanft" = 1 ] && [ -e "$merker" ]; then exit 0; fi

      # Ältere Versionen haben ein falsches Sierra-Chart-Symbol aus der .exe geholt.
      # Diese Kopie entfernen; beim nächsten Start von Sierra Chart wird das echte geholt.
      if grep -qs 'icons/trading/sierrachart.png' "$HOME/.local/share/applications/sierrachart.desktop"; then
        rm -f "$HOME/.local/share/applications/sierrachart.desktop" "$HOME/.local/share/icons/trading/sierrachart.png"
      fi
      # Spotify setzt seinen Fensternamen erst spät ("Spotify") und landete so als zweites
      # Symbol im Dock. Diese Zuordnung sagt der Leiste, dass es zu spotify.desktop gehört.
      kwriteconfig6 --file taskmanagerrulesrc --group Mapping --key Spotify spotify || true
      kwriteconfig6 --file taskmanagerrulesrc --group Mapping --key spotify spotify || true
      # Läuft Spotify gerade, fragt KWin nach seiner echten Fensterkennung und ordnet auch
      # die dem Dock-Symbol zu (sonst steht Spotify doppelt im Dock).
      spotify_zuordnen() {
        pgrep -x spotify >/dev/null 2>&1 || return 0
        local js id k
        js="$(mktemp --suffix=.js)"
        cat > "$js" <<'JS'
      const fenster = workspace.windowList ? workspace.windowList() : workspace.clientList();
      for (const w of fenster) {
        const t = [w.resourceClass, w.resourceName, w.desktopFileName].join("|");
        if (/spotify/i.test(t) && !/brave/i.test(t)) print("DOCKFENSTER|" + t);
      }
      JS
        qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript dockfenster >/dev/null 2>&1 || true
        id="$(qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$js" dockfenster 2>/dev/null || true)"
        if [ -n "$id" ]; then
          qdbus org.kde.KWin "/Scripting/Script$id" org.kde.kwin.Script.run >/dev/null 2>&1 \
            || qdbus org.kde.KWin "/$id" org.kde.kwin.Script.run >/dev/null 2>&1 || true
          sleep 1
          qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript dockfenster >/dev/null 2>&1 || true
        fi
        rm -f "$js"
        for k in $(journalctl --user --since "-20s" -o cat 2>/dev/null | grep -o 'DOCKFENSTER|[^ ]*' | cut -d'|' -f2- | tr '|' '\n' | sort -u); do
          [ -n "$k" ] && [ "$k" != spotify ] || continue
          echo "Spotify-Fenster heißt \"$k\" → gehört zum Dock-Symbol spotify"
          kwriteconfig6 --file taskmanagerrulesrc --group Mapping --key "$k" spotify || true
        done
      }
      spotify_zuordnen || true
      # Startmenü-Verzeichnis neu einlesen, sonst kennt die Leiste neue Starter
      # (Trennstriche, Android-Apps) noch nicht und lässt sie weg
      kbuildsycoca6 >/dev/null 2>&1 || true

      # Warten, bis die Leiste da ist (nach dem Anmelden oder einem Neustart der Oberfläche)
      for _ in $(seq 1 45); do
        qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
        sleep 2
      done

      # Symbole neben der Uhr ausblenden (Liste leisteAusblenden in einstellungen.nix).
      # Sie landen im kleinen Pfeil-Menü (^), sind also nicht weg: dort Rechtsklick →
      # "Immer anzeigen" holt eines zurück. Programme mit eigenem Tray-Symbol (z. B. Claude)
      # werden über ihren Namen gefunden, wenn sie gerade laufen.
      sni_wert() {
        local w
        if w="$(qdbus "$1" "$2" "org.kde.StatusNotifierItem.$3" 2>/dev/null)" && [ "''${w#Error}" = "$w" ]; then
          printf '%s' "$w"; return 0
        fi
        if w="$(qdbus "$1" "$2" org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierItem "$3" 2>/dev/null)" && [ "''${w#Error}" = "$w" ]; then
          printf '%s' "$w"; return 0
        fi
        return 0
      }
      leiste_aufraeumen() {
        local namen=${lib.escapeShellArg (builtins.toJSON (e.leisteAusblenden or [ ]))}
        [ "$namen" = "[]" ] && return 0
        local ids="" eintrag dienst pfad id titel pid comm app befehl
        for eintrag in $(qdbus org.kde.StatusNotifierWatcher /StatusNotifierWatcher \
            org.kde.StatusNotifierWatcher.RegisteredStatusNotifierItems 2>/dev/null | tr ',' ' '); do
          dienst="''${eintrag%%/*}"; pfad="/''${eintrag#*/}"
          [ "$pfad" = "/$eintrag" ] && pfad="/StatusNotifierItem"
          # Electron-Programme beantworten die einfache Abfrage nicht („UnknownMethod“),
          # dann über die allgemeine Eigenschaften-Abfrage, zuletzt aus dem Pfad
          id="$(sni_wert "$dienst" "$pfad" Id)"
          [ -n "$id" ] || id="''${pfad##*/}"
          titel="$(sni_wert "$dienst" "$pfad" Title)"
          # Welches Programm steckt dahinter? Electron-Programme (Bitwarden, Claude, Wave ...)
          # melden alle dieselbe Kennung chrome_status_icon_1. Plasma unterscheidet sie
          # inzwischen als „Kennung@Programm“, darum auch den Programmnamen ermitteln.
          pid="$(qdbus org.freedesktop.DBus / org.freedesktop.DBus.GetConnectionUnixProcessID "$dienst" 2>/dev/null || true)"
          comm=""; app=""; befehl=""
          if [ -n "$pid" ] && [ -r "/proc/$pid/comm" ]; then
            comm="$(cat "/proc/$pid/comm" 2>/dev/null || true)"
            befehl="$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null || true)"
            app="$(printf '%s' "$befehl" | grep -o '[^ /]*/[^ /]*\.asar' | head -n 1 | cut -d/ -f1 || true)"
            [ -n "$app" ] || app="$(printf '%s' "$comm" | sed 's/^\.//; s/-wrapped$//; s/-wrap$//')"
          fi
          [ -n "$id" ] && ids="$ids$id"$'\t'"$titel"$'\t'"$comm"$'\t'"$app"$'\t'"''${befehl//$'\t'/ }"$'\n'
        done
        local sni
        sni="$(printf '%s' "$ids" | ${pkgs.jq}/bin/jq -Rsc 'split("\n") | map(select(length > 0) | split("\t") | {id: .[0], titel: (.[1] // ""), comm: (.[2] // ""), app: (.[3] // ""), befehl: (.[4] // "")})')"
        # Zur Info: welche Programme gerade ein Symbol neben der Uhr haben
        if [ -n "$ids" ]; then
          echo "Symbole neben der Uhr gerade (Kennung / Name / Programm):"
          printf '%s' "$ids" | cut -f1,2,4 | sed 's/^/   /; s/\t/  \/  /g'
        fi
        local ergebnis
        ergebnis="$(qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
          var namen = '"$namen"';
          var sni = '"$sni"';
          // Gesuchte Namen → Kennungen in der Leiste. Teilen sich mehrere Programme eine
          // Kennung (Electron, z. B. Claude und Bitwarden), nur ausblenden, wenn ALLE davon
          // auf der Liste stehen (sonst würde ein gewünschtes Symbol mit verschwinden).
          function gesucht(s) {
            return namen.some(function (n) {
              var klein = n.toLowerCase();
              return [s.id, s.titel, s.comm, s.app].some(function (f) { return f.toLowerCase().indexOf(klein) >= 0; })
                || s.befehl.toLowerCase().indexOf("/" + klein) >= 0 || s.befehl.toLowerCase().indexOf("-" + klein) >= 0;
            });
          }
          var weg = namen.slice();
          var gefunden = [];
          function dazu(x) { if (x && weg.indexOf(x) < 0) weg.push(x); }
          sni.forEach(function (s) {
            if (!gesucht(s)) return;
            gefunden.push(s.titel || s.app || s.id);
            // Plasmas eigene Unterscheidung „Kennung@Programm“ (eindeutig je Programm)
            dazu(s.id + "@" + s.app);
            if (s.comm && !/\.asar/.test(s.befehl)) dazu(s.id + "@" + s.comm);
            // die nackte Kennung nur, wenn kein anderes (gewünschtes) Programm sie teilt
            if (sni.filter(function (x) { return x.id == s.id; }).every(gesucht)) dazu(s.id);
          });
          var entfernt = [];
          var geaendert = false;
          function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
          panels().forEach(function (p) {
            p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
              var c = desktopById(t.readConfig("SystrayContainmentId"));
              if (!c) { return; }
              // Miniprogramme, die ganz aus der Leiste sollen (nicht nur ins Pfeil-Menü)
              // (alles mit „contact“ im Namen: Kontakte aus Merkuro/KAddressBook)
              function rausDamit(x) { return /contact/i.test(x); }
              c.widgets().forEach(function (w) { if (rausDamit(w.type)) { entfernt.push(w.type); w.remove(); } });
              c.currentConfigGroup = ["General"];
              var extra = liste(c, "extraItems");
              extra.forEach(function (x) { if (rausDamit(x) && entfernt.indexOf(x) < 0) entfernt.push(x); });
              c.writeConfig("extraItems", extra.filter(function (x) { return !rausDamit(x); }));
              var bekannt = liste(c, "knownItems");
              if (bekannt.length) c.writeConfig("knownItems", bekannt.filter(function (x) { return !rausDamit(x); }));
              var zeigenAlt = liste(c, "shownItems");
              var zeigen = zeigenAlt.filter(function (x) { return weg.indexOf(x) < 0; });
              var versteckt = liste(c, "hiddenItems");
              var anzahlVorher = versteckt.length;
              weg.forEach(function (x) { if (versteckt.indexOf(x) < 0) versteckt.push(x); });
              if (zeigen.length != zeigenAlt.length || versteckt.length != anzahlVorher) geaendert = true;
              c.writeConfig("shownItems", zeigen);
              c.writeConfig("hiddenItems", versteckt);
              c.reloadConfig();
            });
          });
          if (entfernt.length) geaendert = true;
          print("LEISTE-OK|" + gefunden.join(", ") + "|" + entfernt.join(", ") + (geaendert ? "|NEU" : "|"));
        ' 2>&1)" || true
        case "$ergebnis" in
          *LEISTE-OK*)
            local gef ent
            gef="$(printf '%s' "$ergebnis" | sed -n 's/.*LEISTE-OK|\([^|]*\)|.*/\1/p')"
            ent="$(printf '%s' "$ergebnis" | sed -n 's/.*LEISTE-OK|[^|]*|\([^|]*\)|.*/\1/p')"
            case "$ergebnis" in *"|NEU"*) neustart=1 ;; esac
            if [ -n "$gef" ]; then echo "✅ Neben der Uhr ins Pfeil-Menü verschoben: $gef"
            else echo "ℹ️  Neben der Uhr: keines der auszublendenden Programme läuft gerade (wird beim nächsten Start ausgeblendet)"; fi
            [ -z "$ent" ] || echo "✅ Aus der Leiste entfernt: $ent" ;;
          *) echo "⚠️  Leiste neben der Uhr nicht erreichbar: $ergebnis" ;;
        esac
      }
      # Die Leiste übernimmt ausgeblendete Symbole und eine neue Anordnung zuverlässig erst
      # nach einem Neustart der Arbeitsfläche (dauert 2-3 Sekunden, Fenster bleiben offen).
      oberflaeche_neu() {
        [ "$neustart" = 1 ] || return 0
        echo "↻ Arbeitsfläche wird kurz neu geladen, damit die Leiste die Änderungen zeigt ..."
        systemctl --user restart plasma-plasmashell.service >/dev/null 2>&1 \
          || echo "⚠️  Neu laden ging nicht. Einmal ab- und wieder anmelden."
      }
      if [ "$nur_leiste" = 1 ]; then leiste_aufraeumen; oberflaeche_neu; exit 0; fi

      vorher_datei="$stand/dock-liste.json"
      vorher="$(cat "$vorher_datei" 2>/dev/null || echo '${builtins.toJSON frueher}')"
      ausgabe="$(qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
        var neu = ${launcherListe};
        var vorher = '"$vorher"';
        var sanft = '"$sanft"' == 1;
        var anzahl = 0;
        panels().forEach(function (p) {
          p.widgets().forEach(function (w) {
            if (w.type != "org.kde.plasma.icontasks" && w.type != "org.kde.plasma.taskmanager") return;
            w.currentConfigGroup = ["General"];
            var alt = w.readConfig("launchers", "");
            alt = (typeof alt === "string") ? (alt ? alt.split(",") : []) : alt;
            // Unsere Reihenfolge zuerst; sanft: deine eigenen Einträge dahinter
            var liste = neu.slice();
            if (sanft) {
              alt.forEach(function (n) {
                // Sierra-Instanzen 2, 3 ... nie fest anheften (erscheinen nur, solange sie laufen)
                if (/sierrachart(_64_[0-9]+\.exe|-[0-9]+)\.desktop$/.test(n)) return;
                if (liste.indexOf(n) < 0 && vorher.indexOf(n) < 0) liste.push(n);
              });
            }
            w.writeConfig("launchers", liste);
            // Laufende Programme auf ihrem Dock-Symbol zeigen, nicht als zweites Symbol daneben
            w.writeConfig("separateLaunchers", false);
            w.writeConfig("groupingStrategy", 1);
            w.reloadConfig();
            anzahl++;
          });
        });
        print("DOCK-OK " + anzahl);
      ' 2>&1)" || true
      leiste_aufraeumen
      ${lib.optionalString (e.eigeneUhr or true) ''
      # Leiste in drei Teile: links das Dock, in der Mitte Datum und Uhrzeit, rechts der Rest.
      # Zwei dehnbare Abstandhalter links und rechts der Uhr halten sie genau in der Mitte.
      # Steht noch die KDE-Uhr da, wird sie hier gleich durch unsere ersetzt.
      uhr_mitte() {
        qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
        var typ = "org.nixosconfig.uhr";
        var staedte = ${builtins.toJSON (e.weltuhren or [ ])};
        var lage = "";
        desktops().forEach(function (dd) {
          dd.widgets("org.nixosconfig.wetter").forEach(function (w) {
            w.currentConfigGroup = ["General"];
            var l = String(w.readConfig("lage", ""));
            if (l && !lage) lage = l;
          });
        });
        var meldung = [];
        panels().forEach(function (p) {
          var ws = p.widgets();
          var dock = ws.filter(function (w) { return w.type == "org.kde.plasma.icontasks" || w.type == "org.kde.plasma.taskmanager"; })[0];
          if (!dock) return;
          var uhr = ws.filter(function (w) { return w.type == typ; })[0];
          var kde = ws.filter(function (w) { return w.type == "org.kde.plasma.digitalclock"; })[0];
          if (!uhr && kde) {
            var neu = p.addWidget(typ);
            if (neu) {
              kde.currentConfigGroup = ["Appearance"];
              var z = kde.readConfig("selectedTimeZones", "");
              z = (typeof z === "string") ? (z ? z.split(",") : []) : z;
              var liste = staedte.slice();
              z.forEach(function (x) { if (x && x != "Local" && x != "Europe/Berlin" && liste.indexOf(x) < 0) liste.push(x); });
              neu.currentConfigGroup = ["General"];
              neu.writeConfig("zonen", liste);
              if (lage) neu.writeConfig("lage", lage);
              neu.reloadConfig();
              kde.remove();
              uhr = neu;
              meldung.push("UHR-NEU");
            } else {
              meldung.push("UHR-FEHLT");
              uhr = kde;
            }
          }
          if (!uhr) uhr = kde;
          if (!uhr) return;
          ws = p.widgets();
          p.currentConfigGroup = ["General"];
          var ordnung = String(p.readConfig("AppletOrder", "")).split(";");
          function stelle(w) {
            var i = ordnung.indexOf(String(w.id));
            if (i >= 0) return i;
            return (typeof w.index === "number") ? 1000 + w.index : 2000 + Number(w.id);
          }
          var sortiert = ws.slice().sort(function (a, b) { return stelle(a) - stelle(b); });
          var abst = sortiert.filter(function (w) { return w.type == "org.kde.plasma.panelspacer"; });
          var rest = sortiert.filter(function (w) { return w.type != "org.kde.plasma.panelspacer" && w.id != uhr.id; });
          var pos = rest.indexOf(rest.filter(function (w) { return w.id == dock.id; })[0]);
          var ist = sortiert.map(function (w) { return w.id; });
          if (abst.length == 2) {
            var soll = rest.slice(0, pos + 1).map(function (w) { return w.id; })
              .concat([abst[0].id, uhr.id, abst[1].id])
              .concat(rest.slice(pos + 1).map(function (w) { return w.id; }));
            if (soll.join(";") == ist.join(";")) { meldung.push("MITTE-OK"); return; }
          }
          abst.forEach(function (w) { w.remove(); });
          var a1 = p.addWidget("org.kde.plasma.panelspacer");
          var a2 = p.addWidget("org.kde.plasma.panelspacer");
          [a1, a2].forEach(function (a) { a.currentConfigGroup = ["General"]; a.writeConfig("expanding", true); });
          var reihe = rest.slice(0, pos + 1).concat([a1, uhr, a2]).concat(rest.slice(pos + 1));
          reihe.forEach(function (w, i) { w.index = i; });
          p.currentConfigGroup = ["General"];
          p.writeConfig("AppletOrder", reihe.map(function (w) { return w.id; }).join(";"));
          p.reloadConfig();
          meldung.push("MITTE-NEU");
        });
        print("UHR|" + meldung.join(" "));
        ' 2>&1 || true
      }
      mitte="$(uhr_mitte)"
      case "$mitte" in
        *UHR-FEHLT*)
          # Plasma kennt unsere Uhr erst nach einem Neuladen (neu installiert): neu laden, nochmal
          echo "↻ Arbeitsfläche wird neu geladen, damit die neue Uhr verfügbar ist ..."
          systemctl --user restart plasma-plasmashell.service >/dev/null 2>&1 || true
          for _ in $(seq 1 30); do
            sleep 2
            qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
          done
          sleep 3
          mitte="$(uhr_mitte)" ;;
      esac
      case "$mitte" in *UHR-NEU*|*MITTE-NEU*) neustart=1 ;; esac
      case "$mitte" in
        *UHR-FEHLT*) echo "⚠️  Die neue Uhr ließ sich nicht einsetzen (KDE-Uhr bleibt, steht aber in der Mitte)" ;;
        *UHR-NEU*) echo "✅ Neue Uhr eingesetzt (groß, mit Städten, Wetter und Kalender)" ;;
      esac
      case "$mitte" in
        *MITTE-NEU*) echo "✅ Datum und Uhrzeit stehen jetzt in der Mitte der Leiste" ;;
        *MITTE-OK*) echo "✅ Datum und Uhrzeit: in der Mitte der Leiste" ;;
        *) echo "⚠️  Uhr in die Mitte setzen ging nicht: $mitte" ;;
      esac
      case "$mitte" in *UHR-NEU*) touch "$stand/eigene-uhr-v1" ;; esac
      ''}
      oberflaeche_neu
      case "$ausgabe" in
        *"DOCK-OK 0"*|"") echo "Dock: keine Taskleiste gefunden ($ausgabe)"; exit 1 ;;
        *DOCK-OK*)
          touch "$merker"
          echo '${launcherListe}' > "$vorher_datei"
          echo "✅ Dock neu geordnet: ${lib.concatStringsSep ", " (lib.filter (p: !(istAbstand p)) dockListe)}" ;;
        *) echo "Dock: Fehler: $ausgabe"; exit 1 ;;
      esac
    '';
  };
in
lib.mkMerge [
  (lib.mkIf (e.desktop == "kde" && e.dockProgramme != [ ]) {
    environment.systemPackages = [ kdeSkript ] ++ lib.optionals (abstaende != [ ]) ([ abstandSymbol ] ++ abstandStarter);
    systemd.user.services.dock-einrichten = {
      description = "Feste Programme in der Taskleiste";
      wantedBy = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 10"; # warten, bis die Taskleiste da ist
        ExecStart = "${kdeSkript}/bin/dock-reset --sanft";
      };
    };
    # Symbole neben der Uhr ausblenden: 1 und 4 Minuten nach dem Anmelden noch einmal,
    # denn Bitwarden, Claude & Co. melden ihr Symbol erst an, wenn sie gestartet sind.
    systemd.user.services.leiste-aufraeumen = {
      description = "Symbole neben der Uhr ausblenden (leisteAusblenden)";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${kdeSkript}/bin/dock-reset --leiste";
      };
    };
    systemd.user.timers.leiste-aufraeumen = {
      wantedBy = [ "graphical-session.target" ];
      timerConfig = {
        OnActiveSec = [ "1min" "4min" ];
        AccuracySec = "10s";
      };
    };
  })
  (lib.mkIf (e.desktop == "gnome" && e.dockProgramme != [ ]) {
    programs.dconf.profiles.user.databases = [
      {
        settings."org/gnome/shell".favorite-apps =
          lib.unique ([ "org.gnome.Nautilus.desktop" "brave-browser.desktop" ]
            ++ map (p: "${p}.desktop") (lib.filter (p: !(istAbstand p)) dockListe));
      }
    ];
  })
]
