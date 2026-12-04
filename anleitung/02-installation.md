# Schritt 2: NixOS installieren

> ⏱️ Dauer: ca. 1 Stunde (davon viel Warten). LAN-Kabel ist am einfachsten.

> **Laptop 1 (Dasharo):** Beim Start **F2** für das Setup (die genaue Taste steht kurz unten am Bildschirm). Unter
> „Dasharo System Features → Secure Boot“ Secure Boot ausschalten. Boot-Menü: meist **F7** (oder F11).
> **Laptop 2:** **F2** = BIOS (Secure Boot aus), **F12** = Boot-Menü.
> **PC:** **F2** = BIOS, **F10** = Boot-Menü.

## A. Vom USB-Stick starten

1. USB-Stick einstecken, neu starten, Boot-Menü-Taste (siehe oben) mehrmals drücken.
2. Den USB-Stick auswählen (meist „UEFI: …“ davor – **den UEFI-Eintrag nehmen**).
3. Im NixOS-Menü den ersten Eintrag wählen. Nach ca. 1 Minute erscheint ein Desktop.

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

Deine Konfiguration von GitHub holen (`DEIN-NAME` durch deinen GitHub-Namen ersetzen):

```bash
nix-shell -p git gh --run "gh auth login --web && gh repo clone DEIN-NAME/nixos-config ~/nixos-config"
```

> `gh auth login` zeigt einen Code und öffnet den Browser. Code eingeben, bei GitHub bestätigen.
> Fragen beantworten mit: **GitHub.com** → **HTTPS** → **Yes**.

Einrichtung starten:

```bash
cd ~/nixos-config && nix-shell -p git --run ./einrichten.sh
```

Das Skript fragt, **welches Gerät** das ist (1 = PC, 2 = Laptop 1, 3 = Laptop 2), prüft die
Verschlüsselung, erkennt die Hardware und baut das System (15–60 Minuten).
Es fragt einmal nach deinem Passwort. Am Ende steht **„✅ Fertig!“**.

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
