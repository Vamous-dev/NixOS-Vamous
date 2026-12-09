# ╔══════════════════════════════════════════════════════════════════════╗
# ║  MEINE EINSTELLUNGEN – gelten für ALLE meine Geräte                  ║
# ║                                                                      ║
# ║  Was nur EIN Gerät betrifft (Desktop, Kernel, Gaming, ...), steht    ║
# ║  in  geraete/<name>.nix  (pc.nix, laptop1.nix, laptop2.nix).      ║
# ║  Dort kannst du auch jeden Schalter von hier überschreiben.          ║
# ║                                                                      ║
# ║  Regeln (mehr musst du nicht wissen):                                ║
# ║   • Text steht immer in "Anführungszeichen".                         ║
# ║   • Ja/Nein heißt hier  true  (ja)  oder  false  (nein).             ║
# ║   • Jede Zeile endet mit einem Semikolon  ;                          ║
# ║   • Alles hinter einem  #  ist nur ein Kommentar für dich.           ║
# ║                                                                      ║
# ║  Nach dem Speichern im Terminal:   system-apply                   ║
# ║  Wenn etwas kaputt ist:            system-rollback                    ║
# ║  Alle Befehle:                     system-help                      ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  # ─── 1. ÜBER DICH ────────────────────────────────────────────────────
  # Login-Name (klein, ohne Leerzeichen). Das Einrichtungs-Skript prüft ihn.
  # Anmeldename: steht PRIVAT in persoenlich.nix (wird automatisch eingetragen).
  benutzername = "nutzer";
  anzeigename = "Nutzer";

  # ─── 2. SPRACHE UND REGION ───────────────────────────────────────────
  sprache = "de_DE.UTF-8"; # Startsprache
  # Umschalten per Klick: Startmenü/Dock → "Sprache: English" bzw. "Sprache: Deutsch"
  # (danach ab- und wieder anmelden). Zahlen, Datum und Währung bleiben deutsch.
  zweitsprache = "en_US.UTF-8";
  tastatur = "de"; # bleibt immer deutsch
  zeitzone = "Europe/Berlin";
  # Deine GitHub-Seite (für den Rettungs-Stick: Firefox öffnet dort die Anleitung)
  githubSeite = "https://github.com/Vamous-dev/NixOS-Vamous";

  # ─── 3. BROWSER ──────────────────────────────────────────────────────
  brave = true; # Hauptbrowser (behält Verlauf und Logins), blockt Werbung/Tracker
  mullvadBrowser = true; # maximal anonym surfen (wie Tor-Browser, aber ohne Tor-Netz)
  torBrowser = true;
  firefox = false;

  # true = Brave vergisst beim Schließen alles (Verlauf, Cookies, Logins).
  # false = Brave behält alles ganz normal (so willst du es).
  braveVergisstAlles = false;
  # Lesezeichenleiste (Standardwerte; deine eigene Ordnung steht in persoenlich.nix)
  braveStartOrdner = true; # Ordner "Start" mit den Startseiten
  youtubeInLeiste = true; # YouTube direkt in der Leiste (false = nur im Ordner)
  lesezeichenUmsortieren = { }; # einmal umsortieren: Plan in persoenlich.nix

  # Startseiten und Lesezeichen stehen in  persoenlich.nix  (private Daten, siehe dort).

  # ─── 4. PASSWÖRTER & SICHERHEIT ──────────────────────────────────────
  protonPass = false; # aus: Bitwarden ist der einzige Passwort-Manager
  bitwarden = true; # Bitwarden-App (im Dock)

  # ─── 5. KOMMUNIKATION ────────────────────────────────────────────────
  signal = true;
  discord = false; # offizielle Discord-App
  vesktop = true; # Discord-App ohne Tracking, Bildschirmteilen mit Ton
  thunderbird = true;
  threema = true; # Threema Desktop
  ferdium = true; # Ferdium: WhatsApp, Telegram, Matrix & Co. in EINEM Fenster (Reiter)
  matrix = true; # Matrix-Messenger: Element (auf GNOME zusätzlich Fractal)
  protonMail = true; # Proton Mail als App im Dock (schlankes eigenes Fenster, getrennt von Brave)
  protonMailBridge = false; # Proton Mail in Thunderbird (braucht bezahltes Proton-Abo)

  # VPNs – bitte immer nur EINES gleichzeitig verbinden.
  protonVpn = true;
  mullvadVpn = true;
  ivpn = true;

  # ─── 6. ARBEIT & OFFICE ──────────────────────────────────────────────
  onlyoffice = true;
  libreoffice = false;
  obsidian = true;
  cursor = true; # KI-Code-Editor
  vscodium = true; # VS Code ohne Microsoft-Tracking (empfohlen)
  vscode = false; # Original von Microsoft
  calibre = true; # E-Books, "An Kindle senden" per E-Mail
  # Echte Kindle-App (Android) mit ALLEN Büchern UND deinen PDFs, wie auf dem Kindle.
  # Erster Klick auf Kindle (Android-Menü neben der Uhr) richtet sie ein: anleitung/17-kindle.md
  kindleApp = true;
  androidMenue = true; # grünes App-Raster neben der Uhr: Klick zeigt ALLE Android-Apps (Kindle,
                       # Audible, alles aus dem Play Store) mit Symbol, Klick startet die App
  # Diese Android-Apps NICHT im Android-Menü zeigen (Name wie im Menü, Groß/klein egal).
  # Weitere einfach dazuschreiben, z.B. "Telefon". Im Startmenü bleiben sie.
  androidStores = true; # F-Droid + Aurora Store automatisch, vorher geprüft (echter Hersteller-Schlüssel)
  androidAusblenden = [ "Kontakte" "Contacts" "Messages" ];

  # ─── 7. KI ───────────────────────────────────────────────────────────
  claudeCode = true; # Claude im Terminal
  claudeDesktop = true; # offizielle Claude-App, direkt im System. Installiert sich selbst
  kiMenue = true; # KI-Symbol im Dock: Klick zeigt alle KIs (mit echtem Logo), ein Klick öffnet sie
  # Welche KIs im KI-Menü stehen (Reihenfolge = Reihenfolge im Menü).
  # Bekannt: "claude" "lumo" "chatgpt" "chatgpt-gast" (ChatGPT ohne Konto) "perplexity" "grok" "zai"
  #          "gemini" "mistral" "deepseek" "copilot"
  # Eigene KI dazu: { name = "Name"; url = "https://..."; }  (öffnet sich im KI-Fenster)
  kiListe = [ "claude" "lumo" "chatgpt" "chatgpt-gast" "perplexity" "grok" "zai" ];
  chatgptApp = true; # offizielle ChatGPT-App von OpenAI (braucht Konto). „chatgpt-gast“ = ChatGPT im KI-Fenster, Fragen ohne Konto
  handy = true; # Diktieren per Sprache, läuft lokal (Ersatz für Wispr Flow)

  # ─── 8. TRADING ──────────────────────────────────────────────────────
  tradingview = true;
  ironbeam = true; # Ironbeam-App (Windows, eigene Wine-Umgebung). Befehl: ironbeam-install
  # Sierra Chart wird pro Gerät eingeschaltet (geraete/<name>.nix)

  # ─── 8b. BITCOIN & KRYPTO ───────────────────────────────────────────
  bitbox = true; # BitBoxApp für die BitBox (inkl. USB-Freigabe)
  blockstreamGreen = true; # Blockstream App (BTC, Liquid, Lightning) + Jade-Unterstützung
  sparrow = true; # Bitcoin-Wallet für Profis (Hardware-Wallets, Multisig)
  electrum = true; # Bitcoin + Lightning
  feather = true; # Monero (XMR) – schlank und schnell
  moneroGui = false; # offizielle Monero-Wallet (groß, lädt ganze Blockchain)
  # Wallets zusätzlich in einen Käfig sperren (Firejail), wo das zuverlässig geht
  walletsAbschotten = true;

  # ─── 9. MEDIEN ───────────────────────────────────────────────────────
  aufnahme = true; # OBS Studio + HandBrake
  # OBS-Aufnahmen: Ordner. Für die externe SSD z.B. "/run/media/nutzer/SSD/OBS"
  # (Name der Platte steht im Dateimanager). Fehlt die Platte, nimmt OBS ~/Videos.
  obsAufnahmeOrdner = "~/Videos/OBS";
  bildschirmvideo = true; # Spectacle: Meta+Umschalt+R nimmt einen Bereich auf, Videos landen in Videos/
  kooha = false; # alt: Kooha-Fenster auf dem Schreibtisch. Ersetzt durch aufnahmeMenue
  aufnahmeMenue = true; # Aufnahme-Symbol neben der Uhr: Klick = Bildschirm/Bereich aufnehmen, Ton, Stopp, letzte Aufnahme
  wetterWidget = true; # eigenes Wetter auf dem Schreibtisch, zeigt nie den Ort (Ort einmal im Widget eintippen)
  kalenderWidget = true; # Kalender auf dem Schreibtisch: Termine + Erinnerungen aus Proton Calendar (Link im Widget einfügen)
  protonMenue = true; # kleines Proton-Symbol neben der Uhr (KDE) bzw. oben rechts (GNOME): Klick klappt Mail, Kalender, Drive, Docs, Sheets, Meet auf
  cmeLiquiditaet = true; # CME Liquidity Tool: Widget mit den Werten vom Vortag (ohne Webseite), Dock-Fenster, Brave-Ordner „CME“
  cmeMenge = 100; # Lot Size, die das CME Liquidity Tool bei „Cost To Trade“ einstellt
  cmeStart = "ES"; # Produkt beim Öffnen (Fenster und Widget)
  cmeProdukte = [ "ES" "NQ" "GC" "CL" "ZT" "ZF" "ZN" "TN" "ZB" "UB" ]; # Produkte im Widget: ES, NQ, GC = Gold, CL = Öl, Zinsen: ZT/ZF/ZN = 2/5/10-Year T-Note, TN = Ultra 10-Year, ZB = T-Bond, UB = Ultra T-Bond (BTC/SPY gibt es im Tool nicht)
  cmeZeitzone = "Chicago"; # Handelszeit-Fenster im Tool: Chicago, London oder Singapore
  cmeSammelnUm = "20:00"; # jeden Abend um diese Uhrzeit holt der PC die Werte fürs Widget
  lumoApp = true; # Lumo (Proton-KI) als echte App, mit „Quick ask“-Minifenster. Wird beim ersten Mal gebaut (dauert einige Minuten)
  protonMailApp = false; # offizielle Proton-Mail-App (braucht Bezahl-Abo, ist schwerer). false = Mail im schlanken Proton-Fenster
  standardNotes = true; # Standard Notes (Notizen, die auch auf dem Handy sind; kostenloses Konto reicht)
  notizenAbgleich = true; # VERSUCH: Tab "Notizen" gleicht mit Standard Notes ab (Notiz "PC-Notizblock"). An/aus mit notes-sync-on / notes-sync-off
  hitzeWarnung = true; # Meldung, wenn der PC zu heiß wird (mit dem Programm, das am meisten rechnet); Klick darauf = Bericht für Claude
  hitzeWarnungAb = 92; # ab wie viel Grad gewarnt wird (ab etwa 97 bremst der PC)
  hitzeAufzeichnung = true; # Hitze-Woche: zeichnet je Minute Temperatur, P-/E-Kern-Last und Verursacher auf; Bericht mit heat-week
  leistungWidget = true; # "PC Performance" im Dock (Klick klappt auf, zweiter Klick zu): CPU (P-/E-Kerne), RAM, Grafik, Temperatur mit kleinen Kurven (GNOME: im Temperatur-Menü)
  temperaturWidget = true; # CPU-Temperatur als Kurve: Widget auf dem Schreibtisch (GNOME: oben in der Leiste), Wave-Knopf "Hitze", Befehl heat-watch
  sierraWaechter = true; # Meldung, wenn Sierra Chart abstürzt, nicht reagiert oder keine Kursdaten mehr kommen
  # Claude (KI) kann Sierra Chart LESEN (Charts, Studien, Zeichnungen, Daten), nie Orders senden.
  # Open-Source "Sierra Chart MCP". Nach dem Einschalten einmal: sierra-mcp-install (anleitung/21).
  sierraKiMcp = true;
  ironbeamNachbar = true; # Meldung, wenn Ironbeam auf einem anderen PC im Heimnetz offen ist (Windows: anleitung/18)
  tradeAufnahme = true; # automatisch aufnehmen, solange in Sierra Chart ein Trade offen ist (anleitung/06)
  # Wo die Trade-Videos aufgenommen werden (anleitung/19):
  #   "trading-pc" = hier (wie bisher)   "backup-pc" = auf dem Backup-PC über die Elgato
  #   "beide"      = auf beiden (zum Ausprobieren, bis der Backup-PC sicher läuft)
  tradeAufnahmeOrt = "backup-pc";
  tradeAufnahmeRueckfall = false; # true = ist der Backup-PC aus oder nimmt nicht auf, nimmt dieser PC auf.
                                  # false = dieser PC nimmt nie auf; dann kommt eine dringende Meldung „kein Video“
  tradeAufnahmeVorlauf = false; # true = Backup-PC hält ständig die letzten 30 s im Speicher und speichert sie
                                #        beim Einstieg mit (eigene Datei _Vorlauf). false = erst ab Einstieg
  tradeAufnahmeTon = true; # Ton ins Trade-Video: dein Ton geht zusätzlich an die Elgato, du hörst weiter normal übers Headset
  tradeAufnahmeEmpfaenger = false; # NUR am Backup-PC mit NixOS: nimmt die Elgato auf, wenn der Trading-PC es sagt
  videoschnitt = true; # Kdenlive
  videoPlayer = true; # Haruna (KDE-Videoplayer, schön und schlank, öffnet alle Videos)
  mpvPlayer = true; # mpv mit der Profi-Einstellung von Tsubajashi (beste Bildqualität)
  freetube = true; # YouTube ohne Google-Tracking (als Flatpak: täglich aktuell). Notfall: freetube-repair
  youtubeFenster = true; # YouTube im eigenen Fenster (Dock), eigenes Profil getrennt von Brave, Werbung geblockt.
                         # Ersatz, solange FreeTube „403“ zeigt (seit Nov. 2026). FreeTube bleibt im Startmenü.
  bildbearbeitung = true; # Photoshop-Ersatz: GIMP, Krita, Pinta, Inkscape (Illustrator),
                          # darktable + RawTherapee (Lightroom), Scribus (InDesign)
  elgato = true; # Stream Deck (StreamController), Webcam/Capture-Karten (Kamera-Regler)
  spotify = true; # offizielle Spotify-App (im Dock). Spielt sicher ab (eigener Kopierschutz,
                  # kein Brave nötig), geht auch mit kostenlosem Spotify-Konto.
  spotifyMenue = true; # grünes Spotify-Symbol neben der Uhr: Musik OHNE Fenster steuern
                       # (Play/Pause, Weiter, Lautstärke, Zufall, Wiederholen, Playlists).
                       # Spielt schlank im Hintergrund (spotify_player, braucht Premium).
                       # Einmal anmelden: im Menü oder mit spotify-login
  # Notlösung: Spotify-Web-Player als kleines Brave-Fenster (Startmenü „Spotify Mini“,
  # nicht im Dock). Braucht in Brave eingeschaltetes Widevine, sonst geht Play nicht.
  spotifyMini = true;

  # ─── 10. PROGRAMME ANDERER SYSTEME ───────────────────────────────────
  bottles = true; # Windows-Programme bequem installieren (Wine mit Oberfläche)
  distrobox = true; # fertige Debian-, Fedora- und Arch-Box, Oberfläche: BoxBuddy
  appImages = true; # AppImage-Programme per Gear Lever (z. B. Icedrive)

  # ─── 10b. DATEIEN & DOWNLOADS ───
  syncthing = true; # Ordner zwischen deinen Geräten abgleichen, ohne Cloud
  nextcloud = true; # Nextcloud-Programm (eigene Cloud, z.B. selbst gehostet)
  torrent = true; # qBittorrent
  backup = true; # Vorta: verschlüsselte Sicherungen (z.B. auf die externe SSD)
  bildschirmfoto = true; # Alt+S: Bereich wählen (Spectacle/GNOME-Werkzeug, mit Pfeilen und Markierungen)

  # ─── 10d. SICHERHEITS-WERKZEUGE (wie Kali Linux) ───
  # Nmap, Wireshark, Burp Suite, Metasploit, Hashcat, John, Hydra, Aircrack, ...
  # Nur im eigenen Netz bzw. mit Erlaubnis benutzen!
  hackerTools = true;

  # ─── 10c. VERSCHLÜSSELUNG ───
  veracrypt = true; # verschlüsselte Container/USB-Sticks (auch mit Windows lesbar)

  # ─── 10f. TERMINAL ───
  # Python (+ pip/uv), Node.js, gh, ripgrep, fzf, zoxide, bat, eza, starship-Prompt, Ghostty
  terminalWerkzeuge = true;
  # Wave Terminal als Haupt-Terminal (Dock, Suche "terminal"/"console" → terminal-wave).
  # KDE Konsole bleibt als terminal-original / console-original. false = alles wie vorher.
  waveTerminal = true;

  # ─── 10e. PFLEGE & SICHERHEIT ───
  aufraeumen = true; # BleachBit (Datenmüll), Metadata Cleaner (Metadaten aus Fotos/PDFs entfernen)
  virenscanner = true; # ClamAV + ClamTk (zum Prüfen von Downloads/USB-Sticks)
  # Sicherungspunkte deiner DATEIEN: Timeshift + automatische Schnappschüsse von /home
  # (stündlich, mit btrfs). Das SYSTEM selbst setzt du mit  system-rollback  zurück.
  snapshots = true;
  usbStickWerkzeuge = true; # Impression: ISO-Dateien auf USB-Sticks schreiben
  # Ventoy: Multi-Boot-USB-Stick. ACHTUNG: enthält vorkompilierte Teile, die NixOS
  # nicht prüfen kann (darum als "unsicher" markiert). Nur wenn du es wirklich brauchst.
  ventoy = true;

  # ─── 11. DATENSCHUTZ ─────────────────────────────────────────────────
  # Programm-Firewall: zeigt, welches Programm ins Internet will.
  #   "aus"        = keine (Standard; die normale Firewall bleibt immer an)
  #   "portmaster" = schicke Oberfläche, viele Statistiken
  # (OpenSnitch wurde entfernt: zu viele Rückfragen-Fenster.)
  programmFirewall = "aus";
  localsend = true; # Dateien ans Handy schicken, ohne Cloud
  headset = true; # Headset: Akku, Mithörton, Chatmix (HeadsetControl)
  corsair = false; # Corsair-Maus/Tastatur: Tasten, DPI, Beleuchtung (ckb-next). Pro Gerät in geraete/<name>.nix

  # ─── 11b. NACHTLICHT & WECKER ──────────────────────────────────────
  # Blaulicht auf allen Bildschirmen runter (Uhrzeit = volle Stunde)
  nachtlicht = true;
  nachtlichtAb = 20; # ab 20 Uhr
  nachtlichtBis = 6; # bis 6 Uhr morgens

  # Wecker: lauter Ton + Meldung, die stehen bleibt, bis du sie wegklickst. Nur Mo–Fr.
  # Die Zeit gilt in der angegebenen Zeitzone. So passt "NY-Opening" auch in den Wochen,
  # in denen USA und Europa die Uhr unterschiedlich umstellen (09:20 New York = meist 15:20 bei dir).
  wecker = [
    { zeit = "09:20"; zeitzone = "America/New_York"; text = "NY-Opening"; }
    # Beispiel mit deutscher Zeit:
    # { zeit = "08:55"; zeitzone = "Europe/Berlin"; text = "Xetra-Eröffnung"; }
  ];

  # ─── 11e. HELFER ──────────────────────────────────────────────────────
  textbausteine = true; # Espanso: ";trade" tippen → Journal-Vorlage (eigene in ~/.config/espanso)
  fokusTimer = true; # Solanum: Pomodoro-Timer
  aufgaben = true; # Planify: Aufgaben und Erinnerungen
  netzTest = true; # Internet-Tempo und Ping prüfen: librespeed-cli, gping, mtr

  # ─── 11c. TRADING-ALLTAG ────────────────────────────────────────────
  # Handelszeit (Mo–Fr): Kein Standby, keine Bildschirmsperre, kein Bildschirmschoner.
  # false = ganz aus (z.B. auf einem PC, an dem nicht getradet wird)
  handelszeit = true;
  # Die Zeiten gelten in der Zeitzone handelszeitZone (New York = automatisch richtig bei Zeitumstellung).
  handelszeitVon = "09:00";
  handelszeitBis = "16:15";
  handelszeitZone = "America/New_York";
  # Während der Handelszeit "Nicht stören" (Wecker wie NY-Opening kommen trotzdem durch)
  handelszeitNichtStoeren = true;

  # Programme, die nach dem Anmelden automatisch starten.
  # Möglich: "sierrachart" "claude" "brave" "wave" "ironbeam" "obs" "signal" "thunderbird"
  # Sierra Chart startet nur einmal nach dem Anmelden (nie von selbst neu). Abgestürzt?
  # Der PC-Wächter meldet es, dann im Dock neu starten.
  autostart = [ "ironbeam" "sierrachart" "claude" "brave" "wave" ];
  # Sierra Chart immer auf diesem Bildschirm und maximiert (nur KDE).
  # Nummer 0, 1, 2 ... wie in Systemeinstellungen → Anzeige. -1 = aus.
  sierraChartBildschirm = 0;
  # Mehrere Sierra-Chart-Instanzen: Fest im Dock ist nur Sierra Chart (Weltkugel ohne
  # Zahl). Läuft eine weitere Instanz, erscheint sie daneben als Weltkugel mit ihrer Zahl
  # (2, 3 ... 10 ...) und verschwindet wieder, wenn sie zu ist. Öffnen: Rechtsklick auf
  # Sierra Chart → „Weitere Instanz öffnen“ (anlegen in Sierra: File → New Instance).
  # Zahl hier = höchste Instanznummer mit eigenem Symbol. 1 = keine Zahlen.
  sierraInstanzen = 20;
  # Tägliche Sicherung der Sierra-Chart-Daten (23:30), nur wenn die Platte angeschlossen ist.
  # Ordner auf der externe SSD (Name der Platte steht im Dateimanager). "" = aus.
  sierraChartSicherung = "/run/media/nutzer/SSD/SierraChart-Sicherung";

  # Tastenkürzel ("Meta" = Windows-Taste). Befehl = Name aus dem Startmenü bzw. Terminal.
  tastenkuerzel = [
    { taste = "Meta+S"; name = "Sierra Chart"; befehl = "sierrachart-start"; }
    { taste = "Meta+B"; name = "Brave"; befehl = "brave"; }
    { taste = "Meta+A"; name = "Arbeitsfenster"; befehl = "work-window"; }
    { taste = "Meta+Y"; name = "Markierung übersetzen"; befehl = "translate-selection"; }
    { taste = "Meta+Shift+Y"; name = "Chat: Deutsch → Englisch"; befehl = "translate-chat"; }
    # Android-Apps: Zwischenablage (z.B. Passwort aus Bitwarden) ins Feld tippen
    { taste = "Meta+Ctrl+V"; name = "Android: Zwischenablage eintippen"; befehl = "android-paste"; }
    { taste = "Meta+G"; name = "Fenster anordnen"; befehl = "arrange-windows"; }
    { taste = "Meta+H"; name = "Diktieren an/aus"; befehl = "dictate"; }
    # NOTFALL: alle Fenster außer Sierra Chart minimieren (nur KDE)
    { taste = "Meta+Esc"; name = "Nur Sierra Chart"; befehl = "sierrachart-only"; }
    # Bildschirmfoto: Bereich mit der Maus aufziehen (KDE: Spectacle, GNOME: eingebautes Werkzeug)
    { taste = "Alt+S"; name = "Bildschirmfoto (Bereich)"; befehl = "screenshot"; }
  ];
  # Ordner, die in "Dokumente" immer da sein sollen (werden nur angelegt, nie gelöscht)
  dokumenteOrdner = [ "Books" "Whitepapers" "NixOS-Configs" ];
  # Dokumente/Skripte: alle Skripte der Config nach Thema sortiert, jedes mit README
  # (was es macht, wann es läuft). Nur Kopien zum Lesen, wird bei jedem Update erneuert.
  skripteOrdner = true;
  # Meta+G ordnet diese Programme auf dem Hauptmonitor an (Teil des Namens genügt)
  fensterAnordnung = {
    links = [ "brave" ]; # linke Hälfte, volle Höhe
    rechtsOben = [ "spotify" ];
    rechtsUnten = [ "konsole" "wave" ];
  };
  # Arbeitsflächen (virtuelle Desktops), Wechsel mit Strg+Meta+Pfeil
  arbeitsflaechen = [ "Trading" "Privat" "Recherche" ];

  # Updates automatisch: Samstag und Sonntag um 3 Uhr nachts. Sie werden erst beim
  # nächsten Neustart aktiv, unter der Woche ändert sich also nie etwas unter dir.
  autoUpdates = true;

  # ─── 11d. DESKTOP ─────────────────────────────────────────────────────
  hellDunkelAutomatisch = true; # tagsüber hell, abends dunkel (passend zum Nachtlicht)
  # Weitere Städte in der Uhr unten rechts (deine eigene Zeit, Berlin, ist immer dabei).
  # Ein Klick auf die Uhr zeigt sie mit Städtenamen. Namen: Kontinent/Stadt
  # (GNOME kennt: Panama, New_York, Chicago, London, Berlin, Tokyo)
  # Stadt hinzufügen ohne Config: Klick auf die Uhr → "Wechseln …" → "Zeitzonen hinzufügen …"
  weltuhren = [ "Europe/London" "America/New_York" "America/Panama" "Asia/Dubai" ];
  # Eigene Uhr unten rechts statt der KDE-Uhr: beim Klick Städte (Ort, Uhrzeit, Abstand zu
  # UTC/GMT) mit Knopf "＋ Stadt", das Wetter (Vormittag bis Abend, Schalter "3 Tage")
  # und der Kalender. Die Städte aus weltuhren werden einmal übernommen.
  # false = wieder die normale KDE-Uhr.
  eigeneUhr = true;
  # Uhren direkt auf dem KDE-Schreibtisch (je eine beschriftete Uhr).
  # [ ] = keine (die Städte stehen in der Uhr unten rechts). Beispiel: [ "America/New_York" ]
  schreibtischUhren = [ ];
  zwischenablageEintraege = 5; # so viele Einträge merkt sich der Zwischenablage-Verlauf

  # US-News + Wecker: rote US-News von Forex Factory mit Countdown, als Widget
  # (Schreibtisch / neben der Uhr) und Dock-Fenster „US-News“. Klingelt X Minuten vorher.
  # Alles Weitere stellst du IM Widget ein (Zahnrad): Minuten, 2. Erinnerung, Ton,
  # Lautstärke, Währungen, Farben, einzelne News stumm. Die Werte hier sind nur der Start.
  newsWecker = true;
  newsVorlaufMinuten = 10; # so viele Minuten vorher
  newsWaehrungen = [ "USD" ]; # USD = alles, was den ES bewegt. Weitere z.B. "EUR"
  newsWichtigkeit = [ "High" ]; # "High" = rot, "Medium" = orange, "Low" = gelb

  # Wecker auf PC UND Handy: Symbol „Wecker“ neben der Uhr. Erinnerung stellen →
  # PC und Handy klingeln, Aus auf einem Gerät = Aus auf beiden. News-Wecker und
  # die festen Wecker oben laufen mit. Handy einmal verbinden: Wecker-Symbol →
  # „Handy verbinden“ → QR-Code mit der App „ntfy“ scannen.
  weckerSync = true;
  weckerServer = "https://ntfy.sh"; # eigener ntfy-Server möglich, sonst so lassen

  # ─── 12. AUSSEHEN ────────────────────────────────────────────────────
  hintergrundbilder = true; # große Sammlung, rechte Maustaste auf den Desktop
  hintergrundDiashowMinuten = 30; # Hintergrund wechselt alle 30 Minuten (0 = aus)
  # Dynamischer Hintergrund (nur KDE): das Bild folgt der Sonne, morgens hell,
  # abends dunkel, auf allen Bildschirmen gleich. Kostet praktisch keine Leistung.
  # "Zufall" = alle hintergrundDiashowMinuten (30) ein anderes dynamisches Bild.
  # 136 Bilder zur Auswahl (Landschaften, Städte, Zimmer, Grafiken). Alle Namen:
  # Terminal → wallpaper-dynamic list
  # Ein fester Name = immer dieses Bild. "" = aus (dann wieder die normale Sammlung).
  # Ausprobieren ohne system-apply: Terminal → wallpaper-dynamic Lakeside
  dynamischerHintergrund = "Zufall";
  # Live-Chart als Hintergrund (nur KDE): füllt jeden Bildschirm, liegt hinter den
  # Fenstern, lässt sich aber anklicken, zoomen und umstellen. Knopf neben der Uhr:
  # BTC-Chart / Bilder alle 30 Min wechseln / Nächstes Bild (Bilder: oben, "Zufall").
  btcChart = true;
  btcChartSymbol = "BITSTAMP:BTCUSD"; # TradingView-Schreibweise, z.B. "BINANCE:BTCUSDT"
  btcChartZeitrahmen = "15"; # Minuten ("1" "5" "15" "60" "240") oder "D" = Tag
  btcChartAdresse = ""; # eigene Seite statt TradingView, z.B. "https://..." ("" = TradingView)

  # Viele fertige Designs zum Durchwechseln: Catppuccin, Nord, Dracula, Gruvbox,
  # Tokyo Night, WhiteSur, Colloid, Orchis, Qogir, elementary, Pop ... + Icon-Sets
  # (Papirus, Tela, Colloid, WhiteSur, Qogir) und Mauszeiger. Wechseln per Klick:
  # Startmenü → "Design wechseln" (oder Systemeinstellungen → Erscheinungsbild).
  designs = true;
  # Effekte: abgerundete Ecken, Unschärfe, "Magische Lampe" beim Minimieren,
  # Desktop-Würfel (Strg+Meta+Pfeil), unter GNOME Blur my Shell & Co.
  effekte = true;
  wackelndeFenster = false; # "Wabbelnde Fenster" beim Verschieben

  # ─── 13. WEITERE PROGRAMME ───────────────────────────────────────────
  # Namen von https://search.nixos.org/packages
  # Beispiel:  weitereProgramme = [ "gimp" "inkscape" ];
  weitereProgramme = [ ];

  # Flatpak-Apps von https://flathub.org (die "App-ID" aus der Adresszeile)
  # Beispiel:  flatpakProgramme = [ "com.github.tchx84.Flatseal" ];
  flatpakProgramme = [ ];

  # App-Store (Discover bzw. GNOME Software) mit Flathub
  appStore = true;

  # ─── 14. WARTUNG ─────────────────────────────────────────────────────
  aufraeumenNachTagen = 30;
  startmenueEintraege = 10;

  # Firmware des Geräts. Stellt einrichten.sh selbst richtig ein.
  #   "uefi"  = fast alle PCs, auch Dasharo (Laptop 1) und System76 Open Firmware
  #   "bios"  = ohne UEFI: Libreboot, Canoeboot, Skulls (SeaBIOS oder GRUB)
  #   "heads" = Heads (Nitrokey): braucht eine unverschlüsselte /boot-Partition
  # Siehe anleitung/14-firmware.md
  firmware = "uefi";

  # Fest im Dock / in der Taskleiste, GENAU in dieser Reihenfolge (von links nach rechts).
  # (Namen der Startmenü-Einträge, ohne .desktop.) Was du selbst anheftest, kommt rechts dazu.
  # "abstand-1", "abstand-2", ... = feiner Trennstrich zwischen zwei Gruppen (Nummer egal,
  # nur jede nur einmal). Ganz links davor sitzt immer das KDE-Startmenü.
  # Sierra Chart und Ironbeam: erster Klick installiert sie automatisch.
  # Schlank halten: nur was du täglich brauchst. Alles andere: Meta-Taste drücken,
  # zwei Buchstaben vom Namen tippen, Enter (z.B. "obs" → Obsidian, "aud" → Audible).
  dockProgramme = [
    # Arbeiten: Terminal (Wave), Dateien, Tor Browser, Brave
    "waveterm" "org.kde.dolphin" "tor-browser" "brave-browser"
    "abstand-1"
    # Trading (Volland = schlankes eigenes Fenster, Web-App aus persoenlich.nix;
    # CME Liquidity Tool = schlankes eigenes Fenster, Menge 100)
    "ironbeam" "sierrachart" "webapp-volland" "nixos-cme-liquiditaet"
    "abstand-2"
    # Nachrichten, X (eigenes Fenster), YouTube (eigenes Fenster, FreeTube liegt im Startmenü), Musik.
    "ferdium" "webapp-x" "youtube" "spotify"
    "abstand-3"
    # Passwörter und Mail, direkt danach die Aufklapp-Menüs Proton und KI (leisteMenuesLinks)
    "bitwarden" "thunderbird"
  ];

  # Dockprogramme = klappen beim Klick wie das WLAN-Menü direkt über ihrem Symbol auf.
  # Sie stehen rechts in der Leiste (ganz außen), in dieser Reihenfolge. Links im Dock
  # geht das technisch nicht (dort öffnen Symbole nur Fenster). dock-reset ordnet sie.
  # leisteMenuesLinks stehen dagegen links, direkt hinter dem letzten Dock-Symbol
  # (Bitwarden, Thunderbird, Proton, KI). Mitten zwischen die Programm-Symbole
  # geht nicht (dann stünde jedes offene Programm doppelt im Dock).
  leisteMenuesLinks = [
    "org.nixosconfig.proton"    # Proton: Mail, Kalender, Drive ...
    "org.nixosconfig.ki"        # KI: alle Assistenten
  ];
  leisteMenues = [
    "org.nixosconfig.leistung"  # PC Performance: CPU, RAM, Grafik, Temperatur
    "org.nixosconfig.news"      # US-News mit Countdown
    "org.nixosconfig.wecker"    # Wecker (PC + Handy)
    "org.nixosconfig.android"   # Android-Apps
    "org.nixosconfig.spotify"   # Spotify ohne Fenster
  ];
  # Nicht mehr im Dock, aber installiert (Startmenü): Claude (auch im KI-Menü),
  # Android-Apps und Kindle (Menü neben der Uhr), Obsidian, Audible, Spectacle
  # (Bildschirmfoto: Alt+S), Arbeitsfenster (Meta+A), Proton Mail, Mullvad Browser,
  # Loom, OnlyOffice, VSCodium, Signal, Threema, Discord.

  # Symbole in der Leiste neben der Uhr, die NICHT dauernd sichtbar sein sollen.
  # Sie wandern ins kleine Pfeil-Menü (^) und sind dort weiter erreichbar.
  # Zurückholen: Namen hier löschen, oder im Pfeil-Menü Rechtsklick → "Immer anzeigen".
  #   "org.kde.plasma.battery"         = Energieverwaltung (Leistungsprofil)
  #   "org.kde.plasma.mediacontroller" = Medienwiedergabe (doppelt zum Spotify-Menü)
  #   "org.kde.plasma.brightness"      = Helligkeit & Farbe (Sonne, Nachtlicht läuft trotzdem)
  #   "claude", "bitwarden", "ferdium" = Programm-Symbole: verschwinden ganz, auch während
  #                                      das Programm läuft (sie stehen links im Dock)
  leisteAusblenden = [ "org.kde.plasma.battery" "org.kde.plasma.mediacontroller" "claude" "bitwarden" "ferdium" "org.kde.plasma.brightness" ];

  # Fenster automatisch nebeneinander anordnen (Kacheln wie bei COSMIC).
  # Gleiche Tasten auf KDE, GNOME und COSMIC: anleitung/15-kacheln.md
  # Super+Y schaltet es jederzeit kurz aus und wieder ein.
  # AUS, weil es beim Einrichten stört (Fenster werden zusammengequetscht).
  # Ohne Kacheln: Meta+Pfeiltasten legen ein Fenster an den Rand, wie unter Windows.
  fensterKacheln = false;

  # Weitere Monitor-Anordnungen (z.B. wenn ein Monitor fehlt). Pro Gerät in geraete/<gerät>.nix.
  monitoreWeitere = [ ];
  bootFestplatte = ""; # nur bei "bios": z.B. "/dev/sda" (trägt einrichten.sh ein)
}
