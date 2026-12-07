# ──────────────────────────────────────────────────────────────────────
# Befehls-Notiz auf dem Schreibtisch (ersetzt die alte gelbe Haftnotiz).
# Eigenes kleines Plasma-Widget mit drei Tabs:
#   Befehle  – Suche, eigene To-dos zum Abhaken, Befehle mit Kopier-Knopf, Tasten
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
  abschnitte = [
    {
      titel = "Befehle";
      hinweis = "im Terminal";
      eintraege = [
        { befehl = "nixos-config-update"; text = "neue ZIP aus Dokumente einspielen"; }
        { befehl = "system-rollback"; text = "zurück zur letzten Version"; }
        { befehl = "system-help"; text = "alle Befehle"; }
        { befehl = "system-health"; text = "Gesundheitscheck"; }
        { befehl = "system-log"; text = "was zuletzt geändert wurde"; }
        { befehl = "claude"; text = "Claude nur in Dokumente (+ Sierra-Ordner)"; }
        { befehl = "terminal-claude"; text = "Claude im eigenen Terminal, ebenso nur Dokumente"; }
        { befehl = "pc-customize"; text = "Claude passt den PC an"; }
        { befehl = "folders"; text = "was liegt wo"; }
        { text = "<b>Dokumente/Obsidian</b> – alle Claude-Chats, Projekte, Gedächtnis, Artefakte"; }
        { befehl = "zip-cleanup"; text = "alte ZIPs weg"; }
        { befehl = "freetube-repair"; text = "FreeTube spielt nichts ab"; }
        { befehl = "video "; text = "Link dahinter einfügen – Video in mpv"; }
        { befehl = "translator-repair"; text = "Übersetzer meldet „rate limited“"; }
        { befehl = "system-backup"; text = "Sicherung"; }
        { befehl = "system-cleanup"; text = "Platz schaffen"; }
        { befehl = "disk-check"; text = "Festplatte prüfen"; }
        { befehl = "emergency-access"; text = "Notfall-Passwort"; }
        { befehl = "trading-log"; text = "Sierra/Ironbeam-Fehler sammeln (kopiert)"; }
        { befehl = "net-watch"; text = "Ping und Download/Upload live (Wave-Knopf „Netz“)"; }
        { befehl = "sierrachart-start"; text = "Sierra Chart starten"; }
        { befehl = "sierrachart-stop"; text = "Sierra Chart hängt: ganz beenden"; }
        { befehl = "ironbeam-start"; text = "Ironbeam starten"; }
        { befehl = "wave-log"; text = "Wave-Fehler sammeln"; }
        { befehl = "terminal-original"; text = "Konsole"; }
        { befehl = "note"; text = "Notizen"; }
        { befehl = "wallpaper-dynamic list"; text = "Hintergründe"; }
        { befehl = "desktop-log"; text = "Schreibtisch/Notiz-Fehler sammeln (kopiert)"; }
      ];
    }
    {
      titel = "Tasten";
      eintraege = [
        { taste = "Alt+S"; text = "Screenshot"; }
        { taste = "Meta+Umschalt+R"; text = "Video (Bereich, nochmal = Stopp)"; }
        { taste = "Meta+Alt+R"; text = "Video (ganzer Bildschirm)"; }
        { taste = "Meta+D"; text = "Schreibtisch, dort liegt auch Kooha (Aufnahme)"; }
        { taste = "Meta+H"; text = "Diktieren"; }
        { taste = "Meta+G"; text = "Fenster anordnen"; }
        { taste = "Meta+Y"; text = "übersetzen"; }
        { taste = "Meta+Umschalt+Y"; text = "im Chat Deutsch tippen → wird Englisch (dann Enter)"; }
        { taste = "Meta+Strg+V"; text = "Text in Android-App (Kindle) einfügen"; }
        { taste = "Meta+A"; text = "Arbeitsfenster"; }
        { taste = "Meta+B"; text = "Brave"; }
        { taste = "Meta+S"; text = "Sierra Chart"; }
        { taste = "Meta+Esc"; text = "nur Sierra Chart"; }
        { taste = "Meta+L"; text = "sperren"; }
        { taste = "Meta+V"; text = "Zwischenablage-Verlauf"; }
        { taste = "Meta+Pfeil"; text = "Fenster an Rand"; }
        { taste = "Meta+E"; text = "Dateien"; }
        { taste = "Strg+Alt+T"; text = "Konsole"; }
        { taste = "Meta+W"; text = "alle Fenster"; }
        { taste = "Strg+Esc"; text = "Systemmonitor"; }
        { taste = "Meta+."; text = "Emojis"; }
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
    eintraege = map (k: { taste = k.taste; text = lib.escapeXML k.aktion; }) sierra;
  };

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
in
lib.mkIf (e.desktop == "kde") {
  # Name des Widgets: org.nixosconfig.befehle (module/schreibtisch.nix legt es an)
  environment.systemPackages = [ widget ];
}
