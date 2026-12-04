# Schritt 2: NixOS installieren

> ⏱️ Dauer: ca. 1 Stunde (davon viel Warten). LAN-Kabel ist am einfachsten.

> **Laptop 1 (Dasharo):** Beim Start **F2** für das Setup (die genaue Taste steht kurz unten am Bildschirm). Unter
> „Dasharo System Features → Secure Boot“ Secure Boot ausschalten. Boot-Menü: meist **F7** (oder F11).
> **Laptop 2:** **F2** = BIOS (Secure Boot aus), **F12** = Boot-Menü.
> **PC:** **F2** = BIOS, **F10** = Boot-Menü.

## A. Vom USB-Stick starten

1. USB-Stick einstecken, neu starten, Boot-Menü-Taste (siehe oben) mehrmals drücken.
2. Den USB-Stick auswählen (meist „UEFI: …“ davor – **den UEFI-Eintrag nehmen**).
3. **Ventoy-Stick:** im Ventoy-Menü die NixOS-ISO wählen → „Boot in normal mode“
   (hängt es: neu starten und „Boot in grub2 mode“).
4. Im NixOS-Menü den ersten Eintrag wählen. Nach ca. 1 Minute erscheint ein Desktop.

## B. Grafischer Installer

Der Installer startet von selbst (sonst Symbol „Install NixOS“ auf dem Desktop).

| Seite | Was du wählst |
|---|---|
| Willkommen | **Deutsch** |
| Standort | Region **Europe**, Zone **Berlin**, Sprache **Deutsch (Deutschland)** |
| Tastatur | **German** / Standard |
| Benutzer | Name: **`Nutzer`**, Anmeldename: **`nutzer`** (neutral, damit nirgends dein echter Name steht), sicheres Passwort, Haken bei „Dasselbe Passwort für das Administratorkonto“. Computername: egal, wird später automatisch ersetzt. |
| Desktop | egal (wird später durch deine Einstellung ersetzt). Am einfachsten **KDE Plasma** |
| Unfreie Software | **Haken setzen** („Unfreie Software erlauben“) |
| Partitionen | Tipp für Dual-Boot: Windows hat oft nur eine 100-MB-Boot-Partition, die bei Updates volllaufen kann. Wenn der Installer „Manuell“ anbietet und du dich traust: eine eigene 1-GB-FAT32-Partition mit Einhängepunkt `/boot` anlegen. Sonst kein Problem: `einrichten.sh` erkennt das und begrenzt das Startmenü automatisch. Dual-Boot: **„Daneben installieren“** und den freien Bereich wählen. Windows weg: **„Festplatte löschen“** |
| Dateisystem | **btrfs** wählen (für automatische Schnappschüsse deiner Dateien). Wenn nicht angeboten: ext4. |
| Verschlüsselung | ✅ **„System verschlüsseln“ unbedingt anhaken!** Langes Passwort wählen (z.B. 5 zufällige Wörter). Du gibst es bei jedem Start ein. Das Einrichtungs-Skript prüft, dass die Verschlüsselung aktiv ist. |
| Zusammenfassung | prüfen → **Installieren** |

Am Ende: **Neustarten**, USB-Stick abziehen.

## C. Erster Start

Im Startmenü (schwarz, mit Einträgen) **NixOS** wählen, anmelden.

## D. Konfiguration holen und einrichten

1. Mit dem Internet verbinden (Symbol unten rechts).
2. Startmenü → **Konsole** öffnen.
3. Folgende Zeilen **einzeln** kopieren (Strg+C) und in der Konsole mit
   **Strg+Umschalt+V** einfügen, dann Enter.

Deine Konfiguration holen. **Weg A** (ohne GitHub, von der ZIP-Datei):

1. Den Stick mit `nixos-config.zip` einstecken (Ventoy-Stick oder externen SSD).
   Im Dateimanager einmal auf den Stick klicken, damit er eingebunden wird.
2. In der Konsole:

```bash
nix-shell -p unzip --run 'unzip -q "$(ls /run/media/$USER/*/nixos-config.zip | head -n 1)" -d ~'
```

Danach gibt es den Ordner `~/nixos-config`. Prüfen: `ls ~/nixos-config` zeigt `einrichten.sh`.
Ein GitHub-Konto brauchst du dafür nicht. `einrichten.sh` legt die Versionsgeschichte
(für `system-zurueck`) selbst an.

**Weg B** (später, sobald dein GitHub-Konto steht; `DEIN-NAME` ersetzen):

```bash
nix-shell -p git gh --run "gh auth login --web && gh repo clone DEIN-NAME/nixos-config ~/nixos-config"
```

> `gh auth login` zeigt einen Code und öffnet den Browser. Code eingeben, bei GitHub bestätigen.
> Fragen beantworten mit: **GitHub.com** → **HTTPS** → **Yes**.

Einrichtung starten:

```bash
cd ~/nixos-config && nix-shell -p git --run ./einrichten.sh
```

Das Skript fragt, **welches Gerät** das ist (1 = PC, 2 = Laptop 1, 3 = Laptop 2, 4 = Surface),
prüft die Verschlüsselung und erkennt die Hardware. Dann arbeitet es in zwei Stufen:

- **Stufe 1 (wenige Minuten):** Bitwarden, Claude und deine Messenger gehen auf.
  Gib dann **einmal dein Passwort im Terminal** ein. Danach kannst du dich in Ruhe anmelden
  und Claude fragen, was du wo anklicken musst.
- **Stufe 2 (15–60 Minuten, im Hintergrund):** das komplette System. Am Ende kommt eine Meldung
  und im Terminal steht **„✅ Fertig!“**. Das Terminal bis dahin nicht schließen.

Was danach noch anzuklicken ist, steht in [Erste Schritte](13-erste-schritte.md).

4. **Neu starten.**
5. **Notfallschlüssel für die Festplatte erzeugen** (wie der BitLocker-Schlüssel):
   ```bash
   festplatte-notfallschluessel
   ```
   Den angezeigten Schlüssel auf Papier schreiben UND in Proton Pass speichern.
6. Fertig! 🎉

## E. Nach dem Neustart

- In der Konsole `system-hilfe` eingeben: zeigt alle Befehle.
- Beim ersten Anmelden richten sich im Hintergrund die Debian-, Fedora- und Arch-Box ein
  (Meldung oben rechts). Das dauert ein paar Minuten.
- Monitore anordnen: **Systemeinstellungen → Anzeige und Monitor**. Die drei Bildschirme
  so ziehen, wie sie auf dem Tisch stehen (die beiden 34er übereinander). Skalierung **100 %**
  lassen (Sierra Chart wird sonst unscharf). Bei „Bildwiederholrate“ für den Seitenmonitor die höchste wählen.
- Sierra Chart einrichten: [06-sierra-chart.md](06-sierra-chart.md)
- Solaar (Logitech) öffnen und die Logitech-Tastatur koppeln, falls sie nicht schon geht.

Etwas hat nicht geklappt? → [05-probleme-loesen.md](05-probleme-loesen.md)


## PC: genau diese Aufteilung (dein PC)

Auf der 1,8-TB-Festplatte liegen Windows und im Moment CachyOS. **NixOS ersetzt nur CachyOS.**

| Partition | Größe | Was ist das? | Im Installer |
|---|---|---|---|
| nvme0n1p1 | 200 MB, vfat | Windows-Startpartition | **nicht anfassen** |
| nvme0n1p2 | 16 MB | Windows (reserviert) | **nicht anfassen** |
| nvme0n1p3 | 1,5 TB, ntfs | Windows C: | **nicht anfassen** |
| nvme0n1p4 | 2 GB, ext4 | unbekannt | **nicht anfassen** |
| nvme0n1p5 | 996 MB, ntfs | Windows-Wiederherstellung | **nicht anfassen** |
| nvme0n1pX | 303 GB, btrfs | jetzt CachyOS | **NixOS:** formatieren als btrfs, Einhängepunkt `/`, **Verschlüsseln anhaken** |
| nvme0n1pY | 4 GB, vfat | jetzt CachyOS-Start | **NixOS:** formatieren als FAT32, Einhängepunkt `/boot`, Flag `boot` |

**Vorher (in CachyOS):** Alles Wichtige aus deinem CachyOS-Home-Ordner auf die externe SSD kopieren (es sind nur ca. 11 GB).
Danach ist es weg.

**Im Installer:** Bei „Partitionen“ **„Manuelle Partitionierung“** wählen, nicht „Festplatte löschen“
und nicht „Daneben installieren“. Nur **p6** und **p7** anklicken → „Bearbeiten“ wie in der Tabelle.
Steht bei einer anderen Zeile „Formatieren“, sofort abbrechen.
Zur Sicherheit: Partitionen mit **ntfs** gehören Windows und dürfen nie formatiert werden.

**Startmenü:** Der PC nutzt GRUB. Es findet Windows auf seiner eigenen Startpartition und zeigt es im Menü an.
Fehlt Windows im Menü einmal: PC-Startmenü mit **F10** öffnen und „Windows Boot Manager“ wählen.

**Mehr Platz für Spiele?** 303 GB reichen für System, Programme, Sierra Chart und Sicherungspunkte.
Für viele große Spiele kannst du später in Windows (Datenträgerverwaltung) C: verkleinern
und den Platz NixOS geben. Das machen wir gemeinsam, wenn es so weit ist.


## Wie viel Platz braucht das alles?

Aus der Konfiguration berechnet (Stand Dezember 2026, ohne Spiele und eigene Dateien):

| Gerät | System (Download) | System (installiert) | + Flatpaks, Wine, Boxen, Claude | Gesamt |
|---|---|---|---|---|
| PC (PC) | 8,4 GB | ca. 28 GB | ca. 14 GB | **ca. 42 GB** |
| Laptop 1 | 6,9 GB | ca. 22 GB | ca. 12 GB | **ca. 34 GB** |
| Laptop 2 | 9,9 GB | ca. 30 GB | ca. 12 GB | **ca. 42 GB** |
| Surface | 10,4 GB | ca. 33 GB | ca. 12 GB | **ca. 45 GB** |

Die „installiert“-Zahl ist eher zu hoch gerechnet. Sie enthält auch Bauwerkzeuge, die danach wieder aufgeräumt werden.
Bei jedem Update liegen alter und neuer Stand kurz nebeneinander. Rechne deshalb mit **ca. 20 GB Puffer**.
Das wöchentliche Aufräumen gibt den Platz wieder frei.

**Mindestgröße der NixOS-Partition: 100 GB.** `einrichten.sh` prüft vor dem Bauen, ob mindestens 60 GB frei sind,
und bricht sonst ab, ohne etwas zu verändern.

**Auf dem PC** (303 GB) bleiben nach der Installation **ca. 240 GB frei**, für Spiele, Aufnahmen und Daten.
Die OBS-Aufnahmen landen ohnehin auf der externen SSD.

**Bauen aus dem Quellcode** (nur der Surface-Kernel, alles andere kommt fertig): Das braucht kurzzeitig
ca. 20–30 GB zusätzlich auf der Platte und viel Arbeitsspeicher. Der PC mit 64 GB RAM ist dafür unkritisch.
