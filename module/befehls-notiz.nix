# ──────────────────────────────────────────────────────────────────────
# Befehls-Notiz auf dem Schreibtisch (ersetzt die alte gelbe Haftnotiz).
# Eigenes kleines Plasma-Widget mit drei Tabs:
#   Befehle  – Suche, eigene To-dos zum Abhaken, Befehle mit Kopier-Knopf
#   Shortcuts – Tastenkürzel (KDE, Aufnahme, Sierra Chart) als Tastenkappen
#   Notizen  – freies Textfeld im Look von VS Code, speichert automatisch
#   Trades   – Überblick über die automatisch aufgenommenen Trades (module/aufnahme.nix)
# Neue Befehle trägst du unten in "abschnitte" ein, der Rest passiert von selbst.
# Die Sierra-Kürzel kommen privat aus persoenlich.nix (sierraKuerzel).
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  sierra = e.sierraKuerzel or [ ];

  # { befehl = "..."; text = "..."; } → Befehl mit Kopier-Knopf
  # { taste = "Meta+S"; text = "..."; } → Tasten
  # { text = "..."; }                  → nur Text (<b>fett</b> geht)
  # tab = 1 → Abschnitt steht im Tab "Shortcuts" statt "Befehle"
  # Einträge zu ausgeschalteten Programmen (z.B. Sierra Chart auf einem PC ohne Trading)
  # werden unten automatisch weggelassen, leere Abschnitte ebenso.
  alleAbschnitte = [
    {
      titel = "Update und System";
      hinweis = "im Terminal";
      eintraege = [
        { befehl = "config-update"; text = "neue Version holen (von GitHub), bauen und anwenden"; }
        { befehl = "system-apply"; text = "eigene Änderung an den Einstellungen anwenden"; }
        { befehl = "system-settings"; text = "Einstellungen im Editor öffnen"; }
        { befehl = "system-test"; text = "Änderung nur zur Probe bauen"; }
        { befehl = "system-discard"; text = "nicht angewendete Änderung wegwerfen"; }
        { befehl = "system-rollback"; text = "zurück zur letzten Version"; }
        { befehl = "system-update"; text = "neueste Programme und Sicherheits-Updates"; }
        { befehl = "system-help"; text = "alle Befehle"; }
        { befehl = "system-health"; text = "Gesundheitscheck"; }
        { befehl = "system-log"; text = "was zuletzt geändert wurde"; }
        { befehl = "system-backup"; text = "Sicherung auf GitHub"; }
        { befehl = "system-cleanup"; text = "Platz schaffen"; }
        { befehl = "zip-cleanup"; text = "alte ZIPs weg"; }
        { befehl = "folders"; text = "was liegt wo"; }
        { befehl = "scripts-folder"; text = "Dokumente/Skripte: jedes Skript mit Erklärung"; }
        { befehl = "desktop-switch"; text = "Oberfläche wechseln: plasma / gnome / cosmic"; }
        { befehl = "language-switch"; text = "Schreibtisch auf Englisch oder Deutsch"; }
      ];
    }
    {
      titel = "Trading";
      eintraege = [
        { befehl = "sierrachart-start"; text = "Sierra Chart starten"; }
        { befehl = "sierrachart-stop"; text = "Sierra Chart hängt: ganz beenden"; }
        { befehl = "sierrachart-only"; text = "alle Fenster außer Sierra Chart minimieren"; }
        { befehl = "sierrachart-backup"; text = "Chartbooks und Einstellungen sichern"; }
        { befehl = "ironbeam-start"; text = "Ironbeam starten"; }
        { befehl = "ironbeam-stop"; text = "Ironbeam hängt: ganz beenden"; }
        { befehl = "trading-icons"; text = "echte Symbole für Sierra Chart und Ironbeam holen"; }
        { befehl = "trading-log"; text = "Sierra/Ironbeam-Fehler sammeln (kopiert)"; }
        { befehl = "cme-log"; text = "CME-Widget-Fehler sammeln (kopiert)"; }
        { befehl = "trade-sound choose"; text = "Ton der Trade-Videos: Ausgang wählen"; }
        { befehl = "cme-liquidity"; text = "CME Liquidity Tool live (ES, 100, Cost To Trade)"; }
        { befehl = "cme-refresh"; text = "CME-Werte fürs Widget jetzt holen"; }
      ];
    }
    {
      titel = "Schreibtisch, Dock und Widgets";
      eintraege = [
        { befehl = "desktop-save-layout"; text = "Anordnung der Miniprogramme merken (je Monitor), kommt bei jeder Anmeldung wieder"; }
        { befehl = "desktop-restore-layout"; text = "Miniprogramme zurück an die gemerkte Stelle"; }
        { befehl = "desktop-show-layout"; text = "welcher Monitor hängt wo, was ist gemerkt"; }
        { befehl = "clocks-align"; text = "Uhren oben exakt gleich ausrichten (und merken)"; }
        { befehl = "dock-reset"; text = "Dock sofort in die feste Reihenfolge bringen"; }
        { befehl = "desktop-repair"; text = "Leiste/Arbeitsfläche weg? Holt sie zurück (mit Sicherung)"; }
        { befehl = "widgets-reload"; text = "Leiste und Miniprogramme neu laden"; }
        { befehl = "wallpaper-dynamic list"; text = "Hintergründe, die dem Sonnenstand folgen"; }
        { befehl = "wallpaper-mode chart"; text = "Hintergrund: BTC-Chart, rotate = Bilder im Wechsel, next = nächstes"; }
        { befehl = "wallpaper-shuffle"; text = "zufälliges Bild auf allen Bildschirmen"; }
        { befehl = "theme-switch"; text = "Design wechseln"; }
        { befehl = "spotify-login"; text = "Spotify-Menü einmal anmelden (spielt dann ohne Fenster)"; }
        { befehl = "calendar-link"; text = "nur GNOME: Proton-Kalender-Link eintragen"; }
        { befehl = "desktop-log"; text = "Schreibtisch/Notiz-Fehler sammeln (kopiert)"; }
      ];
    }
    {
      titel = "Hitze, Leistung und Netz";
      eintraege = [
        { befehl = "heat-watch"; text = "CPU-Temperatur als Kurve (Wave-Knopf „Hitze“)"; }
        { befehl = "heat-report"; text = "PC heiß? Bericht für Claude (kopiert), auch Klick auf die Meldung"; }
        { befehl = "heat-week"; text = "Hitze-Woche: Bericht der letzten 7 Tage (kopiert)"; }
        { befehl = "net-watch"; text = "Ping und Download/Upload live (Wave-Knopf „Netz“)"; }
        { befehl = "game-performance "; text = "Programm dahinter: startet es mit Höchstleistung"; }
      ];
    }
    {
      titel = "Notizen, Claude und KI";
      eintraege = [
        { befehl = "note"; text = "Notizen im Editor"; }
        { befehl = "notes-connect"; text = "Notizen-Tab einmal mit Standard Notes verbinden (Handy)"; }
        { befehl = "notes-sync status"; text = "Stand des Abgleichs mit Standard Notes zeigen"; }
        { befehl = "claude"; text = "Claude nur in Dokumente (+ Sierra-Ordner)"; }
        { befehl = "terminal-claude"; text = "Claude im eigenen Terminal, ebenso nur Dokumente"; }
        { befehl = "pc-customize"; text = "Claude passt den PC an"; }
        { befehl = "claude-memory"; text = "Claude im Obsidian-Tresor (kennt alle Chats)"; }
        { befehl = "claude-export-import"; text = "neuesten Claude-Export zu Obsidian-Notizen machen"; }
        { text = "<b>Dokumente/Obsidian</b> – alle Claude-Chats, Projekte, Gedächtnis, Artefakte"; }
        { befehl = "ai-app list"; text = "KI-Assistenten des KI-Menüs zeigen, öffnen: ai-app open grok"; }
      ];
    }
    {
      titel = "Programme und Helfer";
      eintraege = [
        { befehl = "work-window"; text = "Arbeitsfenster (Terminal, Claude, Notizen, X)"; }
        { befehl = "arrange-windows"; text = "Fenster anordnen"; }
        { befehl = "dictate"; text = "Diktieren an/aus (auch Meta+H), Deutsch + Englisch, offline"; }
        { befehl = "terminal-original"; text = "Konsole"; }
        { befehl = "wave-log"; text = "Wave-Fehler sammeln"; }
        { befehl = "youtube-window"; text = "YouTube im eigenen Fenster, Werbung geblockt (Link dahinter möglich)"; }
        { befehl = "video "; text = "Link dahinter einfügen – Video in mpv"; }
        { befehl = "freetube-repair"; text = "FreeTube neu holen und Cache leeren (YouTube sperrt FreeTube oft, dann youtube-window)"; }
        { befehl = "translator-repair"; text = "Übersetzer meldet „rate limited“"; }
      ];
    }
    {
      titel = "Android und Kindle";
      eintraege = [
        { befehl = "kindle"; text = "Kindle-App mit Büchern und PDFs"; }
        { befehl = "kindle-usb"; text = "PDFs vom angesteckten Kindle kopieren"; }
        { befehl = "android-apps"; text = "installierte Android-Apps zeigen und starten"; }
        { befehl = "android-install "; text = "APK-Datei dahinter: Android-App installieren"; }
        { befehl = "android-paste"; text = "Zwischenablage in die Android-App tippen"; }
        { befehl = "android-fix"; text = "Android-Tastatur und Sprache richten"; }
      ];
    }
    {
      titel = "Festplatte und Rettung";
      eintraege = [
        { befehl = "disk-check"; text = "ist die Festplatte verschlüsselt"; }
        { befehl = "disk-recovery-key"; text = "zusätzlichen Notfallschlüssel anlegen"; }
        { befehl = "emergency-access"; text = "Notfall-Passwort"; }
        { befehl = "rescue-usb-build"; text = "Rettungs-Stick bauen"; }
        { befehl = "installer-usb-build"; text = "Installations-Stick für ein Gerät bauen (z.B. für einen Freund)"; }
      ];
    }
    # ── Tab "Shortcuts" (tab = 1) ──
    {
      titel = "Aufnahme";
      tab = 1;
      eintraege = [
        { taste = "Alt+S"; text = "Screenshot"; }
        { taste = "Meta+Umschalt+R"; text = "Video (Bereich, nochmal = Stopp)"; }
        { taste = "Meta+Alt+R"; text = "Video (ganzer Bildschirm)"; }
        { taste = "Meta+D"; text = "Schreibtisch zeigen"; }
        { text = "<b>Aufnahme-Symbol neben der Uhr</b>: Klick = aufnehmen, nochmal = Stopp"; }
        { taste = "Meta+H"; text = "Diktieren"; }
      ];
    }
    {
      titel = "Übersetzen und Text";
      tab = 1;
      eintraege = [
        { taste = "Meta+Y"; text = "übersetzen"; }
        { taste = "Meta+Umschalt+Y"; text = "im Chat Deutsch tippen → wird Englisch (dann Enter)"; }
        { taste = "Meta+Strg+V"; text = "Text in Android-App (Kindle) einfügen"; }
        { taste = "Meta+V"; text = "Zwischenablage-Verlauf"; }
        { taste = "Meta+."; text = "Emojis"; }
      ];
    }
    {
      titel = "Programme";
      tab = 1;
      eintraege = [
        { taste = "Meta+A"; text = "Arbeitsfenster"; }
        { taste = "Meta+B"; text = "Brave"; }
        { taste = "Meta+S"; text = "Sierra Chart"; }
        { taste = "Meta+Esc"; text = "nur Sierra Chart"; }
        { taste = "Meta+E"; text = "Dateien"; }
        { taste = "Strg+Alt+T"; text = "Konsole"; }
        { taste = "Strg+Esc"; text = "Systemmonitor"; }
      ];
    }
    {
      titel = "Fenster";
      tab = 1;
      eintraege = [
        { taste = "Meta+G"; text = "Fenster anordnen"; }
        { taste = "Meta+Pfeil"; text = "Fenster an Rand"; }
        { taste = "Meta+W"; text = "alle Fenster"; }
        { taste = "Meta+L"; text = "sperren"; }
      ];
    }
    {
      titel = "Notfall";
      eintraege = [
        { text = "Rettungsstick, <b>RETTUNG.md</b> auf GitHub"; }
        { text = "Anmeldename: <b>${lib.escapeXML e.benutzername}</b>"; }
      ];
    }
  ] ++ lib.optional (sierra != [ ]) {
    titel = "Sierra Chart";
    tab = 1;
    eintraege = map (k: { taste = k.taste; text = lib.escapeXML k.aktion; }) sierra;
  };

  an = n: e.${n} or false;
  eigeneTasten = map (t: t.taste) (e.tastenkuerzel or [ ]);
  # Befehl (Anfang) → nur zeigen, wenn der Schalter an ist
  befehlNoetig = [
    { a = "sierrachart-"; ok = an "sierraChart"; }
    { a = "ironbeam-"; ok = an "ironbeam"; }
    { a = "trading-"; ok = an "sierraChart" || an "ironbeam"; }
    { a = "cme-"; ok = an "cmeLiquiditaet"; }
    { a = "trade-sound"; ok = an "tradeAufnahmeTon"; }
    { a = "heat-week"; ok = an "hitzeAufzeichnung"; }
    { a = "notes-"; ok = an "standardNotes" || an "notizenAbgleich"; }
    { a = "calendar-link"; ok = an "kalenderWidget"; }
    { a = "spotify-login"; ok = an "spotifyMenue"; }
    { a = "wallpaper-mode chart"; ok = an "btcChart"; }
    { a = "freetube-"; ok = an "freetube"; }
    { a = "youtube-window"; ok = an "youtubeFenster"; }
    { a = "kindle"; ok = an "kindleApp"; }
    { a = "android-"; ok = an "androidMenue" || an "kindleApp"; }
    { a = "dictate"; ok = an "handy"; }
  ];
  tasteNoetig = {
    "Meta+S" = builtins.elem "Meta+S" eigeneTasten;
    "Meta+Esc" = builtins.elem "Meta+Esc" eigeneTasten;
    "Meta+A" = builtins.elem "Meta+A" eigeneTasten;
    "Meta+B" = builtins.elem "Meta+B" eigeneTasten;
    "Meta+Y" = builtins.elem "Meta+Y" eigeneTasten;
    "Meta+Umschalt+Y" = builtins.elem "Meta+Shift+Y" eigeneTasten;
    "Meta+G" = builtins.elem "Meta+G" eigeneTasten;
    "Meta+H" = an "handy";
    "Meta+Strg+V" = an "androidMenue" || an "kindleApp";
  };
  eintragOk = x:
    if x ? befehl then lib.all (r: !(lib.hasPrefix r.a x.befehl) || r.ok) befehlNoetig
    else if x ? taste then tasteNoetig.${x.taste} or true
    else true;
  abschnitte = lib.filter (a: a.eintraege != [ ])
    (map (a: a // { eintraege = lib.filter eintragOk a.eintraege; }) alleAbschnitte);

  inhalt = pkgs.writeText "inhalt.js" ''
    .pragma library
    var abschnitte = ${builtins.toJSON abschnitte};
  '';

  widget = pkgs.runCommand "befehls-notiz" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.befehle
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/befehls-notiz/metadata.json} $ziel/metadata.json
    cp ${../pakete/befehls-notiz/ui}/*.qml $ziel/contents/ui/
    cp ${../pakete/befehls-notiz/config/main.xml} $ziel/contents/config/main.xml
    cp ${inhalt} $ziel/contents/ui/inhalt.js
  '';
  # Plasma lädt ein geändertes Widget erst nach einem Neustart der Arbeitsfläche.
  # widgets-reload startet sie neu, aber nur wenn sich eines unserer Widgets
  # (org.nixosconfig.*) seit dem letzten Mal geändert hat. system-apply ruft es auf.
  # Fenster und Programme bleiben offen, nur Leiste und Schreibtisch blinken kurz.
  neuLaden = pkgs.writeShellApplication {
    name = "widgets-reload";
    runtimeInputs = with pkgs; [ coreutils findutils systemd procps ];
    text = ''
      stand="$HOME/.local/state/nixos-config"
      mkdir -p "$stand"
      jetzt="$(find -L /run/current-system/sw/share/plasma/plasmoids -path '*/org.nixosconfig.*' -type f -print0 2>/dev/null | sort -z | xargs -0 -r sha256sum | sha256sum | cut -c1-16)"
      vorher="$(cat "$stand/widgets-stand" 2>/dev/null || true)"
      echo "$jetzt" > "$stand/widgets-stand"
      # nur merken: beim Anmelden lädt Plasma sowieso alles frisch
      [ "''${1:-}" = "--merken" ] && exit 0
      if [ "$jetzt" = "$vorher" ] && [ "''${1:-}" != "--immer" ]; then
        exit 0
      fi
      pgrep -u "$(id -u)" -f '(^|/)\.?plasmashell(-wrapped)?( |$)' >/dev/null || exit 0
      echo "Desktop widgets changed: restarting the desktop shell (windows stay open) ..."
      ${pkgs.callPackage ../pakete/desktop-repair.nix { }}/bin/desktop-repair --restart || true
    '';
  };

  # ── Versuch: Notizen-Tab ↔ Standard Notes (Schalter notizenAbgleich) ──
  # Der Tab "Notizen" gleicht sich im Hintergrund mit EINER Notiz in Standard Notes
  # ab (Titel "PC-Notizblock"), damit sie auch auf dem Handy steht. Andere Notizen
  # werden nie angefasst, gelöscht wird nie. Einschalten: notes-sync-on, dann einmal
  # notes-connect (Anmeldung). Ausschalten: notes-sync-off.
  abgleichAn = e.notizenAbgleich or false;
  snCli = pkgs.callPackage ../pakete/sn-cli.nix { };
  abgleich = pkgs.writers.writePython3Bin "notizen-abgleich" { flakeIgnore = [ "E501" "W503" ]; }
    (builtins.replaceStrings [ ''"NOTIZEN_SN", "sn")'' ] [ ''"NOTIZEN_SN", "${snCli}/bin/sn")'' ]
      (builtins.readFile ../werkzeuge/notizen-abgleich.py));
  verbinden = pkgs.writeShellApplication {
    name = "notes-connect";
    runtimeInputs = [ snCli pkgs.coreutils ];
    text = ''
      datei="$HOME/.config/nixos-config/standardnotes-session"
      mkdir -p "$(dirname "$datei")"
      umask 077
      if [ "''${1:-}" = "--remove" ]; then
        sn --session-file "$datei" session --remove || true
        rm -f "$datei"
        echo "Abgemeldet. Der Notizen-Tab gleicht nicht mehr ab."
        exit 0
      fi
      echo "Anmeldung bei Standard Notes für den Notizen-Tab."
      echo "Gib die E-Mail und das Passwort deines Standard-Notes-Kontos ein."
      echo "Die Anmeldung bleibt nur auf diesem PC ($datei)."
      echo
      sn --session-file "$datei" session --add
      chmod 600 "$datei" 2>/dev/null || true
      echo
      if sn --session-file "$datei" session --status; then
        echo
        echo "Fertig. Öffne den Tab Notizen. Unten in der blauen Leiste steht dann"
        echo "\"Standard Notes ✓\" und in Standard Notes erscheint die Notiz \"PC-Notizblock\"."
      else
        echo "Die Anmeldung hat nicht geklappt. Bitte die Meldung oben an Claude schicken."
        exit 1
      fi
    '';
  };
  # Schaltet den Versuch ein oder aus (ändert nur die Zeile notizenAbgleich in
  # einstellungen.nix und wendet an). Scheitert das Einschalten, wird zurückgestellt.
  schalter = name: wert: pkgs.writeShellApplication {
    inherit name;
    runtimeInputs = with pkgs; [ gnused gnugrep coreutils ];
    text = ''
      datei="''${NIXOS_KONFIG:-$HOME/nixos-config}/einstellungen.nix"
      if ! grep -qE '^\s*notizenAbgleich = (true|false);' "$datei"; then
        echo "In $datei fehlt die Zeile notizenAbgleich. Bitte Claude Bescheid geben."
        exit 1
      fi
      sed -i -E 's/^(\s*notizenAbgleich = )(true|false);/\1${wert};/' "$datei"
      if system-apply "Notes sync with Standard Notes: ${wert}"; then
        ${if wert == "true" then ''
        echo
        echo "Eingeschaltet. Jetzt einmal anmelden mit:  notes-connect"
        '' else ''
        echo
        echo "Ausgeschaltet. Deine Notizen im Tab und in Standard Notes bleiben, wie sie sind."
        ''}
      else
        ${lib.optionalString (wert == "true") ''
        sed -i -E 's/^(\s*notizenAbgleich = )(true|false);/\1false;/' "$datei"
        echo
        echo "Das Einschalten hat nicht geklappt, ich habe es wieder ausgeschaltet."
        echo "Dein System ist unverändert. Bitte die Fehlermeldung oben an Claude schicken."
        ''}
        exit 1
      fi
    '';
  };

  # GNOME: dieselbe Notiz als Erweiterung oben in der Leiste (pakete/gnome-widgets/befehle),
  # gleicher Inhalt (inhalt.json), gleicher Standard-Notes-Abgleich.
  befehleGnome = pkgs.runCommand "gnome-shell-extension-befehle" { passthru.extensionUuid = "befehle@nixos-vamous"; } ''
    ziel=$out/share/gnome-shell/extensions/befehle@nixos-vamous
    mkdir -p $ziel
    cp ${../pakete/gnome-widgets/befehle}/* $ziel/
    cp ${pkgs.writeText "inhalt.json" (builtins.toJSON abschnitte)} $ziel/inhalt.json
  '';
in
lib.mkMerge [
  (lib.mkIf (e.desktop == "gnome") {
    environment.systemPackages = [ befehleGnome (schalter "notes-sync-on" "true") (schalter "notes-sync-off" "false") ]
      ++ lib.optionals abgleichAn [ snCli abgleich verbinden ];
  })
  (lib.mkIf (e.desktop == "kde") {
  # Name des Widgets: org.nixosconfig.befehle (module/schreibtisch.nix legt es an)
  environment.systemPackages = [ widget neuLaden (schalter "notes-sync-on" "true") (schalter "notes-sync-off" "false") ]
    ++ lib.optionals abgleichAn [ snCli abgleich verbinden ];

  systemd.user.services.widgets-stand-merken = {
    description = "Stand der eigenen Schreibtisch-Widgets merken";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${neuLaden}/bin/widgets-reload --merken"; };
  };
})
]
