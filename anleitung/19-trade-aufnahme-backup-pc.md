# Trade-Aufnahme auf dem Backup-PC (über die Elgato)

Der Trading-PC erkennt wie bisher, wann in Sierra Chart eine Position offen ist. Statt selbst
aufzunehmen, sagt er dem **Backup-PC** im Heimnetz „Trade offen“ und „flat“. Der Backup-PC nimmt
dann das Bild auf, das über die **Elgato-Capture-Karte** bei ihm ankommt, und speichert es auf **seiner**
Platte. Der Trading-PC hat dadurch keine Aufnahme-Last und keinen Speicherverbrauch.

```
Trading-PC (NixOS)                     Backup-PC (Windows, später NixOS)
Sierra Chart ─► „Trade offen“  ──LAN/WLAN──►  OBS startet Aufnahme der Elgato
             ◄── „bereit / nimmt auf“  ◄────  meldet sich alle 3 Sekunden
Sierra Chart ─► „flat“          ──────────►  OBS stoppt, Video heißt 7.12.26_09.15_Trade-1.mp4
```

## Woher weiß der PC, dass du gerade einen Trade gemacht hast?

Sierra Chart hat eine eingebaute Schnittstelle („DTC-Server“), über die andere Programme auf
demselben PC deine Positionen abfragen dürfen. Sierra Chart meldet neue Positionen dort sofort;
zur Sicherheit fragt der Trading-PC zusätzlich alle 2 Sekunden nach. Das passiert nur innerhalb
des Trading-PCs und kostet praktisch nichts.
Übers Heimnetz gehen nur winzige Meldungen (je etwa 150 Byte): sofort bei „Trade offen“ und
„flat“, sonst alle 10 Sekunden ein Lebenszeichen, damit beide wissen, dass der andere da ist.
Der Trading-PC **liest nur**, er sendet nie Orders, und von außen ist die Schnittstelle nicht
erreichbar.

**Einmalig in Sierra Chart einschalten (am Trading-PC):**
**Global Settings → Sierra Chart Server Settings** → Reiter **DTC Protocol Server**:

| Feld | Wert |
|---|---|
| Enable DTC Protocol Server | **Yes** |
| Listening Port | **11099** |
| Allow Trading | **Yes** (sonst gibt Sierra Chart keine Positionen heraus; es wird trotzdem nie gehandelt) |
| Allowed Incoming IPs | **Local Computer Only** |
| Automatically Use JSON Compact Encoding | **No** |

OK klicken, fertig. (Dasselbe steht in anleitung/06-sierra-chart.md.)

## Vorlauf: die Sekunden VOR dem Einstieg

**Standard: aus.** Die Aufnahme beginnt etwa 1 bis 3 Sekunden nach dem Einstieg, vorher läuft
am Backup-PC nichts mit. Wer auch den Moment davor sehen will, schaltet am Trading-PC
`tradeAufnahmeVorlauf = true;` ein. Dann hält OBS am Backup-PC ständig die **letzten 30 Sekunden** im
Arbeitsspeicher („Wiederholungspuffer“). Beim Einstieg wird dieser Puffer gespeichert, also hast
du pro Trade **zwei Dateien**:

- `7.12.26_09.15_Trade-1_Vorlauf.mp4` – die 30 Sekunden vor dem Einstieg
- `7.12.26_09.15_Trade-1.mp4` – vom Einstieg bis flat

Was es kostet: Der Backup-PC kodiert das Elgato-Bild **dauerhaft** mit (meist über die
Grafikkarte, also wenig Last) und braucht dafür etwa 100 bis 500 MB Arbeitsspeicher. Auf der
Platte landet nur etwas, wenn wirklich ein Trade stattfindet. Der Trading-PC merkt davon nichts.
Schaltest du ihn wieder aus, hält OBS sofort an (nichts läuft mehr mit). Länge ändern: oben in
`trade-aufnahme-empfaenger.ps1` die Zahl bei `$Vorlauf`, dann `trade-aufnahme-einrichten.cmd`
nochmal doppelklicken.

**Verzögerung:** Sierra Chart meldet eine neue Position sofort, die Nachricht ins Heimnetz braucht
Millisekunden, OBS startet in etwa einer Sekunde. Insgesamt fehlen ohne Vorlauf also etwa die
ersten 1 bis 3 Sekunden nach dem Einstieg.

## Warum OBS und nicht das Elgato-Programm?

Aufgenommen wird **die Elgato-Karte**, nur das Programm dafür ist OBS. Für das Elgato-Programm
gibt es keine dokumentierte Fernsteuerung: die 4K Capture Utility (von Elgato inzwischen als
veraltet eingestuft) kennt nur ein Tastenkürzel zum Aufnehmen, für Elgato Studio ist nichts
beschrieben. Ein Skript müsste also Tastendrücke vortäuschen, und das geht schief, sobald ein
anderes Fenster vorne ist. OBS hat eine eingebaute Fernsteuerung, die genau dafür gedacht ist,
und benutzt die Elgato als Quelle.

**Wichtig:** Eine Capture-Karte kann unter Windows nur von **einem** Programm gleichzeitig benutzt
werden. Das Elgato-Programm muss also **zu** sein. Das Bild des Trading-PCs siehst du stattdessen
in OBS (Szene „Trade-Aufnahme“; Rechtsklick ins Bild → „Vollbild-Projektor“ für ganz groß).

## Einrichten am Backup-PC (Windows, einmalig, etwa 5 Minuten)

Installiert wird nur **OBS Studio** (kostenlos, falls noch nicht da, automatisch) und ein kleines
Skript, das unsichtbar im Hintergrund läuft. Dazu kommt eine Firewall-Freigabe, damit die
Start/Stopp-Meldungen aus dem Heimnetz ankommen. Kein Konto, kein Abo, kein Admin-Dauerzugriff.

1. Den Ordner `windows` vom Trading-PC (`~/nixos-config/windows`) auf einen USB-Stick kopieren
   oder die Dateien aus dem Ordner `windows` auf GitHub herunterladen.
2. Am Backup-PC **`trade-aufnahme-einrichten.cmd`** doppelklicken.
   Warnt Windows („Der Computer wurde geschützt“): **Weitere Informationen → Trotzdem ausführen**.
3. Das Fenster führt dich durch alles:
   - Fehlt OBS, wird es installiert und öffnet sich einmal (Assistent abbrechen, OBS schließen).
   - Läuft OBS gerade, bittet es dich, OBS kurz zu schließen.
   - Windows fragt einmal nach Admin-Rechten (Firewall-Freigabe nur fürs Heimnetz): **Ja**.
4. OBS startet danach von selbst unten rechts im Infobereich. Fragt OBS nach dem
   „Assistenten für die automatische Konfiguration“: **Abbrechen**.
5. Am Trading-PC kommt oben rechts **„Backup-PC bereit“**. Fertig.

Ab dann startet alles bei jeder Windows-Anmeldung von selbst (ohne Fenster). Videos landen am
Backup-PC in **Videos\Trades**, Name `7.12.26_09.15_Trade-1.mp4` (Windows erlaubt keinen
Doppelpunkt, deshalb `09.15`). Die Nummer zählt pro Tag und stimmt mit dem Tab **Trades** der
Befehls-Notiz überein; dort steht beim Trade „Video auf Backup-PC“ und der Name.

Entfernen: `trade-aufnahme-entfernen.cmd` doppelklicken. Der Trading-PC nimmt dann wieder selbst auf.

## Einstellungen am Trading-PC (einstellungen.nix)

| Schalter | Bedeutung |
|---|---|
| `tradeAufnahmeOrt = "backup-pc";` | nur der Backup-PC nimmt auf (Standard, dein Wunsch) |
| `tradeAufnahmeOrt = "beide";` | beide PCs nehmen auf: zum Ausprobieren in den ersten Tagen |
| `tradeAufnahmeOrt = "trading-pc";` | wie früher, nur der Trading-PC |
| `tradeAufnahmeRueckfall = false;` | Standard: der Trading-PC nimmt nie auf. `true` = er springt ein, wenn der Backup-PC aus ist |
| `tradeAufnahmeVorlauf = false;` | Standard: Aufnahme erst ab Einstieg, vorher läuft am Backup-PC nichts mit. `true` = 30 s Vorlauf (siehe oben) |

Danach wie immer `system-apply`.

## Was passiert, wenn der Backup-PC aus ist?

Das ist fest geregelt, und du siehst es immer oben rechts:

Standard (`tradeAufnahmeRueckfall = false;`): Der Trading-PC nimmt **nie** auf.

| Lage | Was passiert | Meldung am Trading-PC |
|---|---|---|
| Backup-PC an und bereit | Backup-PC nimmt auf | „Aufnahme läuft … auf BACKUP-PC“ |
| Backup-PC aus / nicht im Netz | **kein Video** von diesem Trade | dringend: „Backup-PC aus oder nicht erreichbar: Dieser Trade wird NICHT aufgenommen!“ |
| Backup-PC an, aber OBS/Elgato geht nicht | **kein Video** | dringend, mit dem Grund (z. B. „Kein Bild von der Elgato“) |
| Backup-PC bestätigt den Start nicht innerhalb von 12 Sekunden | **kein Video** | dringend: „Backup-PC nimmt nicht auf …“ |
| Backup-PC fällt mitten im Trade aus | Video bis zum Ausfall | dringend: „Backup-PC nicht mehr erreichbar …“ |
| Trading-PC verliert mitten im Trade das WLAN | Backup-PC nimmt weiter auf (bis „flat“ kommt, höchstens 10 Minuten Funkstille) | – |

Mit `tradeAufnahmeRueckfall = true;` springt in den Fällen mit „kein Video“ stattdessen der
Trading-PC ein und nimmt selbst auf.

Außerdem kommt eine Meldung, sobald der Backup-PC auftaucht („Backup-PC bereit“) oder verschwindet.

## Ton

Die Videos haben Ton (Schalter `tradeAufnahmeTon = true;`). Dafür schickt der Trading-PC seinen
Ton **zusätzlich** an den Monitor-Ausgang, der zur Elgato geht. Du hörst weiter ganz normal über
dein Headset, es wird nichts umgestellt, und deine Headset-Lautstärke ändert das Video nicht.
Kostet praktisch keine Last.

Am Backup-PC nimmt OBS nur diesen Ton von der Elgato auf. Mikrofon und Ton des Backup-PCs selbst
werden in OBS stumm geschaltet, damit sie nicht ins Video geraten.

Erkennt der Trading-PC den Elgato-Ausgang nicht automatisch, kommt einmal die Meldung
„Ton zur Elgato: Ausgang nicht erkannt“. Dann im Terminal:

```
trade-sound choose
```

Die Nummer des Ausgangs eingeben, der zur Elgato geht (meist steht der Monitorname dahinter).
Zurück auf automatisch:

```
trade-sound auto
```

Läuft der Monitor hinter der Elgato als „Ton-Ausgang“ mit eigenen Lautsprechern, hörst du den
Ton dort eventuell mit: am Monitor stumm schalten oder leise drehen.

## Später: Backup-PC mit NixOS

Bekommt der Backup-PC NixOS, braucht er kein OBS: In seiner `einstellungen.nix`
`tradeAufnahmeEmpfaenger = true;` setzen. Er nimmt dann die Elgato direkt auf (ffmpeg),
gleiche Meldungen, gleiche Namen (dort mit `09:15`). Die Windows-Dateien braucht es dann nicht mehr.

## Probleme

| Problem | Lösung |
|---|---|
| Am Trading-PC kommt nie „Backup-PC bereit“ | Am Backup-PC `%LOCALAPPDATA%\TradeAufnahme\protokoll.txt` öffnen (Win+R, Pfad einfügen) und Claude schicken. Router: „Client-Isolation / WLAN-Gäste trennen“ aus? VPN am Trading-PC: „Lokales Netzwerk erlauben“ an (Mullvad: Einstellungen → VPN-Einstellungen → Local network sharing)? |
| „Kein Bild von der Elgato“ | Elgato-Programm schließen; USB-Kabel der Elgato am Backup-PC prüfen; Trading-PC an? |
| „OBS lehnt das Passwort ab“ / „Fernsteuerung nicht erreichbar“ | OBS ganz schließen (auch im Infobereich). Es startet nach ein paar Sekunden von selbst richtig neu. |
| Video ist stumm | Am Trading-PC `trade-sound choose` und den Ausgang zur Elgato wählen. Am Backup-PC in OBS im Audio-Mixer die Elgato-Quelle nicht stumm? |
| Video ist unscharf | In OBS → Einstellungen → Video: Basis- und Ausgabeauflösung auf 2560x1440 stellen. |
| Läuft der Dienst am Trading-PC? | `systemctl --user status trade-aufnahme`, Meldungen: `journalctl --user -u trade-aufnahme` |

**Was Claude nicht testen konnte:** Der ganze Ablauf (Trading-PC → Heimnetz → Backup-PC → OBS →
umbenanntes Video, Rückfall bei ausgeschaltetem Backup-PC) lief in der Cloud gegen nachgebaute
Gegenstücke von Sierra Chart und OBS. Echtes Windows, echtes OBS und die echte Elgato-Karte konnten
dort nicht getestet werden. Deshalb anfangs `tradeAufnahmeOrt = "beide";` oder nach den ersten
Trades in Videos\Trades nachsehen.
