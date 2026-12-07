# ╔══════════════════════════════════════════════════════════════════════╗
# ║  BEISPIEL (öffentlich) – Vorlage für persoenlich.nix                 ║
# ║                                                                      ║
# ║  Kopieren:  cp persoenlich-beispiel.nix persoenlich.nix              ║
# ║                                                                      ║
# ║  NIEMALS hier eintragen: Passwörter, E-Mail-Adressen, 2FA-Codes,     ║
# ║  Wiederherstellungsschlüssel. Die gehören in Bitwarden.              ║
# ║  Logins (YouTube, X, ...) machst du einmal im Browser – Brave        ║
# ║  merkt sie sich.                                                     ║
# ║                                                                      ║
# ║  Fehlt diese Datei, nimmt das System  persoenlich-beispiel.nix .     ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  # Diese Seite öffnet Brave bei jedem Start (und beim Haus-Knopf)
  braveStartseite = "https://charts.cointrader.pro/charts.html?coin=BITCOIN%3AUSD";

  # Deine Start-Seiten: stehen in Brave als Lesezeichen-Ordner "Start".
  # Rechtsklick auf den Ordner → "Alle öffnen" öffnet alle auf einmal.
  browserStartseiten = [
    "https://x.com/i/flow/login" # X / Twitter Login
    "https://www.perplexity.ai" # Perplexity (KI-Suche)
    "https://chat.z.ai" # Z.ai (KI-Chat)
    "https://www.deepl.com/translator" # DeepL Übersetzer
  ];

  # Deine Lesezeichen – immer sichtbar in der Lesezeichenleiste von Brave,
  # als Ordner "Meine Lesezeichen" ganz links (ein Klick öffnet die Liste).
  # Neues Lesezeichen: Zeile kopieren, Name und Adresse ändern.
  # Neuer Ordner: wie "Personal" unten, mit  children = [ ... ];
  lesezeichen = [
    { name = "X Login"; url = "https://x.com/i/flow/login"; }
    { name = "YouTube"; url = "https://www.youtube.com"; } # einmal einloggen, Brave merkt sich das
    { name = "Lichess"; url = "https://lichess.org"; }
    { name = "Audible"; url = "https://www.audible.de"; }
    { name = "OneNote"; url = "https://www.onenote.com/notebooks"; } # keine Linux-App von Microsoft
    { name = "DeepL"; url = "https://www.deepl.com/translator"; }
    { name = "GitHub"; url = "https://github.com"; }
    { name = "Meine NixOS-Config (GitHub)"; url = "https://github.com/Vamous-dev/NixOS-Vamous"; }
    { name = "Proton Mail Login"; url = "https://mail.proton.me"; } # führt zum Login, wenn nicht angemeldet
    { name = "Gmail Login"; url = "https://mail.google.com"; }
    { name = "Proton Drive"; url = "https://drive.proton.me"; }
    { name = "NixOS-Programme suchen"; url = "https://search.nixos.org/packages"; }

    # Ordner
    {
      name = "Trading";
      children = [
        { name = "Volland Login"; url = "https://vol.land/"; } # "Login" auf der Seite
        { name = "NexusFi Login"; url = "https://nexusfi.com/"; } # "Login" oben rechts auf der Seite
        { name = "TradingView"; url = "https://www.tradingview.com"; }
        { name = "ForexFactory Kalender"; url = "https://www.forexfactory.com/calendar"; }
        { name = "Bloomberg"; url = "https://www.bloomberg.com"; }
        { name = "FinancialJuice"; url = "https://www.financialjuice.com"; }
        { name = "Edge Studio"; url = "https://www.edgestudio.trade/en"; }
        { name = "AlgoTrade: Algorithmic Trading Overview"; url = "https://hub.algotrade.vn/knowledge-hub/algorithmic-trading-overview/"; }
        { name = "LAT London"; url = "https://www.lat.london/"; }
        { name = "SSRN Paper 2340673"; url = "https://papers.ssrn.com/sol3/papers.cfm?abstract_id=2340673"; }
      ];
    }
    {
      name = "AI";
      children = [
        { name = "Perplexity"; url = "https://www.perplexity.ai"; }
        { name = "Z.ai"; url = "https://chat.z.ai"; }
        { name = "Lumo (Proton KI)"; url = "https://lumo.proton.me"; }
      ];
    }
    {
      name = "Personal";
      children = [
        { name = "Amazon"; url = "https://www.amazon.de"; }
        { name = "eBay"; url = "https://www.ebay.de"; }
        { name = "Audible Login"; url = "https://www.audible.de"; } # "Anmelden" oben rechts
        { name = "DHL Sendungsverfolgung"; url = "https://www.dhl.de/de/privatkunden/dhl-sendungsverfolgung.html"; }
      ];
    }
  ];

  # Webseiten als eigene App im Startmenü/Dock (öffnet Brave ohne Adressleiste,
  # mit deinem Login aus Brave). Lichess hat keine offizielle PC-App, das hier ist
  # das echte lichess.org mit deinem Konto.
  webApps = [
    { name = "Lichess"; url = "https://lichess.org"; }
    { name = "Lumo (Proton KI)"; url = "https://lumo.proton.me"; }
    # Volland (Options-Analyse) hat keine Desktop-App: eigenes Fenster, liegt im Dock.
    { name = "Volland"; url = "https://vol.land/"; }
    { name = "X"; url = "https://x.com"; }
    { name = "Gmail"; url = "https://mail.google.com"; }
    # Loom hat keine Linux-App. Das ist die echte Loom-Seite als eigenes Fenster.
    # Aufnehmen geht über die Loom-Erweiterung in Brave (anleitung/08-programme.md).
    { name = "Loom"; url = "https://www.loom.com/looms/videos"; }
  ];

  # Eigene Ordner direkt in der Lesezeichenleiste (neben "Meine Lesezeichen").
  # Gibt es den Ordner in Brave schon, kommen nur die Links dazu, die dort noch fehlen.
  # Was du in Brave löschst, kommt nicht wieder.
  # Einzelne Links direkt in der Lesezeichenleiste (ohne Ordner, ein Klick)
  leistenLinks = [
    { name = "GitHub"; url = "https://github.com"; }
  ];
  braveStartOrdner = true; # Ordner "Start" mit den Startseiten
  youtubeInLeiste = true; # YouTube direkt in der Leiste
  # Einmal umsortieren (leer = nichts tun). Beispiel:
  # { aufloesen = { "Meine Lesezeichen" = "Tools"; }; loseLinks = "Tools"; reihenfolge = [ "Trading" "Tools" ]; }
  lesezeichenUmsortieren = { };

  weitereLesezeichenOrdner = [
    { name = "Entertainment"; children = [ ]; }
    {
      name = "Privacy";
      children = [
        { name = "Have I Been Pwned"; url = "https://haveibeenpwned.com"; }
        { name = "Mozilla Monitor"; url = "https://monitor.mozilla.org"; }
        { name = "KYC Not Me"; url = "https://kycnot.me"; }
        { name = "Privacy Guides"; url = "https://www.privacyguides.org"; }
        { name = "Awesome Privacy"; url = "https://awesome-privacy.xyz"; }
      ];
    }
  ];

  # Sierra-Chart-Tastenkürzel für die Befehls-Notiz auf dem Schreibtisch
  # (so wie du sie in Sierra Chart eingestellt hast). Leer [ ] = kein Abschnitt.
  sierraKuerzel = [
    { taste = "Strg+1"; aktion = "Buy"; }
    { taste = "Strg+2"; aktion = "Sell"; }
    { taste = "Strg+9"; aktion = "Flatten & Cancel"; }
  ];

  # Android-Apps, die nach einer Neuinstallation zurückkommen sollen (Befehl android-restore,
  # läuft auch am Ende der Android-Einrichtung). quelle = "play", "fdroid" oder "aurora".
  # Paketname: steht in der Play-Store- bzw. F-Droid-Adresse hinter "id=" bzw. "/packages/".
  androidWiederherstellen = [
    # { paket = "org.wikipedia"; name = "Wikipedia"; quelle = "fdroid"; }
  ];
}
