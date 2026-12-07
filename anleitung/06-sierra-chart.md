# Sierra Chart unter NixOS

Sierra Chart ist ein Windows-Programm. Es läuft unter Linux über **Wine** (eine
Übersetzungsschicht, kein virtuelles Windows). Sierra Chart läuft darin erfahrungsgemäß
gut, weil es ein schlankes, klassisches Windows-Programm ist.

Alles ist schon vorbereitet. Sierra Chart bekommt eine **eigene** Wine-Umgebung in
`~/.local/share/wine-sierrachart`, damit andere Windows-Programme es nicht stören.

## Am einfachsten: im Dock anklicken

Klick im Dock auf **Sierra Chart**. Beim ersten Mal richtet das System die Wine-Umgebung ein,
lädt die neueste Sierra-Chart-Version als offizielle ZIP-Datei von sierrachart.com
(„Zip Installer“, ca. 50 MB) und entpackt sie nach `C:\SierraChart`. Es gibt **kein
Installer-Fenster** mehr, du musst nichts anklicken. Danach startet Sierra Chart.
Ab dann reicht immer ein Klick.

Warum ohne Installer? Der normale Sierra-Installer scheitert unter Wine oft mit
„Failed to open the file … Windows error code 3: Pfad nicht gefunden“. Sierra Chart
empfiehlt für Wine/Crossover selbst den Zip Installer.

Klappt der Download nicht, öffnet sich die Zip-Installer-Seite im Browser: die **oberste**
Datei `SierraChartXXXX.zip` in den Ordner Downloads laden und nochmal im Dock klicken.

**Einmal nach dem ersten Start (Pflicht unter Linux laut Sierra Chart):**
Global Settings → Sierra Chart Server Settings → General → Special →
„Use Single Network Receive Buffer for Linux Compatibility“ = **Yes**.
Danach File → Disconnect, Edit → Cancel All Downloads, File → Connect to Data Feed.

Deine alten Chartbooks und Einstellungen holst du mit Variante A (geht auch später).

## Variante A: Deinen Windows-Ordner übernehmen

So bleiben Chartbooks, Tastenkürzel (Order-Hotkeys!), dunkles Theme und Daten erhalten.

1. externe SSD anstecken (oder bei Dual-Boot die Windows-Partition in Dolphin öffnen).
2. Konsole öffnen und eintippen (noch **nicht** Enter drücken):
   ```
   sierrachart-install 
   ```
   (mit Leerzeichen am Ende)
3. Den Ordner **SierraChart** aus Dolphin **in die Konsole ziehen**. Der Pfad wird eingefügt.
4. Enter. Beim ersten Mal wird die Wine-Umgebung eingerichtet (2–5 Minuten).

## Variante B: Neu installieren

`sierrachart-install` lädt die neueste offizielle ZIP-Datei und entpackt sie nach
`C:\SierraChart`. Ein halb fertiger Ordner von früher wird vorher als
`SierraChart.unvollstaendig-<Datum>` beiseitegelegt (kann gelöscht werden).

## Starten

Dock oder Startmenü → **Sierra Chart** (oder Befehl `sierrachart-start`).

## Erster Test (wichtig, bevor du echt handelst!)

Teste mindestens einen Tag im **Sim-Modus**:

- [ ] „Use Single Network Receive Buffer for Linux Compatibility“ steht auf Yes (siehe oben)
- [ ] Verbindung zu Denali-Daten steht, Kurse laufen
- [ ] Teton-Routing verbunden (Trade → Trading-Service)
- [ ] **Alle Order-Hotkeys** im Sim-Modus ausprobieren (Kauf, Verkauf, Flatten, Cancel)
- [ ] Fenster lassen sich auf alle 3 Monitore verteilen
- [ ] Nach Neustart von Sierra Chart sind alle Chartbooks wieder da
- [ ] Uhrzeit in Sierra Chart stimmt (NixOS stellt die Uhr sehr genau per chrony)

Erst wenn alles passt, live handeln. Bis dahin ist **Windows per Dual-Boot dein Notfallplan**.

## Tipps

- **Bildschirm-Skalierung 100 %** in den KDE-Anzeigeeinstellungen. Sonst wirkt Wine unscharf.
  Ist die Schrift zu klein: `WINEPREFIX=~/.local/share/wine-sierrachart winecfg` →
  Reiter „Grafik“ → Bildschirmauflösung (DPI) z.B. auf 110 stellen.
- **Hotkeys:** Wenn eine Tastenkombination von KDE abgefangen wird (z.B. Meta/Windows-Taste),
  in Systemeinstellungen → Tastatur → Kurzbefehle die KDE-Belegung entfernen.
- **Sicherung:** Der komplette Sierra-Chart-Ordner liegt in
  `~/.local/share/wine-sierrachart/drive_c/SierraChart`. Ab und zu auf die externe SSD kopieren.
- **Updates von Sierra Chart** machst du wie gewohnt in Sierra Chart selbst über das Help-Menü.

## Probleme

| Problem | Lösung |
|---|---|
| Schriften fehlen/sehen komisch aus | `WINEPREFIX=~/.local/share/wine-sierrachart winetricks corefonts tahoma` |
| Sierra Chart startet nicht mehr nach Update von NixOS | `system-rollback`, dann Claude Bescheid geben |
| Fenster flackern auf einem Monitor | In KDE abmelden, beim Anmelden unten links die Sitzung „Plasma (X11)“ wählen, falls vorhanden |
| Installer meldet „Failed to open the file … error code 3“ | Den alten Installer nicht mehr nutzen. Einfach im Dock klicken: es wird jetzt per ZIP installiert. |
| Daten kommen langsam / hängen | Die Linux-Einstellung „Use Single Network Receive Buffer …“ (siehe oben) prüfen |
| Alles kaputt | Ordner `~/.local/share/wine-sierrachart` umbenennen, Variante A nochmal ausführen. Deine Daten auf der externen SSD sind ja gesichert. |

> Notfall-Plan B, falls Wine nicht reicht: Windows in einer virtuellen Maschine. Das kann
> später als Schalter ergänzt werden.


## Charts bleiben leer?

Mit neueren Wine-Versionen (ab 10.10) bleiben die Charts leer, wenn in Sierra Chart OpenGL an ist.
Abhilfe: **Global Settings → Graphics Settings → OpenGL ausschalten**, dann Sierra Chart neu starten.

## Automatische Trade-Aufnahme: Sierra Chart einmal einstellen

Damit der PC weiß, wann ein Trade offen ist, fragt er Sierra Chart über die lokale
„DTC“-Schnittstelle nach deinen Positionen. **Er liest nur, er sendet nie Orders.**

Sierra Chart → **Global Settings → Sierra Chart Server Settings** → Reiter **DTC Protocol Server**:
- Enable DTC Protocol Server: **Yes**
- Listening Port: **11099**
- Allow Trading: **Yes** (sonst gibt Sierra Chart keine Positionen heraus)
- Allowed Incoming IPs: **Local Computer Only** (von außen nicht erreichbar)
- Automatically Use JSON Compact Encoding: **No**

OK, fertig. Beim nächsten Trade kommt oben rechts „Aufnahme läuft“.
Kommt stattdessen „Sierra Chart nicht erreichbar“: Einstellungen oben nochmal prüfen.

Nach jedem Trade steht er in der Befehls-Notiz im Tab **Trades**: Symbol, Long/Short,
Menge, Einstieg und Ausstieg mit Uhrzeit, Dauer, Ergebnis in Ticks und $, bester und
schlechtester Moment, ▶ öffnet das Video. Dazu ein Feld für Setup/Gedanken und ein
Häkchen „nach Plan“. Die Daten liegen nur auf dem PC: `~/Videos/Trades/trades.jsonl`.

## PC-Wächter: Meldung bei Hitze und bei Problemen mit Sierra Chart

Ein kleiner Hintergrund-Dienst meldet sich nur, wenn etwas nicht stimmt:

- **PC wird heiß** (ab 92 °C, einstellbar mit `hitzeWarnungAb`), mit dem Programm, das
  gerade am meisten rechnet. Ab etwa 97 °C bremst der PC.
- **Sierra Chart wurde beendet.** War dabei eine Position offen, kommt die Meldung
  dringend und bleibt stehen. Beendest du Sierra mit `sierrachart-stop`, kommt nichts.
- **Sierra Chart reagiert nicht** (45 Sekunden keine Antwort). Braucht die
  Trade-Aufnahme, weil sie die Verbindung zu Sierra Chart hält.
- **Keine neuen Kursdaten** seit 3 Minuten, obwohl sie vorher liefen und der Markt
  offen ist (Futures: nicht am Wochenende, nicht in der Pause 23 bis 0 Uhr deutscher Zeit).

Aus: `hitzeWarnung = false;` bzw. `sierraWaechter = false;` in einstellungen.nix.
