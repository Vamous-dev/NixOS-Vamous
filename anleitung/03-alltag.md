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
| Einstellungen öffnen | `system-einstellungen` |
| Änderungen übernehmen | `system-anwenden` |
| Updates installieren | `system-update` (1× pro Woche, z.B. am Wochenende) |
| Letzte Änderung rückgängig | `system-zurueck` |
| Noch nicht übernommene Änderung wegwerfen | `system-verwerfen` |
| Sehen, was wann geändert wurde | `system-protokoll` |
| Speicherplatz freigeben | `system-aufraeumen` |
| Auf GitHub sichern | `system-sichern` |
| Hilfe | `system-hilfe` |

## Ein Programm installieren

1. `system-einstellungen` (öffnet die Datei im Editor)
2. Für häufige Programme: Schalter auf `true` setzen, z.B. `discord = true;`
3. Für alle anderen: Namen auf https://search.nixos.org/packages suchen und in die Liste schreiben:
   ```nix
   weitereProgramme = [
     "thunderbird"
     "vscode"
   ];
   ```
4. Speichern (Strg+S), dann `system-anwenden`.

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

Schalter auf `false` oder Namen aus der Liste löschen → `system-anwenden`.

## Neue Version aus einer ZIP übernehmen (ohne GitHub)

Neue `nixos-config.zip` auf den Stick, einstecken, im Dateimanager einmal anklicken, dann:

```bash
nix-shell -p unzip --run 'unzip -oq "$(ls /run/media/$USER/*/nixos-config.zip | head -n 1)" -d /tmp/neu'
bash /tmp/neu/nixos-config/zip-uebernehmen.sh
system-anwenden
```

Deine Hardware-Dateien, dein Anmeldename und alles, was `einrichten.sh` erkannt hat, bleiben erhalten.
Eigene Änderungen an `einstellungen.nix` oder `persoenlich.nix` werden durch die neue Version ersetzt
(in der Versionsgeschichte sind sie noch da: `system-protokoll`).

## Updates

`system-update` holt neue Versionen und Sicherheits-Updates. Klappt etwas nicht, bleibt
das alte System einfach bestehen. Gefällt dir das Update nicht: `system-zurueck`.

Tipp fürs Trading: **Keine Updates kurz vor Marktöffnung.** Am besten Freitagabend/Wochenende.

## Zeitreise: Wie NixOS dich schützt

Jede Änderung erzeugt einen neuen **Systemstand**. Die alten bleiben erhalten.
- Im Betrieb: `system-zurueck`
- Wenn der PC gar nicht mehr richtig startet: Beim Hochfahren erscheint 5 Sekunden lang ein
  Menü. Mit den Pfeiltasten einen **älteren Eintrag** wählen, Enter. Dann `system-zurueck`.

## Protokoll

- `system-protokoll` zeigt die letzten Änderungen mit Datum.
- Ausführliche Ausgabe des letzten Laufs: `~/.local/state/nixos-config/letzter-lauf.log`
- Auf GitHub siehst du jede Änderung als „Commit“ mit Datum.

## Sicherung auf GitHub

Einmalig: auf github.com/new ein **leeres** Repository anlegen (ohne README), dann im Terminal
`github-verbinden https://github.com/DEINNAME/nixos-config`. Es wird nur der aktuelle Stand
hochgeladen, nie `persoenlich.nix` (deine privaten Lesezeichen) und nie der alte Verlauf.

Ist das Repository verbunden, lädt `system-anwenden` jede erfolgreiche Änderung automatisch
hoch. Auf GitHub prüft dann ein Test, ob alles in Ordnung ist (grüner Haken ✅).

## Windows-Laufwerk öffnen (Dual-Boot)

Dateimanager **Dolphin** → links unter „Geräte“ auf die Windows-Partition klicken.

## Wichtig: Programme nur über die Einstellungen installieren

Im Internet liest du oft `nix-env -i ...` oder `nix profile install ...`. **Bitte nicht benutzen.**
Solche Programme stehen nicht in deiner Konfiguration und sind nach einer Neuinstallation weg.
Stattdessen: Name in `weitereProgramme` eintragen (oder Flatpak über den App-Store) und `system-anwenden`.

Wenn du unsicher bist, ob eine Änderung klappt: erst `system-testen`. Das baut alles probeweise
und zeigt, welche Programme sich ändern, ohne etwas umzuschalten.

Gute Hilfe im Netz: das offizielle Wiki [wiki.nixos.org](https://wiki.nixos.org) (nicht das alte nixos.wiki).

## Trading-Alltag (stellst du alles in `einstellungen.nix` ein)

| Was | Wie |
|---|---|
| Handelszeit: kein Standby, „Nicht stören“ | `handelszeitVon`, `handelszeitBis` (New Yorker Zeit) |
| NY-Opening-Wecker | `wecker` |
| News-Alarm vor roten Events | `newsWecker`, `newsVorlaufMinuten` |
| Programme beim Start | `autostart` |
| Tastenkürzel | `tastenkuerzel` (Meta = Windows-Taste). **Meta+Esc** zeigt nur noch Sierra Chart |
| Bildschirmfoto | **Alt+S**, dann Bereich mit der Maus aufziehen. KDE: Spectacle (danach markieren, kopieren, speichern). GNOME: eingebautes Werkzeug (auch Druck-Taste). Alt+S gehört dann immer dem Bildschirmfoto, auch in Programmen |
| Sicherung Sierra Chart | `sierraChartSicherung` (Ordner auf der externen SSD) |
| Gesundheitscheck | läuft jeden Sonntag 12 Uhr, von Hand: `system-gesundheit` |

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

Ausschalten: in einstellungen.nix `tradeAufnahme = false;`, dann `system-anwenden`.

## Notizen im Terminal (wie in VS Code)

Im Terminal `notiz` eingeben. Das öffnet deine Notizdatei `~/Notizen/Notizen.md` im Editor **micro**.
`notiz trading` öffnet stattdessen `~/Notizen/trading.md` (so viele Dateien, wie du willst).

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

## Haftnotizen, Papierkorb, Taschenrechner auf dem Hintergrund

Auf dem Hauptmonitor liegen eine **Haftnotiz**, der **Papierkorb** und ein **Taschenrechner**.
Du kannst sie mit der Maus verschieben und an der Ecke größer ziehen.
Weitere Haftnotiz: Rechtsklick auf den Hintergrund → „Miniprogramme hinzufügen“ → „Notizen“
auf den Hintergrund ziehen. Farbe der Notiz: Rechtsklick auf die Notiz.
