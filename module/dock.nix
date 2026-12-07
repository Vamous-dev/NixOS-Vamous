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
  # Mehrere Sierra-Instanzen: "sierrachart" steht für alle (1, 2, 3 ... nebeneinander)
  dockListe = lib.concatMap (p:
    if p == "sierrachart" && (e.sierraInstanzen or 1) > 1
    then [ p ] ++ map (n: "sierrachart-${toString n}") (lib.range 2 (e.sierraInstanzen or 1))
    else [ p ]) e.dockProgramme;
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
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused procps kdePackages.qttools kdePackages.kservice kdePackages.kconfig ];
    text = ''
      sanft=0
      [ "''${1:-}" = "--sanft" ] && sanft=1
      stand="$HOME/.local/state/nixos-config"
      merker="$stand/dock-${kennung}"
      mkdir -p "$stand"
      # Beim Anmelden nur einmal pro Listen-Version, dock-reset immer
      if [ "$sanft" = 1 ] && [ -e "$merker" ]; then exit 0; fi

      # Ältere Versionen haben ein falsches Sierra-Chart-Symbol aus der .exe geholt.
      # Diese Kopie entfernen; beim nächsten Start von Sierra Chart wird das echte geholt.
      if grep -qs 'icons/trading/sierrachart.png' "$HOME/.local/share/applications/sierrachart.desktop"; then
        rm -f "$HOME/.local/share/applications/sierrachart.desktop" "$HOME/.local/share/icons/trading/sierrachart.png"
      fi
      # Spotify setzt seinen Fensternamen erst spät ("Spotify") und landete so als zweites
      # Symbol im Dock. Diese Zuordnung sagt der Leiste, dass es zu spotify.desktop gehört.
      kwriteconfig6 --file taskmanagerrulesrc --group Mapping --key Spotify spotify || true
      kwriteconfig6 --file taskmanagerrulesrc --group Mapping --key spotify spotify || true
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
      leiste_aufraeumen() {
        local namen=${lib.escapeShellArg (builtins.toJSON (e.leisteAusblenden or [ ]))}
        [ "$namen" = "[]" ] && return 0
        local ids="" eintrag dienst pfad id titel
        for eintrag in $(qdbus org.kde.StatusNotifierWatcher /StatusNotifierWatcher \
            org.kde.StatusNotifierWatcher.RegisteredStatusNotifierItems 2>/dev/null | tr ',' ' '); do
          dienst="''${eintrag%%/*}"; pfad="/''${eintrag#*/}"
          [ "$pfad" = "/$eintrag" ] && pfad="/StatusNotifierItem"
          id="$(qdbus "$dienst" "$pfad" org.kde.StatusNotifierItem.Id 2>/dev/null || true)"
          titel="$(qdbus "$dienst" "$pfad" org.kde.StatusNotifierItem.Title 2>/dev/null || true)"
          [ -n "$id" ] && ids="$ids$id"$'\t'"$titel"$'\n'
        done
        local sni
        sni="$(printf '%s' "$ids" | ${pkgs.jq}/bin/jq -Rsc 'split("\n") | map(select(length > 0) | split("\t") | {id: .[0], titel: (.[1] // "")})')"
        # Zur Info: welche Programme gerade ein Symbol neben der Uhr haben
        if [ -n "$ids" ]; then
          echo "Programme mit Symbol neben der Uhr (Kennung / Name):"
          printf '%s' "$ids" | sed 's/^/   /; s/\t/  \/  /'
        fi
        local ergebnis
        ergebnis="$(qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
          var namen = '"$namen"';
          var sni = '"$sni"';
          // Gesuchte Namen → Kennungen in der Leiste. Bei Tray-Programmen nur, wenn die
          // Kennung eindeutig ist (sonst würde z. B. Bitwarden mit verschwinden).
          var weg = [];
          namen.forEach(function (n) {
            weg.push(n);
            var klein = n.toLowerCase();
            sni.forEach(function (s) {
              var passt = s.id.toLowerCase().indexOf(klein) >= 0 || s.titel.toLowerCase().indexOf(klein) >= 0;
              var gleich = sni.filter(function (x) { return x.id == s.id; }).length;
              if (passt && gleich == 1 && weg.indexOf(s.id) < 0) weg.push(s.id);
            });
          });
          function liste(c, name) { return String(c.readConfig(name, "")).split(",").filter(function (x) { return x; }); }
          panels().forEach(function (p) {
            p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
              var c = desktopById(t.readConfig("SystrayContainmentId"));
              if (!c) { return; }
              c.currentConfigGroup = ["General"];
              var zeigen = liste(c, "shownItems").filter(function (x) { return weg.indexOf(x) < 0; });
              var versteckt = liste(c, "hiddenItems");
              weg.forEach(function (x) { if (versteckt.indexOf(x) < 0) versteckt.push(x); });
              c.writeConfig("shownItems", zeigen);
              c.writeConfig("hiddenItems", versteckt);
              c.reloadConfig();
            });
          });
          print("LEISTE-OK " + weg.join(" "));
        ' 2>&1)" || true
        echo "Leiste neben der Uhr: $ergebnis"
      }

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
              alt.forEach(function (n) { if (liste.indexOf(n) < 0 && vorher.indexOf(n) < 0) liste.push(n); });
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
      # Eigene Uhr: steht in der Leiste noch die KDE-Uhr, jetzt ersetzen (Schritt in
      # schreibtisch-einrichten, ersetzt nur, wo unsere Uhr noch fehlt)
      if [ "$sanft" = 0 ]; then
        rm -f "$stand/eigene-uhr-v1"
        systemctl --user start schreibtisch-einrichten.service >/dev/null 2>&1 || true
        echo "Uhr unten rechts: geprüft (Städte, Wetter, Kalender)"
      fi
      ''}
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
