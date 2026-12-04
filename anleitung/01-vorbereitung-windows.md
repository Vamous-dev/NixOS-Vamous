# Schritt 1: Vorbereitung unter Windows

> ⏱️ Dauer: ca. 1 Stunde. **Nichts davon überspringen**, vor allem nicht den BitLocker-Schlüssel.

## ✅ Checkliste

- [ ] 1. BitLocker-Wiederherstellungsschlüssel gesichert
- [ ] 2. Wichtige Dateien gesichert (auf die externe SSD)
- [ ] 3. Sierra-Chart-Ordner gesichert
- [ ] 4. Programmliste notiert
- [ ] 5. Schnellstart ausgeschaltet
- [ ] 6. Platz für NixOS geschaffen (nur bei Dual-Boot)
- [ ] 7. USB-Stick vorbereitet (NixOS-ISO und nixos-config.zip drauf)
- [ ] 8. Secure Boot im BIOS ausgeschaltet

---

## 1. BitLocker-Schlüssel sichern ⚠️ WICHTIGSTER SCHRITT

Windows 11 Pro verschlüsselt die Festplatte oft automatisch (BitLocker). Wenn wir gleich
Secure Boot ausschalten, fragt Windows beim nächsten Start nach einem 48-stelligen
**Wiederherstellungsschlüssel**. Ohne ihn kommst du nicht mehr an Windows heran.

1. Startmenü → `cmd` eintippen → **Als Administrator ausführen**
2. Eingeben: `manage-bde -protectors -get C:`
3. Die Zahl unter **„Numerisches Kennwort“** abfotografieren UND auf Papier notieren.
4. Zusätzlich liegt sie meist unter https://account.microsoft.com/devices/recoverykey

Steht dort „BitLocker ist deaktiviert“? Dann ist alles gut, weiter mit Schritt 2.

## 2. Dateien sichern

Kopiere auf die **externe SSD Evo**: Dokumente, Bilder, Desktop, Downloads und
Browser-Lesezeichen (Firefox/Chrome: am besten mit Konto synchronisieren).

## 3. Sierra Chart sichern

1. Sierra Chart **beenden**.
2. Den kompletten Ordner `C:\SierraChart` auf die externe SSD kopieren.
   (Darin stecken Chartbooks, Tastenkürzel, Einstellungen und Daten.)
3. Notiere dir deine Zugangsdaten (Sierra-Chart-Konto, Denali, Teton) in KeePass/Passwort-Manager.

Unter NixOS holst du den Ordner mit einem einzigen Befehl wieder zurück, siehe
[06-sierra-chart.md](06-sierra-chart.md).

## 4. Programmliste

Einstellungen → Apps → Installierte Apps. Was du davon brauchst, kommt in
`einstellungen.nix`. Linux-Alternativen: [07-windows-programme.md](07-windows-programme.md).

## 5. Schnellstart ausschalten

Sonst sperrt Windows die Festplatte, und NixOS kann sie nicht lesen.

Systemsteuerung → Energieoptionen → „Auswählen, was beim Drücken des Netzschalters
geschehen soll“ → „Einige Einstellungen sind momentan nicht verfügbar“ → Haken bei
**„Schnellstart aktivieren“ entfernen** → Speichern.

## 6. Platz schaffen (nur wenn Windows bleiben soll / Dual-Boot)

1. Rechtsklick auf Start → **Datenträgerverwaltung**
2. Rechtsklick auf `C:` → **Volume verkleinern**
3. Mindestens **150 GB** (besser 300 GB) frei machen. Den freien Bereich **nicht** formatieren.

> Soll Windows komplett weg? Dann diesen Schritt überspringen. Empfehlung fürs
> Trading: Windows die ersten Wochen als Notfall-Lösung behalten.

## 7. USB-Stick vorbereiten

1. NixOS herunterladen: https://nixos.org/download → **NixOS: the Linux distribution**
   → **Graphical ISO image** (64-bit Intel/AMD). Version **26.11**.
2. **`nixos-config.zip`** (deine fertige Konfiguration) aus dem Projekt herunterladen.

**Weg A: Ventoy-Stick (hast du schon, empfohlen)**

3. Beide Dateien einfach auf den Ventoy-Stick kopieren, wie auf einen normalen USB-Stick:
   die ISO-Datei und `nixos-config.zip`. Nichts wird gelöscht, andere ISOs dürfen draufbleiben.
4. Fertig. Beim Start zeigt Ventoy ein Menü, dort die NixOS-ISO wählen, dann
   **„Boot in normal mode“**. Bleibt der Bildschirm hängen: nochmal starten und **„Boot in grub2 mode“** wählen.

**Weg B: Rufus (nur falls Ventoy nicht startet; der Stick wird gelöscht, mind. 8 GB)**

3. **Rufus** herunterladen: https://rufus.ie
4. Rufus starten → USB-Stick auswählen → „AUSWAHL“ → ISO-Datei → **Start**
   → bei Nachfrage **„Im DD-Image-Modus schreiben“** wählen.
5. `nixos-config.zip` auf die externe SSD oder einen zweiten Stick kopieren.

## 8. Secure Boot ausschalten (PC)

NixOS startet nicht mit eingeschaltetem Secure Boot.

1. PC neu starten, sofort mehrmals **F2** drücken → BIOS (Visual BIOS).
2. **Boot** → **Secure Boot** → **Secure Boot: Disabled**.
3. **F10** → Speichern und beenden.

Wenn Windows jetzt den BitLocker-Schlüssel will: den aus Schritt 1 eingeben.

➡️ Weiter mit [02-installation.md](02-installation.md)
