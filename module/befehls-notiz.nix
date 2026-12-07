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
    # ── Tab "Shortcuts" (tab = 1) ──
    {
      titel = "Aufnahme";
      tab = 1;
      eintraege = [
        { taste = "Alt+S"; text = "Screenshot"; }
        { taste = "Meta+Umschalt+R"; text = "Video (Bereich, nochmal = Stopp)"; }
        { taste = "Meta+Alt+R"; text = "Video (ganzer Bildschirm)"; }
        { taste = "Meta+D"; text = "Schreibtisch, dort liegt auch Kooha (Aufnahme)"; }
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
      pgrep -u "$(id -u)" -x plasmashell >/dev/null || exit 0
      echo "Desktop widgets changed: restarting the desktop shell (windows stay open) ..."
      systemctl --user restart plasma-plasmashell.service 2>/dev/null \
        || { pkill -u "$(id -u)" -x plasmashell; sleep 1; setsid plasmashell >/dev/null 2>&1 < /dev/null & }
    '';
  };
in
lib.mkIf (e.desktop == "kde") {
  # Name des Widgets: org.nixosconfig.befehle (module/schreibtisch.nix legt es an)
  environment.systemPackages = [ widget neuLaden ];

  systemd.user.services.widgets-stand-merken = {
    description = "Stand der eigenen Schreibtisch-Widgets merken";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${neuLaden}/bin/widgets-reload --merken"; };
  };
}
