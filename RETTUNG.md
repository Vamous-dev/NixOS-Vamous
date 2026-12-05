# 🛟 RETTUNG – wenn gar nichts mehr geht

Kurz und der Reihe nach. Immer zuerst die oberste Stufe probieren.
Deine Dateien gehen dabei **nie** verloren.

Am PC gilt: Benutzer **nutzer**, verschlüsselte Festplatte **/dev/nvme0n1pX**.

---

## 1. Passwort wird beim Anmelden nicht angenommen

**a) Tastatur prüfen** (häufigste Ursache)
- NumLock an? Feststelltaste aus?
- Auf das Auge im Passwortfeld klicken, um zu sehen, was ankommt. Steht dort z statt y?

**b) Auf der Textkonsole testen**
1. `Strg + Alt + F2` drücken, bis „login:“ erscheint.
2. `nutzer` eingeben, dann das Passwort.
3. Geht es dort, ist nur der Anmeldebildschirm schuld. Dann `passwd` eingeben (neues Passwort setzen), danach mit `Strg + Alt + F1` zurück.

**c) Mit dem Notfall-Zugang** (nur wenn vorher einmal `notfall-zugang` ausgeführt wurde)
1. `Strg + Alt + F2`, bei „login:“ `root` eingeben, dann das Notfall-Passwort aus Bitwarden.
2. `passwd nutzer` eingeben und zweimal ein neues Passwort setzen.
3. `exit`, dann `Strg + Alt + F1` und normal anmelden.

**d) Mit dem USB-Stick** (geht immer)
1. Ventoy-Stick mit NixOS-ISO in den PC stecken. Beim Einschalten **F10** drücken, dann **„UEFI: USB, Partition 2“** wählen.
2. Im Ventoy-Menü die NixOS-ISO wählen, dann „Installer GNOME“ oder „Installer Plasma“ starten.
3. Oben rechts WLAN verbinden. In den Einstellungen unter Tastatur **German** hinzufügen und aktivieren.
4. Terminal (Console oder Konsole) öffnen und eingeben, jede Zeile mit Enter:

```
sudo -i
cryptsetup open /dev/nvme0n1pX rettung
mount /dev/mapper/rettung /mnt
nixos-enter --root /mnt
passwd nutzer
exit
reboot
```
(`cryptsetup` fragt nach dem Festplatten-Passwort. Bei `passwd` zweimal exakt dasselbe neue Passwort eingeben.)

5. Stick abziehen, den obersten NixOS-Eintrag starten und mit dem neuen Passwort anmelden.

Weißt du die Partition nicht? `lsblk -f` zeigt sie: Es ist die Zeile mit **crypto**.

---

## 2. Nach einem Update startet der PC nicht richtig oder etwas ist kaputt

1. Neu starten. Im Startmenü **„NixOS – All configurations“** wählen und den **vorletzten** Eintrag nehmen.
2. Anmelden und `system-zurueck` eingeben. Damit wird dieser Stand der neue Normalzustand.

---

## 3. Festplatten-Passwort vergessen

Den Wiederherstellungsschlüssel aus Bitwarden oder vom Papier statt des Passworts eingeben.
Noch keinen? Jetzt anlegen: `festplatte-notfallschluessel`.

---

## 4. Konfiguration neu holen (z. B. nach Neuinstallation)

Diese Seite und die ganze Konfiguration liegen auf GitHub. Vom Live-Stick aus:
Firefox öffnen, die eigene GitHub-Seite aufrufen und **Code → Download ZIP** wählen.
Danach weiter mit [anleitung/02-installation.md](anleitung/02-installation.md).
Die private `persoenlich.nix` ist nicht auf GitHub. Sie liegt in der Sicherung bzw. in der letzten ZIP.

---

## Einmal vorsorgen (5 Minuten)

- `notfall-zugang`: Notfall-Passwort setzen und in Bitwarden speichern.
- `festplatte-notfallschluessel`: Wiederherstellungsschlüssel aufschreiben.
- Ventoy-Stick mit NixOS-ISO griffbereit halten.
