# ──────────────────────────────────────────────────────────────────────
# Idiotensicherheit: prüft deine Einstellungen, BEVOR etwas am System
# verändert wird, und meldet Fehler in verständlichem Deutsch.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, einstellungen, ... }:
let
  e = einstellungen;

  # Alle erlaubten Schalter mit Typ. "wahl" = nur bestimmte Wörter erlaubt.
  felder = {
    # gemeinsam
    benutzername = "string"; anzeigename = "string";
    sprache = "string"; zweitsprache = "string"; tastatur = "string"; zeitzone = "string"; githubSeite = "string";
    brave = "bool"; mullvadBrowser = "bool"; torBrowser = "bool"; firefox = "bool";
    braveVergisstAlles = "bool"; lesezeichen = "list"; syncthing = "bool"; torrent = "bool"; backup = "bool"; bildschirmfoto = "bool";
    nextcloud = "bool"; videoschnitt = "bool"; razer = "bool"; corsair = "bool"; handelszeit = "bool";
    mpvPlayer = "bool"; aufraeumen = "bool"; virenscanner = "bool"; snapshots = "bool"; usbStickWerkzeuge = "bool"; elgato = "bool"; vesktop = "bool"; ironbeam = "bool"; terminalWerkzeuge = "bool"; waveTerminal = "bool"; browserStartseiten = "list"; braveStartOrdner = "bool"; youtubeInLeiste = "bool"; lesezeichenUmsortieren = "set"; braveStartseite = "string"; sierraKuerzel = "list"; weitereLesezeichenOrdner = "list"; leistenLinks = "list"; dokumenteOrdner = "list"; skripteOrdner = "bool"; fensterAnordnung = "set"; webApps = "list"; matrix = "bool"; threema = "bool"; ferdium = "bool"; handelszeitVon = "string"; handelszeitBis = "string"; handelszeitZone = "string";
    handelszeitNichtStoeren = "bool"; autostart = "list"; sierraChartBildschirm = "int"; autoUpdates = "bool";
    hellDunkelAutomatisch = "bool"; weltuhren = "list"; eigeneUhr = "bool"; schreibtischUhren = "list"; zwischenablageEintraege = "int"; obsAufnahmeOrdner = "string"; newsWecker = "bool"; weckerSync = "bool"; weckerServer = "string"; newsVorlaufMinuten = "int"; newsWaehrungen = "list"; newsWichtigkeit = "list"; sierraChartSicherung = "string"; tastenkuerzel = "list"; arbeitsflaechen = "list"; textbausteine = "bool"; fokusTimer = "bool"; aufgaben = "bool"; netzTest = "bool"; hintergrundDiashowMinuten = "int"; designs = "bool"; effekte = "bool"; wackelndeFenster = "bool"; bildschirmvideo = "bool"; kooha = "bool"; wetterWidget = "bool"; kalenderWidget = "bool"; protonMenue = "bool"; lumoApp = "bool"; protonMailApp = "bool"; aufnahmeMenue = "bool"; standardNotes = "bool"; notizenAbgleich = "bool"; tradeAufnahme = "bool"; tradeAufnahmeOrt = "string"; tradeAufnahmeRueckfall = "bool"; tradeAufnahmeEmpfaenger = "bool"; tradeAufnahmeVorlauf = "bool"; hitzeWarnung = "bool"; hitzeWarnungAb = "int"; temperaturWidget = "bool"; leistungWidget = "bool"; hitzeAufzeichnung = "bool"; sierraWaechter = "bool"; sierraKiMcp = "bool"; ironbeamNachbar = "bool"; nachtlicht = "bool"; nachtlichtAb = "int"; nachtlichtBis = "int"; wecker = "list"; ventoy = "bool"; tradeAufnahmeTon = "bool";
    protonPass = "bool"; bitwarden = "bool";
    signal = "bool"; discord = "bool"; thunderbird = "bool";
    protonMail = "bool"; protonMailBridge = "bool"; protonVpn = "bool";
    mullvadVpn = "bool"; ivpn = "bool"; veracrypt = "bool";
    bitbox = "bool"; blockstreamGreen = "bool"; sparrow = "bool"; electrum = "bool";
    feather = "bool"; moneroGui = "bool"; walletsAbschotten = "bool";
    onlyoffice = "bool"; libreoffice = "bool"; obsidian = "bool"; cursor = "bool";
    vscodium = "bool"; vscode = "bool"; calibre = "bool"; kindleApp = "bool";
    claudeCode = "bool"; claudeDesktop = "bool"; handy = "bool";
    tradingview = "bool";
    aufnahme = "bool"; videoPlayer = "bool"; freetube = "bool"; youtubeFenster = "bool"; bildbearbeitung = "bool"; spotify = "bool"; spotifyMini = "bool"; spotifyMenue = "bool"; cmeLiquiditaet = "bool"; cmeMenge = "int"; cmeStart = "string"; cmeProdukte = "list"; cmeZeitzone = "string"; cmeSammelnUm = "string"; androidMenue = "bool"; androidAusblenden = "list"; androidStores = "bool"; androidWiederherstellen = "list"; kiMenue = "bool"; kiListe = "list"; chatgptApp = "bool";
    bottles = "bool"; distrobox = "bool"; appImages = "bool";
    programmFirewall = "string"; hackerTools = "bool"; localsend = "bool"; headset = "bool";
    hintergrundbilder = "bool"; dynamischerHintergrund = "string"; btcChart = "bool"; btcChartSymbol = "string"; btcChartZeitrahmen = "string"; btcChartAdresse = "string";
    weitereProgramme = "list"; flatpakProgramme = "list"; appStore = "bool";
    aufraeumenNachTagen = "int"; startmenueEintraege = "int";
    # pro Gerät
    computername = "string"; desktop = "string"; grafikkarte = "string";
    laptop = "bool"; surface = "bool"; bootmenue = "string"; firmware = "string"; bootFestplatte = "string"; monitore = "list"; monitoreWeitere = "list"; fensterKacheln = "bool"; dockProgramme = "list"; leisteAusblenden = "list"; leisteMenues = "list"; leisteMenuesLinks = "list"; intelKuehlung = "bool"; bluetooth = "bool"; logitech = "bool";
    nitrokey = "bool"; drucker = "bool";
    kernel = "string"; cpuScheduler = "string";
    cachyosOptimierungen = "bool"; cachyosZwischenspeicher = "bool";
    gaming = "bool"; spieleEmulatoren = "bool"; sierraChart = "bool"; sierraInstanzen = "int"; windowsDualBoot = "bool";
    geraeteProgramme = "list";
    # intern
    geraet = "string";
  };

  wahl = {
    desktop = [ "kde" "plasma" "gnome" "cosmic" ];
    grafikkarte = [ "intel" "amd" "nvidia" "nvidia-alt" ];
    kernel = [ "cachyos" "zen" "neu" "lts" ];
    cpuScheduler = [ "standard" "bore" "lavd" "bpfland" ];
    bootmenue = [ "systemd-boot" "grub" ];
    firmware = [ "uefi" "bios" "heads" ];
    programmFirewall = [ "aus" "portmaster" ];
    tradeAufnahmeOrt = [ "trading-pc" "backup-pc" "beide" ];
    # "" = aus. Namen kommen aus pakete/dynamische-hintergruende/namen.nix
    dynamischerHintergrund = [ "" "Zufall" ] ++ import ../pakete/dynamische-hintergruende/namen.nix;
  };

  typText = {
    string = ''Text in "Anführungszeichen"'';
    bool = "true oder false";
    list = ''eine Liste in eckigen Klammern, z.B. [ "vlc" ]'';
    int = "eine Zahl ohne Anführungszeichen, z.B. 30";
  };

  typOk = typ: w:
    if typ == "string" then builtins.isString w
    else if typ == "bool" then builtins.isBool w
    else if typ == "list" then builtins.isList w
    else if typ == "set" then builtins.isAttrs w
    else builtins.isInt w;

  namen = lib.attrNames felder;
  fehlend = lib.filter (n: !(e ? ${n})) namen;
  falscherTyp = lib.filter (n: e ? ${n} && !(typOk felder.${n} e.${n})) namen;
  unbekannt = lib.filter (n: !(felder ? ${n})) (lib.attrNames e);
  falscheWahl = lib.filter (n: e ? ${n} && builtins.isString e.${n} && !(lib.elem e.${n} wahl.${n})) (lib.attrNames wahl);
  liste = l: lib.concatMapStringsSep "  " (w: ''"${w}"'') l;
  datei = "einstellungen.nix oder geraete/${e.geraet or "?"}.nix";
  # Lesezeichen: { name; url; } oder Ordner { name; children = [ ... ]; }
  lesezeichenOk = l: builtins.isAttrs l && l ? name
    && ((l ? url && builtins.isString l.url) || (l ? children && builtins.isList l.children && builtins.all lesezeichenOk l.children));
in
{
  options.einrichtung.platzhalter = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "true, solange noch die Platzhalter-Hardwaredatei benutzt wird.";
  };

  config.assertions = [
    {
      assertion = e.firmware != "bios" || lib.hasPrefix "/dev/" e.bootFestplatte;
      message = "\n❌ firmware = \"bios\" braucht bootFestplatte, z.B. \"/dev/sda\".\n   Am einfachsten: ./einrichten.sh nochmal ausführen, es trägt das selbst ein.";
    }
    {
      assertion = fehlend == [ ];
      message = "\n❌ In ${datei} fehlt: ${lib.concatStringsSep ", " fehlend}\n   Tipp: system-discard stellt den letzten funktionierenden Stand her.";
    }
    {
      assertion = falscherTyp == [ ];
      message = "\n❌ Falsch geschriebener Wert in ${datei}:\n"
        + lib.concatMapStringsSep "\n" (n: "   • ${n} muss ${typText.${felder.${n}}} sein.") falscherTyp;
    }
    {
      assertion = unbekannt == [ ];
      message = "\n❌ Unbekannte Einstellung(en) in ${datei}: ${lib.concatStringsSep ", " unbekannt}\n   Vielleicht ein Tippfehler? Groß-/Kleinschreibung beachten!";
    }
    {
      assertion = falscheWahl == [ ];
      message = "\n❌ Ungültige Auswahl in ${datei}:\n"
        + lib.concatMapStringsSep "\n" (n: "   • ${n} = \"${e.${n}}\" gibt es nicht. Erlaubt: ${liste wahl.${n}}") falscheWahl;
    }
    {
      assertion = !(e ? benutzername) || !builtins.isString e.benutzername || builtins.match "[a-z_][a-z0-9_-]*" e.benutzername != null;
      message = "\n❌ benutzername ist ungültig: nur Kleinbuchstaben, Zahlen, - und _ ; keine Leerzeichen/Umlaute.";
    }
    {
      assertion = !(e ? computername) || !builtins.isString e.computername || builtins.match "[A-Za-z0-9][A-Za-z0-9-]{0,62}" e.computername != null;
      message = "\n❌ computername ist ungültig: nur Buchstaben, Zahlen und Bindestrich.";
    }
    {
      assertion = builtins.all (z: builtins.match "([01][0-9]|2[0-3]):[0-5][0-9]" z != null) [ (e.handelszeitVon or "00:00") (e.handelszeitBis or "00:00") ];
      message = "\n❌ handelszeitVon / handelszeitBis: Uhrzeit immer zweistellig mit Doppelpunkt, z.B. \"09:00\".";
    }
    {
      assertion = builtins.all (t: builtins.isAttrs t && t ? taste && t ? name && t ? befehl) (e.tastenkuerzel or [ ]);
      message = "\n❌ tastenkuerzel: Jeder Eintrag braucht  { taste = \"Meta+S\"; name = \"...\"; befehl = \"...\"; }";
    }
    {
      assertion = builtins.all (w: lib.elem w [ "High" "Medium" "Low" "Holiday" ]) (e.newsWichtigkeit or [ ]);
      message = "\n❌ newsWichtigkeit: erlaubt sind \"High\" (rot), \"Medium\" (orange), \"Low\" (gelb), \"Holiday\".";
    }
    {
      assertion = builtins.all (a: lib.elem a [ "sierrachart" "claude" "brave" "wave" "ironbeam" "obs" "signal" "thunderbird" ]) (e.autostart or [ ]);
      message = "\n❌ autostart: erlaubt sind nur \"sierrachart\" \"claude\" \"brave\" \"wave\" \"ironbeam\" \"obs\" \"signal\" \"thunderbird\".";
    }
    {
      assertion = builtins.all (w: builtins.isAttrs w && w ? zeit && w ? zeitzone && w ? text
        && builtins.match "([01][0-9]|2[0-3]):[0-5][0-9]" w.zeit != null) (e.wecker or [ ]);
      message = "\n❌ wecker: Jeder Eintrag braucht  { zeit = \"15:20\"; zeitzone = \"Europe/Berlin\"; text = \"...\"; }\n   Die Zeit immer zweistellig mit Doppelpunkt, z.B. \"09:20\".";
    }
    {
      assertion = (e.nachtlichtAb or 20) >= 0 && (e.nachtlichtAb or 20) <= 23 && (e.nachtlichtBis or 6) >= 0 && (e.nachtlichtBis or 6) <= 23;
      message = "\n❌ nachtlichtAb / nachtlichtBis: bitte eine volle Stunde zwischen 0 und 23, z.B. 20.";
    }
    {
      assertion = builtins.all (l: builtins.isAttrs l && l ? name && l ? url) (e.webApps or [ ])
        && builtins.all lesezeichenOk (e.lesezeichen or [ ]);
      message = "\n❌ Ein Lesezeichen ist falsch geschrieben. So muss es aussehen:\n   { name = \"Proton Mail\"; url = \"https://mail.proton.me\"; }";
    }
    {
      assertion = (e.cpuScheduler or "") != "bore" || (e.kernel or "") == "cachyos";
      message = "\n❌ cpuScheduler = \"bore\" geht nur mit kernel = \"cachyos\".\n   Beim Zen-Kernel nimm cpuScheduler = \"lavd\" (oder \"bpfland\"/\"standard\").";
    }
  ];
}
