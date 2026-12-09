# ──────────────────────────────────────────────────────────────────────
# Liste aller Skripte für den Ordner  Dokumente/Skripte  (module/skripte-ordner.nix).
# Pro Skript: Ordner (g), Name (n), was es macht, wann es läuft und wo das Original
# liegt. Daraus entstehen die README-Dateien. Neues Skript in der Config? Hier eine
# Zeile ergänzen, sonst fehlt es in der Übersicht (die Prüfung meldet das).
#
#   g      Gruppe (Unterordner, siehe "gruppen")
#   n      Name = Befehl im Terminal (bzw. Name des Hintergrund-Dienstes)
#   datei  Skript-Datei in der Config (wird als Kopie zum Lesen abgelegt)
#   modul  oder: das Skript steht direkt in dieser .nix-Datei. Ist es ein Befehl,
#          wird die fertige Fassung von diesem PC als Kopie abgelegt.
#   art    "befehl" (tippst du ein / Knopf / Taste), "hintergrund" (läuft von selbst),
#          "windows" (für den Windows-PC), "intern" (Baustein anderer Skripte)
#   was    was es macht      wann  wann es läuft      start  so startest du es
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{
  gruppen = {
    system = { ordner = "01-System-und-Updates"; titel = "System, Updates und GitHub"; };
    trading = { ordner = "02-Sierra-Chart-und-Ironbeam"; titel = "Sierra Chart und Ironbeam"; };
    aufnahme = { ordner = "03-Aufnahmen-und-Trade-Videos"; titel = "Bildschirm-Aufnahmen und Trade-Videos"; };
    schreibtisch = { ordner = "04-Schreibtisch-Widgets-Menues"; titel = "Schreibtisch, Dock, Widgets und Menüs neben der Uhr"; };
    android = { ordner = "05-Android-und-Kindle"; titel = "Android-Apps und Kindle"; };
    alltag = { ordner = "06-Alltags-Helfer"; titel = "Alltags-Helfer (Notizen, Übersetzer, Claude, Browser-Fenster)"; };
    waechter = { ordner = "07-Waechter-und-Gesundheit"; titel = "PC-Wächter, Hitze und Gesundheitscheck"; };
    windows = { ordner = "08-Windows-Backup-PC"; titel = "Für den Windows-PC (Backup-PC)"; };
    sicherheit = { ordner = "09-Einrichtung-und-Sicherheitsnetz"; titel = "Einrichtung, Rettung und Sicherheitsnetz"; };
  };

  skripte = [
    # ── 01 System ──
    { g = "system"; n = "config-update"; datei = "werkzeuge/config-update.sh"; was = "Übernimmt eine neue Config-Version von Claude in einem Rutsch: sucht die nixos-config-ZIP mit der höchsten Version in Dokumente und Downloads, übernimmt sie, wendet sie an und lädt sie auf GitHub hoch."; wann = "Wenn du eine neue Config-ZIP gespeichert hast."; }
    { g = "system"; n = "system-apply"; datei = "werkzeuge/system-apply.sh"; was = "Wendet geänderte Einstellungen an: prüft die Dateien, baut das System, schaltet um, merkt sich die Änderung im Verlauf und lädt sie auf GitHub hoch."; wann = "Nach jeder Änderung an einstellungen.nix, persoenlich.nix oder geraete/. config-update ruft es von selbst auf."; start = "system-apply \"was ich geändert habe\""; }
    { g = "system"; n = "system-test"; datei = "werkzeuge/system-test.sh"; was = "Baut deine Änderungen nur zur Probe und zeigt, welche Programme sich ändern würden. Am laufenden System ändert sich nichts."; wann = "Wenn du vorher sehen willst, ob alles klappt."; }
    { g = "system"; n = "system-update"; datei = "werkzeuge/system-update.sh"; was = "Holt die neuesten Programmversionen und Sicherheits-Updates."; wann = "Von Hand, wann du willst. Zusätzlich läuft auto-update am Wochenende nachts."; }
    { g = "system"; n = "auto-update"; modul = "module/alltag.nix"; art = "hintergrund"; was = "Automatische Updates: holt am Samstag und Sonntag um 3 Uhr nachts neue Versionen und baut sie. Aktiv werden sie erst beim nächsten Neustart. Hast du offene, nicht angewendete Änderungen, wird übersprungen."; wann = "Sa und So 3 Uhr nachts (Schalter autoUpdates)."; }
    { g = "system"; n = "system-rollback"; datei = "werkzeuge/system-rollback.sh"; was = "Geht zum vorherigen Systemstand zurück, wie die Windows-Systemwiederherstellung. Die Einstellungen werden mit zurückgestellt."; wann = "Wenn nach einer Änderung oder einem Update etwas nicht mehr geht."; }
    { g = "system"; n = "system-discard"; datei = "werkzeuge/system-discard.sh"; was = "Wirft Änderungen weg, die noch NICHT angewendet wurden."; wann = "Wenn du dich in den Einstellungen verschrieben hast und neu anfangen willst."; }
    { g = "system"; n = "system-cleanup"; datei = "werkzeuge/system-cleanup.sh"; was = "Löscht alte Systemstände und macht Platz auf der Festplatte. Das Boot-Menü wird danach aufgeräumt."; wann = "Wenn die Festplatte voll wird."; }
    { g = "system"; n = "system-log"; datei = "werkzeuge/system-log.sh"; was = "Zeigt, was wann geändert wurde: Version, Änderungen, Systemstände und den GitHub-Link."; wann = "Wenn du nachschauen willst, was sich geändert hat."; }
    { g = "system"; n = "system-settings"; datei = "werkzeuge/system-settings.sh"; was = "Öffnet die Einstellungen (alle Geräte und dieses Gerät) im Texteditor."; wann = "Wenn du Programme ein- oder ausschalten willst."; }
    { g = "system"; n = "system-help"; datei = "werkzeuge/system-help.sh"; was = "Kurze Übersicht aller Befehle, dieses Geräts und der Config-Version."; wann = "Wenn du einen Befehl vergessen hast."; }
    { g = "system"; n = "system-backup"; datei = "werkzeuge/system-backup.sh"; was = "Lädt deine Konfiguration mit dem ganzen Verlauf auf GitHub hoch. persoenlich.nix wird nie hochgeladen."; wann = "Von Hand. system-apply macht das sonst automatisch."; }
    { g = "system"; n = "github-connect"; datei = "werkzeuge/github-connect.sh"; was = "Verbindet deine Konfiguration einmalig mit deinem GitHub-Repository und lädt sie mit Verlauf hoch (persoenlich.nix bleibt privat)."; wann = "Einmal, bei der Einrichtung von GitHub."; start = "github-connect https://github.com/NAME/REPO"; }
    { g = "system"; n = "zip-cleanup"; modul = "module/alltag.nix"; was = "Schiebt alte nixos-config-ZIPs in den Papierkorb, die neuesten 3 bleiben."; wann = "Wenn sich zu viele Config-ZIPs angesammelt haben."; start = "zip-cleanup     (oder: zip-cleanup 5  → behält 5)"; }
    { g = "system"; n = "folders"; modul = "module/alltag.nix"; was = "Zeigt, was wo liegt: Erklärung der wichtigen Ordner und ein Baum von Dokumente."; wann = "Wenn du etwas suchst."; start = "folders     (tiefer: folders 3)"; }
    { g = "system"; n = "language-switch"; modul = "module/sprache.nix"; was = "Stellt den Schreibtisch auf Englisch oder Deutsch um."; wann = "Von Hand."; start = "language-switch en     (zurück: language-switch de)"; }
    { g = "system"; n = "desktop-switch"; modul = "module/desktop.nix"; was = "Wechselt die Oberfläche dieses Geräts (z. B. KDE oder GNOME). Ändert dafür die Datei deines Geräts in geraete/."; wann = "Von Hand, selten."; }
    { g = "system"; n = "game-performance"; modul = "module/cachyos.nix"; was = "Startet ein Programm mit Höchstleistung (wie bei CachyOS), Bildschirmschoner und Standby sind solange aus."; wann = "Von Hand, z. B. für Spiele."; start = "game-performance sierrachart-start"; }

    # ── 02 Trading ──
    { g = "trading"; n = "sierrachart-start"; datei = "werkzeuge/sierrachart-start.sh"; was = "Startet Sierra Chart unter Wine. Beim ersten Mal installiert es sich selbst. Mit Nummer startet es eine weitere Instanz."; wann = "Beim Klick auf Sierra Chart im Dock oder Meta+S."; start = "sierrachart-start     (Instanz 2: sierrachart-start 2)"; }
    { g = "trading"; n = "sierrachart-install"; datei = "werkzeuge/sierrachart-install.sh"; was = "Installiert Sierra Chart (neu) aus der offiziellen ZIP oder übernimmt deinen Sierra-Chart-Ordner von Windows."; wann = "Beim ersten Start von selbst, sonst von Hand."; start = "sierrachart-install     (oder: sierrachart-install ORDNER)"; }
    { g = "trading"; n = "sierrachart-stop"; datei = "werkzeuge/sierrachart-stop.sh"; was = "Schließt Sierra Chart komplett, auch hängende unsichtbare Teile in Wine."; wann = "Wenn Sierra Chart kein Fenster zeigt oder nicht reagiert. Danach im Dock neu anklicken."; }
    { g = "trading"; n = "sierrachart-only"; modul = "module/helfer.nix"; was = "Notfall-Knopf: minimiert alle Fenster außer Sierra Chart."; wann = "Meta+Esc oder von Hand."; }
    { g = "trading"; n = "sierrachart-backup"; modul = "module/helfer.nix"; was = "Sichert deinen Sierra-Chart-Ordner (Chartbooks, Studien, Einstellungen) in den Sicherungsordner aus den Einstellungen (sierraChartSicherung)."; wann = "Jeden Abend um 23:30 von selbst (wenn ein Sicherungsordner eingestellt ist), sonst von Hand."; }
    { g = "trading"; n = "sierra-mcp-install"; datei = "werkzeuge/sierra-mcp-install.sh"; was = "Richtet den Open-Source-Baustein ein, mit dem Claude Sierra Chart lesen kann (nur lesen, keine Orders), und meldet ihn in Claude Code und Claude Desktop an."; wann = "Einmal von Hand (Schalter sierraKiMcp). Anleitung: anleitung/21-sierra-ki-mcp.md."; }
    { g = "trading"; n = "trading-icons"; datei = "werkzeuge/trading-icons.sh"; was = "Holt die echten Programm-Symbole aus Sierra Chart und Ironbeam (wie unter Windows) und setzt sie aufs Dock."; wann = "Von selbst bei system-apply und dock-reset."; }
    { g = "trading"; n = "ironbeam-start"; datei = "werkzeuge/ironbeam-start.sh"; was = "Startet die Ironbeam-App unter Wine. Beim ersten Mal installiert sie sich selbst."; wann = "Beim Klick auf Ironbeam im Dock."; }
    { g = "trading"; n = "ironbeam-install"; datei = "werkzeuge/ironbeam-install.sh"; was = "Installiert die Ironbeam-App (neu), in einer eigenen Wine-Umgebung getrennt von Sierra Chart."; wann = "Beim ersten Start von selbst, sonst von Hand."; }
    { g = "trading"; n = "ironbeam-stop"; datei = "werkzeuge/ironbeam-stop.sh"; was = "Schließt Ironbeam komplett, auch wenn es hängt oder einen Fehler zeigt."; wann = "Wenn Ironbeam hängt. Danach im Dock neu anklicken."; }
    { g = "trading"; n = "ironbeam-nachbar"; datei = "werkzeuge/ironbeam-nachbar.py"; art = "hintergrund"; was = "Hört im Heimnetz mit, ob Ironbeam auf einem anderen PC (z. B. dem Windows-PC) läuft, und warnt dich dann."; wann = "Läuft im Hintergrund, solange du angemeldet bist."; }
    { g = "trading"; n = "trading-log"; datei = "werkzeuge/trading-log.sh"; was = "Sammelt alles zur Sierra-Chart- und Ironbeam-Installation in Dokumente/trading-log.txt und in die Zwischenablage, um es Claude zu schicken."; wann = "Wenn Sierra Chart oder Ironbeam Probleme machen."; }
    { g = "trading"; n = "news-wecker"; datei = "werkzeuge/news-wecker.py"; was = "Rote US-News von Forex Factory für das Widget US-News, klingelt X Minuten vor jeder News (Einstellungen im Widget)."; wann = "Läuft immer im Hintergrund (Dienst news-wecker), holt die Liste alle 2 Stunden."; start = "news-wecker     (Liste im Terminal; news-wecker test = Ton probieren)"; }
    { g = "trading"; n = "cme-liquidity"; datei = "werkzeuge/cme-liquiditaet.py"; was = "Öffnet das CME Liquidity Tool als eigenes kleines Fenster ohne Brave, Menge vorbelegt."; wann = "Klick auf das Widget bzw. das Symbol neben der Uhr, oder von Hand."; }
    { g = "trading"; n = "handelszeit"; modul = "module/alltag.nix"; art = "hintergrund"; was = "Während der Handelszeit: kein Standby und keine Bildschirmsperre."; wann = "Beim Anmelden und Mo bis Fr zu Beginn der Handelszeit."; }

    # ── 03 Aufnahmen ──
    { g = "aufnahme"; n = "trade-aufnahme"; datei = "werkzeuge/trade-aufnahme.py"; art = "hintergrund"; was = "Nimmt den Bildschirm automatisch auf, solange in Sierra Chart eine Position offen ist. Name: Datum_Uhrzeit_Trade-N."; wann = "Läuft im Hintergrund (Schalter tradeAufnahme)."; }
    { g = "aufnahme"; n = "trade-sound"; datei = "werkzeuge/trade-ton.py"; was = "Schickt den Ton dieses PCs zusätzlich an den Elgato-Ausgang, damit die Trade-Videos auf dem Backup-PC Ton haben. Dein Headset bleibt wie es ist."; wann = "Läuft im Hintergrund. Ausgang von Hand wählen: trade-sound choose."; start = "trade-sound choose     (zurück auf automatisch: trade-sound auto)"; }
    { g = "aufnahme"; n = "trade-aufnahme-empfaenger"; datei = "werkzeuge/trade-aufnahme-empfaenger.py"; art = "hintergrund"; was = "Auf einem Backup-PC mit NixOS: nimmt das Bild der Elgato-Capture-Karte auf, solange der Trading-PC einen offenen Trade meldet."; wann = "Nur auf dem Backup-PC, im Hintergrund."; }
    { g = "aufnahme"; n = "screen-record"; datei = "werkzeuge/screen-record.sh"; was = "Bildschirm-Aufnahme für das Aufnahme-Menü neben der Uhr (ganzer Bildschirm oder Bereich, mit/ohne Ton)."; wann = "Über das Aufnahme-Menü oder Meta+Shift+R / Meta+Alt+R."; }
    { g = "aufnahme"; n = "screenshot"; modul = "module/helfer.nix"; was = "Bildschirmfoto von einem Bereich, den du mit der Maus aufziehst."; wann = "Alt+S oder von Hand."; }
    { g = "aufnahme"; n = "kooha-rename"; modul = "module/kooha.nix"; art = "hintergrund"; was = "Benennt fertige Kooha-Aufnahmen in Datum_Uhrzeit_Kooha um (nur wenn Kooha eingeschaltet ist)."; wann = "Im Hintergrund, wenn Kooha an ist."; }
    { g = "aufnahme"; n = "obs-einrichten"; modul = "module/obs.nix"; art = "hintergrund"; was = "Richtet OBS beim ersten Mal fertig ein."; wann = "Einmal beim Anmelden."; }

    # ── 04 Schreibtisch ──
    { g = "schreibtisch"; n = "dock-reset"; modul = "module/dock.nix"; was = "Stellt das Dock sofort wieder in deine feste Reihenfolge (mit Trennstrichen). Von Hand Angeheftetes fliegt raus."; wann = "Von Hand. Beim Anmelden und nach system-apply läuft es sanft (dein Angeheftetes bleibt)."; }
    { g = "schreibtisch"; n = "widgets-reload"; modul = "module/befehls-notiz.nix"; was = "Lädt Leiste und Schreibtisch neu, aber nur wenn sich eines der eigenen Widgets geändert hat. Fenster bleiben offen."; wann = "Von selbst nach system-apply."; }
    { g = "schreibtisch"; n = "desktop-save-layout"; modul = "module/schreibtisch.nix"; was = "Merkt sich je Monitor (am Monitor selbst erkannt, nicht am Anschluss), wo die Miniprogramme auf dem Schreibtisch liegen."; wann = "Von Hand, nachdem du etwas absichtlich umgestellt hast."; }
    { g = "schreibtisch"; n = "desktop-restore-layout"; modul = "module/schreibtisch.nix"; was = "Setzt die Miniprogramme wieder genau an die gemerkte Stelle."; wann = "Von selbst bei jeder Anmeldung und nach jedem Update, oder von Hand."; }
    { g = "schreibtisch"; n = "desktop-show-layout"; modul = "module/schreibtisch.nix"; was = "Zeigt, welcher Monitor wo hängt und welche Anordnung gespeichert ist."; wann = "Wenn die Anordnung nicht stimmt, zum Nachsehen."; }
    { g = "schreibtisch"; n = "schreibtisch-layout"; datei = "werkzeuge/schreibtisch-layout.py"; art = "intern"; was = "Baustein von desktop-save-layout, desktop-restore-layout und desktop-show-layout: liest und setzt die Positionen der Miniprogramme je Monitor (erkannt an Name und Seriennummer des Monitors)."; wann = "Beim Anmelden, nach system-apply und wenn du einen der drei Befehle startest."; }
    { g = "schreibtisch"; n = "leiste-aufraeumen"; datei = "werkzeuge/leiste-aufraeumen.py"; art = "intern"; was = "Baustein von dock-reset: trägt in die Datei der Leiste ein, welche Programm-Symbole im Systembereich neben der Uhr versteckt bleiben, und prüft, ob das schon drinsteht."; wann = "Beim Anmelden, nach system-apply und bei dock-reset --leiste."; }
    { g = "schreibtisch"; n = "clocks-align"; modul = "module/schreibtisch.nix"; was = "Richtet die Uhren auf dem Schreibtisch exakt aus (gleiche Größe, Höhe, Abstände, mittig) und speichert das."; wann = "Von Hand."; }
    { g = "schreibtisch"; n = "desktop-log"; modul = "module/schreibtisch.nix"; was = "Sammelt Infos zur Schreibtisch-Einrichtung in Dokumente/desktop-log.txt und in die Zwischenablage, um sie Claude zu schicken."; wann = "Wenn am Schreibtisch etwas nicht stimmt."; }
    { g = "schreibtisch"; n = "theme-switch"; modul = "module/designs.nix"; was = "Liste aller installierten Designs, Auswahl per Klick."; wann = "Von Hand."; }
    { g = "schreibtisch"; n = "wallpaper-mode"; modul = "module/btc-chart.nix"; was = "Hintergrund: Live-BTC-Chart, Bilder im Wechsel, nächstes oder zufälliges Bild. Wie der Hintergrund-Knopf neben der Uhr."; wann = "Über den Knopf neben der Uhr oder von Hand."; start = "wallpaper-mode chart     (oder: rotate, next, random)"; }
    { g = "schreibtisch"; n = "wallpaper-dynamic"; modul = "module/hintergrundbilder.nix"; was = "Hintergrund, der dem Sonnenstand folgt (morgens hell, abends dunkel), auf allen Bildschirmen gleich."; wann = "Von Hand."; start = "wallpaper-dynamic Lakeside     (alle: wallpaper-dynamic list)"; }
    { g = "schreibtisch"; n = "hintergrund-wechseln"; modul = "module/hintergrundbilder.nix"; was = "Setzt dasselbe zufällige Bild auf alle Bildschirme und wechselt es regelmäßig."; wann = "Im Hintergrund (Diashow) oder von Hand."; start = "wallpaper-shuffle"; }
    { g = "schreibtisch"; n = "wallpaper-sync"; modul = "module/hintergrundbilder.nix"; art = "hintergrund"; was = "Änderst du den Hintergrund auf einem Bildschirm, gilt er sofort für alle."; wann = "Läuft im Hintergrund."; }
    { g = "schreibtisch"; n = "spotify-menu"; datei = "werkzeuge/spotify-menu.sh"; was = "Steuert das Spotify-Menü neben der Uhr (spielt ohne Fenster, braucht Premium)."; wann = "Das Menü ruft es auf. Von Hand z. B. spotify-menu status."; start = "spotify-menu status"; }
    { g = "schreibtisch"; n = "spotify-login"; modul = "module/spotify-menue.nix"; was = "Einmal bei Spotify anmelden, damit das Spotify-Menü spielen kann."; wann = "Einmal."; }
    { g = "schreibtisch"; n = "ki-app"; datei = "pakete/ki-menue/ki-app.py"; was = "Startet deine KI-Assistenten für das KI-Menü und das Dock: echte App, wenn installiert, sonst das KI-Fenster."; wann = "Über das KI-Menü oder von Hand."; start = "ai-app open grok     (Liste: ai-app list)"; }
    { g = "schreibtisch"; n = "ki-fenster"; datei = "werkzeuge/ki-fenster.py"; was = "Schlankes eigenes Fenster für KIs ohne Linux-App (Perplexity, Grok, Z.ai, ChatGPT), getrennt von Brave."; wann = "Über das KI-Menü."; start = "ai-window"; }
    { g = "schreibtisch"; n = "proton-fenster"; datei = "werkzeuge/proton-fenster.py"; was = "Schlankes eigenes Fenster für die Proton-Web-Apps, getrennt von Brave. Ein Login gilt für alle Proton-Apps."; wann = "Über das Proton-Menü oder das Dock."; start = "proton-window"; }
    { g = "schreibtisch"; n = "proton-app"; modul = "module/proton-apps.nix"; was = "Öffnet eine Proton-App und wählt dabei das Schlankste, was da ist (echte App oder Proton-Fenster)."; wann = "Über das Proton-Menü oder das Dock."; }
    { g = "schreibtisch"; n = "headset-indicator"; datei = "pakete/headset-anzeige/headset-anzeige.py"; was = "Headset-Symbol unten rechts mit Akku und Einstellungen."; wann = "Läuft ab der Anmeldung. Von Hand neu starten: headset-indicator."; }
    { g = "schreibtisch"; n = "kalender-abruf"; datei = "werkzeuge/kalender-abruf.py"; art = "intern"; was = "Holt die Termine aus deinem Kalender-Freigabe-Link (z. B. Proton, nur lesen) für das Kalender-Widget."; wann = "Das Widget ruft es regelmäßig auf."; }
    { g = "schreibtisch"; n = "kalender-melden"; modul = "module/schreibtisch-widgets.nix"; art = "intern"; was = "Zeigt eine Termin-Erinnerung als Benachrichtigung mit Ton."; wann = "Das Kalender-Widget ruft es auf."; }
    { g = "schreibtisch"; n = "kalender-gnome"; datei = "werkzeuge/kalender-gnome.py"; art = "intern"; was = "Bringt den Kalender-Freigabe-Link in den GNOME-Kalender (nur auf GNOME-Geräten)."; wann = "Von calendar-link aufgerufen."; }
    { g = "schreibtisch"; n = "calendar-link"; modul = "module/schreibtisch-widgets.nix"; was = "Übernimmt den Kalender-Freigabe-Link in den GNOME-Kalender (nur GNOME)."; wann = "Von selbst beim Anmelden auf GNOME-Geräten."; }
    { g = "schreibtisch"; n = "android-apps"; datei = "pakete/android-menue/android-apps.py"; was = "Liste der installierten Android-Apps für das Android-Menü; startet eine App per Klick."; wann = "Über das Android-Menü oder von Hand."; start = "android-apps     (Menü als Fenster: android-apps menu)"; }

    # ── 05 Android und Kindle ──
    { g = "android"; n = "kindle"; modul = "module/kindle.nix"; was = "Startet die echte Kindle-App (Android) mit allen Büchern und deinen PDFs. Beim ersten Klick: Einrichtung im Terminal."; wann = "Klick auf Kindle oder von Hand."; }
    { g = "android"; n = "kindle-setup"; modul = "module/kindle.nix"; was = "Führt die Kindle-Einrichtung nochmal aus (fertige Schritte werden übersprungen)."; wann = "Wenn Kindle nicht richtig eingerichtet ist."; }
    { g = "android"; n = "kindle-usb"; modul = "module/kindle.nix"; was = "Kopiert die PDFs vom angesteckten Kindle (USB) nach Dokumente/Kindle-Dokumente."; wann = "Wenn der Kindle per Kabel dran ist."; }
    { g = "android"; n = "android-fix"; modul = "module/kindle.nix"; was = "Macht Android alltagstauglich: Bildschirmtastatur aus, deutsche Tastatur, Android auf Deutsch."; wann = "Einmal von selbst, sonst von Hand."; }
    { g = "android"; n = "android-paste"; modul = "module/kindle.nix"; was = "Tippt die Zwischenablage (z. B. ein Passwort aus Bitwarden) Taste für Taste ins angeklickte Feld einer Android-App."; wann = "Meta+Strg+V."; }
    { g = "android"; n = "android-paste.py"; datei = "werkzeuge/android-paste.py"; art = "intern"; was = "Der Teil von android-paste, der die Tasten wirklich tippt."; wann = "Von android-paste aufgerufen."; }
    { g = "android"; n = "android-clipboard-push"; datei = "werkzeuge/android-clipboard.py"; was = "Gibt Android dieselbe Zwischenablage wie dem PC, damit normales Strg+V in Android-Apps geht."; wann = "Im Hintergrund. Prüfen: android-clipboard-push --test."; start = "android-clipboard-push --test"; }
    { g = "android"; n = "android-install"; modul = "module/kindle.nix"; was = "Installiert eine Android-App aus einer APK-Datei."; wann = "Doppelklick auf eine .apk in Dolphin oder von Hand."; start = "android-install datei.apk"; }
    { g = "android"; n = "android-start"; modul = "module/kindle.nix"; was = "Startet eine installierte Android-App (fährt Android vorher hoch, wenn nötig)."; wann = "Von Hand oder über Menüs."; start = "android-start paket.name"; }
    { g = "android"; n = "android-schlafen"; modul = "module/kindle.nix"; art = "hintergrund"; was = "Ist länger als 15 Minuten keine Android-App offen, wird Android ganz beendet und gibt Arbeitsspeicher frei."; wann = "Läuft im Hintergrund."; }

    # ── 06 Alltag ──
    { g = "alltag"; n = "note"; modul = "module/notizen.nix"; was = "Öffnet deine Notizen (~/Notizen/Notizen.md) im Editor micro mit VS-Code-Tasten (Strg+S speichern, Strg+Q schließen)."; wann = "Von Hand."; start = "note     (eigene Datei: note trading)"; }
    { g = "alltag"; n = "notizen-abgleich"; datei = "werkzeuge/notizen-abgleich.py"; art = "hintergrund"; was = "Gleicht den Notizen-Tab der Befehls-Notiz mit einer Notiz in Standard Notes ab (damit sie auch am Handy steht). Löscht nie."; wann = "Im Hintergrund, nur wenn eingeschaltet (notes-sync-on)."; start = "notes-sync status"; }
    { g = "alltag"; n = "notes-connect"; modul = "module/befehls-notiz.nix"; was = "Einmalige Anmeldung bei Standard Notes für den Notizen-Abgleich."; wann = "Einmal nach notes-sync-on."; }
    { g = "alltag"; n = "work-window"; modul = "module/arbeitsfenster.nix"; was = "Ein Brave-Fenster mit Tabs: Terminal, Claude, Notizen, X. Wechsel mit Strg+1 bis Strg+4."; wann = "Meta+A oder von Hand."; }
    { g = "alltag"; n = "arrange-windows"; modul = "module/fenster-anordnen.nix"; was = "Ordnet die Fenster an: Brave links, Spotify rechts oben, Terminal rechts unten."; wann = "Meta+G oder von Hand."; }
    { g = "alltag"; n = "translate-selection"; modul = "module/uebersetzer.nix"; was = "Übersetzt markierten Text ins Deutsche und zeigt ihn in einem kleinen Fenster."; wann = "Meta+Y."; }
    { g = "alltag"; n = "translate-chat"; modul = "module/uebersetzer.nix"; was = "Ersetzt deinen deutschen Text im Chat-Eingabefeld durch Englisch. Abschicken machst du selbst."; wann = "Meta+Shift+Y."; }
    { g = "alltag"; n = "translator-repair"; modul = "module/uebersetzer.nix"; was = "Sucht einen funktionierenden Übersetzungs-Server, wenn der Übersetzer nichts mehr liefert."; wann = "Stündlich von selbst, sonst von Hand."; }
    { g = "alltag"; n = "claude"; modul = "module/pc-anpassen.nix"; was = "Claude im Terminal, aber nur in Dokumente und im Sierra-Chart-Ordner (wechselt von selbst dorthin), nie im ganzen PC."; wann = "Von Hand."; }
    { g = "alltag"; n = "terminal-claude"; modul = "module/notizen.nix"; was = "Terminal mit zwei Tabs: normal und Claude."; wann = "Von Hand."; }
    { g = "alltag"; n = "pc-customize"; modul = "module/pc-anpassen.nix"; was = "KI-Chat, der dir in Dokumente/Mini-Programme kleine Programme schreibt und den PC anpasst."; wann = "Symbol PC anpassen (Claude) oder von Hand."; }
    { g = "alltag"; n = "claude-memory"; modul = "module/obsidian.nix"; was = "Startet Claude im Obsidian-Tresor (kennt alle Chats und Notizen)."; wann = "Von Hand."; }
    { g = "alltag"; n = "claude-export-import"; modul = "module/obsidian.nix"; was = "Macht aus dem neuesten Claude-Export in Downloads Obsidian-Notizen (bleibt auf dem PC, nie auf GitHub)."; wann = "Nach einem Claude-Datenexport."; }
    { g = "alltag"; n = "claude-export-umwandeln"; datei = "werkzeuge/claude-export.py"; art = "intern"; was = "Der Teil von claude-export-import, der den Export in Notizen umwandelt."; wann = "Von claude-export-import aufgerufen."; }
    { g = "alltag"; n = "video"; modul = "module/programme.nix"; was = "Spielt ein YouTube-Video direkt in mpv mit dem neuesten yt-dlp."; wann = "Von Hand."; start = "video https://youtube.com/..."; }
    { g = "alltag"; n = "youtube-fenster"; modul = "module/youtube-fenster.nix"; was = "YouTube im eigenen Fenster mit eigenem Profil, Werbung geblockt."; wann = "YouTube-Symbol im Dock oder von Hand."; start = "youtube-window"; }
    { g = "alltag"; n = "freetube-repair"; modul = "module/programme.nix"; was = "Wenn FreeTube nichts mehr abspielt: neueste Version holen, Zwischenspeicher leeren (Abos bleiben), neu starten."; wann = "Von Hand."; }
    { g = "alltag"; n = "web-app"; modul = "module/webapps.nix"; was = "Öffnet eine Web-App (z. B. Proton Mail) als eigenes Fenster."; wann = "Über die Symbole der Web-Apps."; }
    { g = "alltag"; n = "net-watch"; modul = "module/wave.nix"; was = "Netzwerk live: Ping zu Router und Internet, Download und Upload."; wann = "Wave-Knopf Netz oder von Hand."; }
    { g = "alltag"; n = "wave-log"; modul = "module/wave.nix"; was = "Speichert Wave-Fehlermeldungen in Dokumente/wave-fehler.txt und die Zwischenablage, für Claude."; wann = "Wenn Wave Probleme macht."; }
    { g = "alltag"; n = "brave-lesezeichen"; modul = "module/browser.nix"; art = "hintergrund"; was = "Trägt fehlende Lesezeichen-Ordner in Brave ein. Überschreibt nie etwas."; wann = "Beim Anmelden bzw. sobald Brave zu ist."; }
    { g = "alltag"; n = "news-wecker"; modul = "module/news-wecker.nix"; art = "hintergrund"; was = "Holt den Wirtschaftskalender und plant Alarme vor wichtigen News."; wann = "Im Hintergrund."; }
    { g = "alltag"; n = "wecker-sync"; datei = "werkzeuge/wecker-sync.py"; was = "Wecker auf PC und Handy (ntfy): stellen, löschen, Aus gilt für beide. Das Wecker-Symbol neben der Uhr nutzt ihn."; wann = "Wecker-Symbol, News-Wecker oder von Hand."; start = "wecker-sync handy"; }
    { g = "alltag"; n = "wecker-klingeln"; modul = "module/nachtlicht-wecker.nix"; art = "hintergrund"; was = "Lässt deinen Wecker klingeln."; wann = "Zur eingestellten Weckzeit."; }

    # ── 07 Wächter ──
    { g = "waechter"; n = "system-waechter"; datei = "werkzeuge/system-waechter.py"; art = "hintergrund"; was = "Meldet sich, wenn der PC zu heiß wird oder Sierra Chart Probleme hat. Schreibt jede Minute eine Zeile für den Wochenbericht."; wann = "Läuft im Hintergrund."; }
    { g = "waechter"; n = "heat-report"; modul = "module/waechter.nix"; was = "Kurzer Bericht, wenn der PC heiß ist: Temperatur der letzten 10 Minuten, größte Verbraucher, Drosselung. Landet in Dokumente/Berichte."; wann = "Von Hand."; }
    { g = "waechter"; n = "heat-watch"; modul = "module/waechter.nix"; was = "Temperatur als Live-Kurve der letzten 10 Minuten im Terminal. Strg+C beendet."; wann = "Wave-Knopf Hitze oder von Hand."; }
    { g = "waechter"; n = "heat-week"; modul = "module/waechter.nix"; was = "Wochenbericht zur Hitze aus der Langzeit-Aufzeichnung des Wächters."; wann = "Von Hand."; }
    { g = "waechter"; n = "system-health"; modul = "module/gesundheit.nix"; was = "Prüft den PC (Festplatte, Dienste, Updates ...) und zeigt das Ergebnis."; wann = "Jeden Sonntag von selbst, sonst von Hand."; }
    { g = "waechter"; n = "gesundheit-pruefen"; modul = "module/gesundheit.nix"; art = "hintergrund"; was = "Der Gesundheitscheck selbst; legt den Bericht in den Home-Ordner."; wann = "Jeden Sonntag."; }

    # ── 08 Windows ──
    { g = "windows"; n = "trade-aufnahme-empfaenger.ps1"; datei = "windows/trade-aufnahme-empfaenger.ps1"; art = "windows"; was = "Für den Windows-Backup-PC: hört, ob der Trading-PC einen offenen Trade meldet, und lässt OBS das Bild der Elgato aufnehmen."; wann = "Läuft auf dem Windows-PC im Hintergrund, nachdem du es eingerichtet hast."; }
    { g = "windows"; n = "trade-aufnahme-einrichten.cmd"; datei = "windows/trade-aufnahme-einrichten.cmd"; art = "windows"; was = "Richtet den Trade-Aufnahme-Empfänger auf dem Windows-PC ein (Doppelklick)."; wann = "Einmal auf dem Windows-PC (Anleitung 19)."; }
    { g = "windows"; n = "trade-aufnahme-entfernen.cmd"; datei = "windows/trade-aufnahme-entfernen.cmd"; art = "windows"; was = "Entfernt den Trade-Aufnahme-Empfänger wieder vom Windows-PC."; wann = "Nur wenn du ihn nicht mehr willst."; }
    { g = "windows"; n = "ironbeam-melder.ps1"; datei = "windows/ironbeam-melder.ps1"; art = "windows"; was = "Für den Windows-PC: meldet alle 10 Sekunden ins Heimnetz, ob Ironbeam dort läuft. Der NixOS-PC warnt dich dann. Liest nur."; wann = "Läuft auf dem Windows-PC im Hintergrund, nachdem du es eingerichtet hast."; }
    { g = "windows"; n = "ironbeam-melder-einrichten.cmd"; datei = "windows/ironbeam-melder-einrichten.cmd"; art = "windows"; was = "Richtet den Ironbeam-Melder auf dem Windows-PC ein (Doppelklick)."; wann = "Einmal auf dem Windows-PC (Anleitung 18)."; }
    { g = "windows"; n = "ironbeam-melder-entfernen.cmd"; datei = "windows/ironbeam-melder-entfernen.cmd"; art = "windows"; was = "Entfernt den Ironbeam-Melder wieder vom Windows-PC."; wann = "Nur wenn du ihn nicht mehr willst."; }

    # ── 09 Einrichtung und Sicherheit ──
    { g = "sicherheit"; n = "einrichten.sh"; datei = "einrichten.sh"; art = "intern"; was = "Einmalig nach der NixOS-Installation: richtet die Config ein (Hardware erkennen, Git anlegen, erstes Anwenden)."; wann = "Einmal nach der Installation."; start = "bash ~/nixos-config/einrichten.sh"; }
    { g = "sicherheit"; n = "zip-import.sh"; datei = "zip-import.sh"; art = "intern"; was = "Übernimmt eine neue Version aus Claudes ZIP, ohne deine Hardware-Dateien, deinen Anmeldenamen und persoenlich.nix zu verlieren."; wann = "config-update ruft es auf."; }
    { g = "sicherheit"; n = "gemeinsam.sh"; datei = "werkzeuge/gemeinsam.sh"; art = "intern"; was = "Gemeinsame Bausteine für alle system-Befehle: Farben, Protokoll, Ja/Nein-Fragen, welches Gerät das ist."; wann = "Steckt in jedem system-Befehl."; }
    { g = "sicherheit"; n = "pre-commit"; datei = "werkzeuge/git-hooks/pre-commit"; art = "intern"; was = "Sicherheitsnetz: persoenlich.nix, geraete/ und hardware/ landen nie in einem Commit, der Anmeldename wird neutralisiert."; wann = "Vor jedem Commit (jede Änderung)."; }
    { g = "sicherheit"; n = "pre-push"; datei = "werkzeuge/git-hooks/pre-push"; art = "intern"; was = "Sicherheitsnetz vor jedem Upload: stoppt, wenn ein Commit deinen Anmeldenamen, ein privates Wort oder eine private Datei enthält."; wann = "Vor jedem Upload zu GitHub."; }
    { g = "sicherheit"; n = "emergency-access"; datei = "werkzeuge/emergency-access.sh"; was = "Setzt EINMAL ein Notfall-Passwort für den Administrator (root). Damit setzt du dein normales Passwort bei Strg+Alt+F2 zurück, ohne USB-Stick."; wann = "Einmal."; }
    { g = "sicherheit"; n = "rescue-usb-build"; datei = "werkzeuge/rescue-usb-build.sh"; was = "Baut deinen Rettungs-Stick (deutsche Tastatur, Anleitung, Symbol Passwort retten) und legt ihn auf den Ventoy-Stick."; wann = "Einmal, und nach großen Änderungen."; }
    { g = "sicherheit"; n = "installer-usb-build"; datei = "werkzeuge/installer-usb-build.sh"; was = "Baut einen Installations-Stick für EIN Gerät (z.B. für einen Freund): grafischer Installer, Sprache, Tastatur und Zeitzone aus der Gerätedatei, neben Windows, verschlüsselt. Ohne deine privaten Dateien. Nach der Installation richtet sich alles beim ersten Anmelden selbst ein."; wann = "Wenn ein neuer PC NixOS bekommt."; start = "installer-usb-build <gerät>"; }
    { g = "sicherheit"; n = "passwort-retten"; datei = "pakete/rettungsstick/passwort-retten.sh"; art = "intern"; was = "Läuft auf dem Rettungs-Stick: entsperrt die Festplatte, zeigt deine Benutzer und setzt ein neues Passwort."; wann = "Nur im Notfall vom Rettungs-Stick aus."; }
    { g = "sicherheit"; n = "disk-check"; datei = "werkzeuge/disk-check.sh"; was = "Zeigt, ob die Systemfestplatte verschlüsselt ist."; wann = "Von Hand."; }
    { g = "sicherheit"; n = "disk-recovery-key"; datei = "werkzeuge/disk-recovery-key.sh"; was = "Erstellt einen zusätzlichen Notfallschlüssel für die verschlüsselte Festplatte (wie der BitLocker-Schlüssel). Dein Passwort bleibt gültig."; wann = "Einmal, Schlüssel gut aufheben."; }
    { g = "sicherheit"; n = "erste-schritte"; modul = "module/erster-start.nix"; was = "Zeigt einmal die ersten Schritte nach der Installation."; wann = "Einmal beim ersten Anmelden, sonst von Hand."; start = "first-steps"; }
    { g = "sicherheit"; n = "vorlagen-anlegen"; modul = "module/erster-start.nix"; art = "hintergrund"; was = "Legt Programm-Einstellungen vorab an (nur wenn sie fehlen)."; wann = "Beim Anmelden."; }
    { g = "sicherheit"; n = "programme-fertig-melden"; modul = "module/erster-start.nix"; art = "hintergrund"; was = "Meldet sich einmal, sobald alle Flatpak-Programme installiert sind."; wann = "Nach der Installation."; }
    { g = "sicherheit"; n = "monitore-einstellen"; modul = "module/monitore.nix"; art = "hintergrund"; was = "Stellt die Monitore fest ein (Auflösung, Hz, Drehung, Anordnung)."; wann = "Beim Anmelden."; }
    { g = "sicherheit"; n = "distrobox-boxen-anlegen"; modul = "module/distrobox.nix"; art = "hintergrund"; was = "Legt die Debian-, Fedora- und Arch-Boxen an (für Programme anderer Linux-Systeme)."; wann = "Einmal, wenn eingeschaltet."; }
  ];
}
