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

1. Den Ordner `windows` vom Trading-PC (`~/nixos-config/windows`) auf einen USB-Stick kopieren
   oder die Dateien aus dem Ordner `windows` auf GitHub herunterladen.
2. Am Backup-PC **`trade-aufnahme-einrichten.cmd`** doppelklicken.
   Warnt Windows („Der Computer wurde geschützt“): **Weitere Informationen → Trotzdem ausführen**.
3. Das Fenster führt dich durch alles:
   - Fehlt OBS, wird es installiert.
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
| `tradeAufnahmeOrt = "backup-pc";` | Backup-PC nimmt auf (Standard) |
| `tradeAufnahmeOrt = "beide";` | beide PCs nehmen auf: zum Ausprobieren in den ersten Tagen |
| `tradeAufnahmeOrt = "trading-pc";` | wie früher, nur der Trading-PC |
| `tradeAufnahmeRueckfall = true;` | ist der Backup-PC aus oder nimmt nicht auf, nimmt der Trading-PC auf |

Danach wie immer `system-apply`.

## Was passiert, wenn der Backup-PC aus ist?

Das ist fest geregelt, und du siehst es immer oben rechts:

| Lage | Was passiert | Meldung am Trading-PC |
|---|---|---|
| Backup-PC an und bereit | Backup-PC nimmt auf | „Aufnahme läuft … auf BACKUP-PC“ |
| Backup-PC aus / nicht im Netz | Trading-PC nimmt sofort selbst auf | „Backup-PC aus oder nicht erreichbar: Aufnahme läuft deshalb hier“ |
| Backup-PC an, aber OBS/Elgato geht nicht | Trading-PC nimmt selbst auf | „Backup-PC Kein Bild von der Elgato …“ (der Grund) |
| Backup-PC bestätigt den Start nicht innerhalb von 12 Sekunden | Trading-PC springt ein | „Backup-PC nimmt nicht auf: Aufnahme läuft ab jetzt hier“ |
| Backup-PC fällt mitten im Trade aus | Trading-PC nimmt den Rest des Trades auf | „Backup-PC nicht mehr erreichbar …“ |
| Trading-PC verliert mitten im Trade das WLAN | Backup-PC nimmt weiter auf (bis „flat“ kommt, höchstens 10 Minuten Funkstille) | – |

Mit `tradeAufnahmeRueckfall = false;` springt der Trading-PC nie ein; dann kommt in diesen Fällen
eine **dringende** Meldung „Dieser Trade wird NICHT aufgenommen!“.

Außerdem kommt eine Meldung, sobald der Backup-PC auftaucht („Backup-PC bereit“) oder verschwindet.

## Ton

Aufgenommen wird der Ton, der über HDMI an der Elgato ankommt. Läuft der Ton des Trading-PCs
nur über das Headset, ist das Video am Backup-PC **stumm**. Brauchst du Ton im Video,
sag Claude Bescheid (der Ton kann zusätzlich auf den HDMI-Ausgang gelegt werden).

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
| Video ist unscharf | In OBS → Einstellungen → Video: Basis- und Ausgabeauflösung auf 2560x1440 stellen. |
| Läuft der Dienst am Trading-PC? | `systemctl --user status trade-aufnahme`, Meldungen: `journalctl --user -u trade-aufnahme` |

**Was Claude nicht testen konnte:** Der ganze Ablauf (Trading-PC → Heimnetz → Backup-PC → OBS →
umbenanntes Video, Rückfall bei ausgeschaltetem Backup-PC) lief in der Cloud gegen nachgebaute
Gegenstücke von Sierra Chart und OBS. Echtes Windows, echtes OBS und die echte Elgato-Karte konnten
dort nicht getestet werden. Deshalb anfangs `tradeAufnahmeOrt = "beide";` oder nach den ersten
Trades in Videos\Trades nachsehen.
