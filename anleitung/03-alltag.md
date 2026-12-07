# Alltag: So bedienst du dein System

Du änderst nur **zwei Dateien**:
- `~/nixos-config/einstellungen.nix` – gilt für **alle** Geräte (Programme, Sprache ...)
- `~/nixos-config/persoenlich.nix` – Lesezeichen und Brave-Startseiten (nie Passwörter oder E-Mail-Adressen)
- `~/nixos-config/geraete/<gerät>.nix` – nur für **ein** Gerät (Desktop, Kernel, Gaming, Sierra Chart ...).
  Hier kannst du auch jeden Schalter aus einstellungen.nix für dieses Gerät überschreiben.

Tipp: Änderungen an einem Gerät gelten erst auf den anderen, wenn du dort
`system-update` machst (holt deine Änderungen von GitHub).
Alles andere erledigen die Befehle unten. Jeder Befehl steht auch im Startmenü unter **„NixOS: …“**.

| Ich will … | Befehl |
|---|---|
| Einstellungen öffnen | `system-settings` |
| Änderungen übernehmen | `system-apply` |
| Updates installieren | `system-update` (1× pro Woche, z.B. am Wochenende) |
| Letzte Änderung rückgängig | `system-rollback` |
| Noch nicht übernommene Änderung wegwerfen | `system-discard` |
| Sehen, was wann geändert wurde | `system-log` |
| Speicherplatz freigeben | `system-cleanup` |
| Auf GitHub sichern | `system-backup` |
| Hilfe | `system-help` |

## Ein Programm installieren

1. `system-settings` (öffnet die Datei im Editor)
2. Für häufige Programme: Schalter auf `true` setzen, z.B. `discord = true;`
3. Für alle anderen: Namen auf https://search.nixos.org/packages suchen und in die Liste schreiben:
   ```nix
   weitereProgramme = [
     "thunderbird"
     "vscode"
   ];
   ```
4. Speichern (Strg+S), dann `system-apply`.

Tippfehler sind ungefährlich: Es wird eine verständliche Meldung angezeigt und **nichts** verändert.

**Alternative ohne Datei:** Programm **Discover** (App-Store) öffnen und dort installieren.
Gut für Apps, die es nur als Flatpak gibt.

## Sprache umschalten (Deutsch ↔ Englisch)

Startmenü/Dock → **„Sprache: English“** bzw. **„Sprache: Deutsch“** anklicken, dann ab- und
wieder anmelden. Tastatur, Datum, Zahlen und Währung bleiben deutsch.
Tipp: Rechtsklick auf den Eintrag → „An Taskleiste/Dock anheften“.

## Lesezeichen

Stehen in `persoenlich.nix` unter `lesezeichen`. Sie erscheinen in Brave als Ordner
„Meine Lesezeichen“. Brave behält Verlauf, Cookies und Logins ganz normal
(wer das anders will: `braveVergisstAlles = true;`). Für anonymes Surfen: Mullvad Browser.

Aufbau: einzelne Lesezeichen oben, darunter die Ordner **Trading** (Broker, Kalender, News,
Bücher und Recherche-Seiten), **AI** (Perplexity, Z.ai, Lumo) und **Personal** (Einkaufen, Pakete).

> Vor dem Veröffentlichen auf GitHub: Der NexusFi-Link „Risk Management (Profil)“ enthält deine
> Mitgliedsnummer. In `persoenlich.nix` steht ein Hinweis an genau dieser Zeile.

## Ein Programm entfernen

Schalter auf `false` oder Namen aus der Liste löschen → `system-apply`.

## Neue Version aus einer ZIP übernehmen (ohne GitHub)

Neue `nixos-config.zip` auf den Stick, einstecken, im Dateimanager einmal anklicken, dann:

```bash
nix-shell -p unzip --run 'unzip -oq "$(ls /run/media/$USER/*/nixos-config.zip | head -n 1)" -d /tmp/neu'
bash /tmp/neu/nixos-config/zip-uebernehmen.sh
system-apply
```

Deine Hardware-Dateien, dein Anmeldename und alles, was `einrichten.sh` erkannt hat, bleiben erhalten.
Eigene Änderungen an `einstellungen.nix` oder `persoenlich.nix` werden durch die neue Version ersetzt
(in der Versionsgeschichte sind sie noch da: `system-log`).

## Updates

`system-update` holt neue Versionen und Sicherheits-Updates. Klappt etwas nicht, bleibt
das alte System einfach bestehen. Gefällt dir das Update nicht: `system-rollback`.

Tipp fürs Trading: **Keine Updates kurz vor Marktöffnung.** Am besten Freitagabend/Wochenende.

## Zeitreise: Wie NixOS dich schützt

Jede Änderung erzeugt einen neuen **Systemstand**. Die alten bleiben erhalten.
- Im Betrieb: `system-rollback`
- Wenn der PC gar nicht mehr richtig startet: Beim Hochfahren erscheint 5 Sekunden lang ein
  Menü. Mit den Pfeiltasten einen **älteren Eintrag** wählen, Enter. Dann `system-rollback`.

## Protokoll

- `system-log` zeigt die letzten Änderungen mit Datum.
- Ausführliche Ausgabe des letzten Laufs: `~/.local/state/nixos-config/letzter-lauf.log`
- Auf GitHub siehst du jede Änderung als „Commit“ mit Datum.

## Sicherung auf GitHub

Einmalig: auf github.com/new ein **leeres** Repository anlegen (ohne README), dann im Terminal
`github-connect https://github.com/DEINNAME/nixos-config`. Es wird nur der aktuelle Stand
hochgeladen, nie `persoenlich.nix` (deine privaten Lesezeichen) und nie der alte Verlauf.

Ist das Repository verbunden, lädt `system-apply` jede erfolgreiche Änderung automatisch
hoch. Auf GitHub prüft dann ein Test, ob alles in Ordnung ist (grüner Haken ✅).

## Windows-Laufwerk öffnen (Dual-Boot)

Dateimanager **Dolphin** → links unter „Geräte“ auf die Windows-Partition klicken.

## Wichtig: Programme nur über die Einstellungen installieren

Im Internet liest du oft `nix-env -i ...` oder `nix profile install ...`. **Bitte nicht benutzen.**
Solche Programme stehen nicht in deiner Konfiguration und sind nach einer Neuinstallation weg.
Stattdessen: Name in `weitereProgramme` eintragen (oder Flatpak über den App-Store) und `system-apply`.

Wenn du unsicher bist, ob eine Änderung klappt: erst `system-test`. Das baut alles probeweise
und zeigt, welche Programme sich ändern, ohne etwas umzuschalten.

Gute Hilfe im Netz: das offizielle Wiki [wiki.nixos.org](https://wiki.nixos.org) (nicht das alte nixos.wiki).

## Trading-Alltag (stellst du alles in `einstellungen.nix` ein)

| Was | Wie |
|---|---|
| Handelszeit: kein Standby, „Nicht stören“ | `handelszeitVon`, `handelszeitBis` (New Yorker Zeit) |
| NY-Opening-Wecker | `wecker` |
| News-Alarm vor roten Events | Widget **US-News** (Schreibtisch, neben der Uhr oder Dock): Zahnrad = Minuten, Ton, Währungen, Farben; Glocke je News = einzeln stumm. Aus: `newsWecker` |
| Programme beim Start | `autostart` |
| Tastenkürzel | `tastenkuerzel` (Meta = Windows-Taste). **Meta+Esc** zeigt nur noch Sierra Chart |
| Bildschirmfoto | **Alt+S**, dann Bereich mit der Maus aufziehen. KDE: Spectacle (danach markieren, kopieren, speichern). GNOME: eingebautes Werkzeug (auch Druck-Taste). Alt+S gehört dann immer dem Bildschirmfoto, auch in Programmen |
| Sicherung Sierra Chart | `sierraChartSicherung` (Ordner auf der externen SSD) |
| Gesundheitscheck | läuft jeden Sonntag 12 Uhr, von Hand: `system-health` |

## OBS beim ersten Start

OBS ist fertig eingerichtet (Szene „Trading“ mit Hauptbildschirm, Ton und Mikrofon).
Beim **allerersten** Start fragt das System einmal, welcher Bildschirm aufgenommen werden soll:
den Hauptbildschirm wählen und „Merken“ anhaken. Danach fragt es nicht mehr.
Die Aufnahmen landen im Ordner aus `obsAufnahmeOrdner`. Für die externe SSD dort z.B.
`"/run/media/nutzer/SSD/OBS"` eintragen (den Namen der Platte zeigt der Dateimanager).

## Bildschirm aufnehmen (Spectacle)

- **Meta+Umschalt+R**: Bereich mit der Maus aufziehen, Aufnahme startet.
- **Meta+Alt+R**: ganzer Bildschirm.
- **Stopp**: dieselbe Taste nochmal, oder das rote Symbol unten rechts anklicken.

Videos landen in **Videos** als `Tag.Monat.Jahr_Stunde:Minute_Aufnahme.mp4`,
z. B. `5.12.26_16:04_Aufnahme.mp4`. Spectacle ist auch im Dock.

## Automatische Trade-Aufnahme

Sobald in Sierra Chart eine Position offen ist, nimmt der PC den **Hauptmonitor** unsichtbar auf
(mit Ton). Bist du wieder flat, stoppt die Aufnahme nach 5 Sekunden. Oben rechts kommt jeweils
eine kurze Meldung. Videos: **Videos/Trades**, Name `5.12.26_16:04_Trade-1.mp4`
(Nummer zählt pro Tag). Einmalige Einstellung in Sierra Chart: anleitung/06-sierra-chart.md.

**Aufnahme auf dem Backup-PC:** Ist der Backup-PC mit der Elgato eingerichtet, nimmt er auf und
speichert dort (Standard: der Trading-PC nimmt dann gar nicht auf). Ist der Backup-PC aus,
gibt es für diesen Trade kein Video und oben rechts eine dringende Meldung. Einrichten und Schalter: anleitung/19-trade-aufnahme-backup-pc.md.

Ausschalten: in einstellungen.nix `tradeAufnahme = false;`, dann `system-apply`.

## Notizen im Terminal (wie in VS Code)

Im Terminal `note` eingeben. Das öffnet deine Notizdatei `~/Notizen/Notizen.md` im Editor **micro**.
`note trading` öffnet stattdessen `~/Notizen/trading.md` (so viele Dateien, wie du willst).

| Taste | Was passiert |
|---|---|
| Strg+S | speichern (passiert zusätzlich alle 10 Sekunden von selbst) |
| Strg+Q | schließen |
| Strg+Z / Strg+Y | rückgängig / wiederholen |
| Strg+C / Strg+V | kopieren / einfügen (gleiche Zwischenablage wie überall) |
| Strg+F | suchen |

Die Maus geht auch: klicken, markieren, scrollen.

## Terminal mit Claude

Das Terminal im Dock öffnet zwei Reiter: links das normale Terminal, rechts **Claude**
(beim ersten Mal einmal anmelden). Zwischen den Reitern wechselst du mit Strg+Bild↑/Bild↓.

## Arbeitsfenster: alles in einem Fenster

Im Dock **Arbeitsfenster** (oder **Meta+A**) öffnet ein Brave-Fenster mit vier Tabs:

1. **Terminal**
2. **Claude**
3. **Notizen** (wie oben, micro)
4. **X**

Umschalten mit **Strg+1** bis **Strg+4** oder Strg+Tab.

- **Kopieren:** Text mit der Maus markieren, dann ist er schon kopiert.
- **Einfügen:** Strg+Umschalt+V.
- **Strg+W** schließt in Brave den Tab. Brave fragt vorher nach, dann „Bleiben“ wählen.
  Zum Wort-Löschen im Terminal lieber Strg+Rücktaste.
- Schließt du einen Terminal-Tab, endet das, was darin lief (z. B. Claude). Neu laden startet frisch.

Sicherheit: Das Terminal im Browser ist nur von diesem PC aus erreichbar und mit einem
zufälligen Passwort geschützt. Andere Webseiten können sich nicht damit verbinden.

## Befehls-Notiz, Papierkorb, Taschenrechner auf dem Hintergrund

Auf dem Hauptmonitor liegen die **Befehls-Notiz**, der **Papierkorb** und ein **Taschenrechner**.
Du kannst sie mit der Maus verschieben und an der Ecke größer ziehen.

Die Befehls-Notiz ist ein eigenes kleines Widget (sehr sparsam, nur QtQuick: etwa
10–15 MB Speicher, im Ruhezustand 0 % CPU; Notizen und Trades werden nur geladen,
solange ihr Tab offen ist):

- **Klick auf einen Befehl** kopiert ihn. Im Terminal mit Strg+Umschalt+V
  (oder Rechtsklick → Einfügen) einfügen, Enter.
- **Suche** oben: tippe z. B. `sierra`, `video` oder `Meta`, Esc leert die Suche.
- **Meine To-dos**: Aufgabe unten eintippen, Enter. Kästchen anklicken = erledigt
  (durchgestrichen), × = löschen. Die Liste bleibt nach einem Neustart erhalten.
- Klick auf eine Überschrift klappt den Abschnitt zu oder auf.
- Tab **Shortcuts**: alle Tastenkürzel (Aufnahme, Übersetzen, Programme, Fenster,
  Sierra Chart) als Tastenkappen, mit Suche.
- Tab **Notizen**: freies Notizfeld wie in VS Code (dunkel, Zeilennummern),
  speichert automatisch.
- Tab **Trades**: alle automatisch aufgenommenen Trades mit Video, Ergebnis und
  eigenem Kommentar (siehe anleitung/06-sierra-chart.md).
- Neue Befehle kommen in `module/befehls-notiz.nix` (Liste „abschnitte“), die
  Sierra-Kürzel privat in `persoenlich.nix` (`sierraKuerzel`).

### Wetter-Widget (ohne Ort)

Zeigt Temperatur, Symbol, gefühlte Temperatur, Wind und Luftfeuchte. Darunter schaltest
du um: **Heute** (Mittag, Nachmittag, Abend; ab 21 Uhr schon der nächste Tag), **3 Tage**
(jeder Tag mit Mittag, Nachmittag, Abend) oder **7 Tage**. **Der Ort
wird nie angezeigt** (gut zum Streamen). Beim ersten Mal tippst du Stadt oder
Postleitzahl ins Widget und wählst einen Treffer. Gespeichert wird nur die grobe Lage
(etwa 10 km genau), nur auf diesem PC. Klick aufs Widget = neu laden, „Ort ändern“
unten rechts. Daten: Open-Meteo, ohne Konto. Aus: `wetterWidget = false;`

### Proton-Menü (Symbol neben der Uhr)

Unten rechts neben der Uhr sitzt ein kleines lila Symbol. Ein Klick klappt ein Menü auf
(wie beim WLAN): **Mail, Kalender, Drive, Docs, Sheets, Meet, Lumo, Wallet** öffnen sich
im Browser. Oben der Knopf **Meet-Link kopieren**: legt deinen festen Meet-Raum-Link in
die Zwischenablage, zum schnellen Verschicken. Einmal einrichten: in Proton Meet unter
„Meine Räume“ beim „Persönlichen Meetingraum“ auf „Kopieren“, dann im Menü einfügen. Der
Link bleibt nur auf diesem PC. Im Hintergrund läuft nichts. Aus: `protonMenue = false;`

### CME Liquidity Tool (auf dem Schreibtisch und im Dock)

**Widget auf dem Schreibtisch, ohne Webseite:** Es zeigt die Charts des CME Liquidity
Tools als fertige Bilder. Oben wählst du das Produkt (ES, NQ, GC = Gold, CL = Öl) und
die Analyse (Cost To Trade mit Lot Size 100, Bid-Ask Spread, Book Depth), immer 1D und
Chicago-Handelszeit. Das Tool zeigt immer Werte bis zum **Vortag** (CME rechnet nachts
nach). Darum holt der PC alle Charts einmal am Abend (20 Uhr) unsichtbar ab, und am
nächsten Tag sind sie sofort da. ⟳ holt sie sofort, „Live“ oder ein Klick aufs Bild
öffnet das echte Tool.

**Im Dock (neben Volland):** das echte Tool im kleinen eigenen Fenster, ohne Brave. Es
stellt beim Öffnen deine Ansicht ein (ES, Cost To Trade, Lot Size 100, Chicago) und
drückt „View Chart“. Danach klickst du frei herum.

**Einmal nötig:** im Fenster mit deinem kostenlosen CME-Konto anmelden. Danach klappt
das abendliche Abholen von selbst. Werte ändern in den Einstellungen: `cmeStart`,
`cmeProdukte`, `cmeMenge`, `cmeZeitzone`, `cmeSammelnUm`. BTC und SPY bietet das Tool
nicht an (SPY ≈ ES). Befehle: `cme-liquidity` (Fenster), `cme-refresh` (Werte jetzt
holen). Aus: `cmeLiquiditaet = false;`

In Brave gibt es dazu den Lesezeichen-Ordner **CME**: Liquidity Tool, Anleitung und die
CME-Dokumentation auf Atlassian (Client Systems Wiki, Liquidity-Tool-Datensätze).

### Standard Notes

Notiz-App, die auch auf dem Handy läuft (kostenloses Konto reicht). Im Startmenü
„Standard Notes“ öffnen und anmelden, auf dem Handy dieselbe App mit demselben Konto.
Aus: `standardNotes = false;`

**Versuch: Notizen-Tab gleicht mit Standard Notes ab.** Was du im Tab „Notizen“ der
Befehls-Notiz tippst, landet im Hintergrund in Standard Notes in der Notiz
**PC-Notizblock** und damit auf dem Handy. Änderst du diese Notiz am Handy, steht sie
nach spätestens 15 Minuten (bei offenem Tab 5 Minuten, oder sofort beim Öffnen des Tabs) auch im Tab. Einschalten:

```
notes-sync-on
```

Danach einmal anmelden (E-Mail und Passwort von Standard Notes). Am einfachsten: im Tab
„Notizen“ unten auf die blaue Leiste klicken („Nicht mit dem Handy verbunden“). Oder:

```
notes-connect
```

Unten in der blauen Leiste des Tabs steht dann „Standard Notes ✓“ mit Uhrzeit. Wichtig:

- Es wird nur die Notiz „PC-Notizblock“ angefasst, keine andere, und nie etwas gelöscht.
- Hast du am PC und am Handy gleichzeitig geändert, stehen beide Fassungen untereinander.
- Ein leerer Tab überschreibt nie die Notiz. Zum Leeren die Notiz in Standard Notes leeren.
- Jede überschriebene Fassung liegt in `~/.local/state/nixos-config/notizen-sicherung`.
- Ausschalten: `notes-sync-off`. Abmelden: `notes-connect --remove`.

### Kalender-Widget (Proton Calendar)

Zeigt deine Termine als **Tag**, **Woche** oder **Liste** und erinnert mit einer
Benachrichtigung und Ton (Standard 10 Minuten vorher, unten im Widget umstellbar;
hat ein Termin in Proton eine eigene Erinnerung, gilt die).
Es liest nur. Neue Termine trägst du in Proton Calendar ein: „+ Termin“ öffnet es.
Geänderte Termine erscheinen nach spätestens 15 Minuten (oder ↻ klicken).

Einmal verbinden (braucht ein bezahltes Proton-Abo, z. B. Mail Plus):

1. calendar.proton.me → Zahnrad → Alle Einstellungen → Kalender → deinen Kalender anklicken
2. „Mit jedem teilen“ → Link erstellen → **Vollansicht** → Link kopieren
3. Im Widget einfügen (Strg+V), Enter

Der Link ist geheim: wer ihn hat, kann deine Termine lesen. Er liegt nur auf diesem PC
(`~/.config/nixos-config/kalender-link`), nie im Config-Repo, und wird im Widget nie
angezeigt. Aus: `kalenderWidget = false;`

Normale Haftnotiz dazu: Rechtsklick auf den Hintergrund → „Miniprogramme hinzufügen“ → „Notizen“
auf den Hintergrund ziehen. Farbe der Notiz: Rechtsklick auf die Notiz.

## Oberfläche wechseln (Plasma, GNOME, COSMIC)

Jedes Gerät hat seine eigene Oberfläche. Sie steht ganz oben in `geraete/<gerät>.nix`
(`desktop = "kde";`). Am einfachsten wechselst du im Terminal:

```
desktop-switch
```
zeigt, was gerade läuft. Wechseln:
```
desktop-switch plasma
```
```
desktop-switch gnome
```
Danach einmal ab- und wieder anmelden. Programme, Dateien und Einstellungen bleiben.
Befehls-Notiz, Wetter, Kalender und Proton-Menü gibt es auf Plasma als Widgets und
auf GNOME als Erweiterungen (soweit schon gebaut).
