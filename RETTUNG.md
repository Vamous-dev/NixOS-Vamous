# 🛟 RETTUNG – wenn gar nichts mehr geht

Kurz und der Reihe nach. Immer zuerst die oberste Stufe probieren.
Deine Dateien gehen dabei **nie** verloren.

Unten steht `nutzer` für **deinen Anmeldenamen** und `/dev/nvme0n1pX` für **deine verschlüsselte Partition**.
Deinen Anmeldenamen zeigt `ls /home`, die Partition `lsblk -f` (die Zeile mit **crypto**).

> **Befehlsnamen:** Seit 4.48 heißen die Befehle englisch (`system-rollback`, `system-apply`, ...).
> Startest du einen **älteren** Eintrag aus dem Startmenü, gibt es dort nur die alten Namen:
> `system-zurueck`, `system-anwenden`, `notfall-zugang`. Im neuen System gehen beide.

---

## 1. Passwort wird beim Anmelden nicht angenommen

**a) Tastatur prüfen** (häufigste Ursache)
- NumLock an? Feststelltaste aus?
- Auf das Auge im Passwortfeld klicken, um zu sehen, was ankommt. Steht dort z statt y?

**b) Auf der Textkonsole testen**
1. `Strg + Alt + F2` drücken, bis „login:“ erscheint.
2. `nutzer` eingeben, dann das Passwort.
3. Geht es dort, ist nur der Anmeldebildschirm schuld. Dann `passwd` eingeben (neues Passwort setzen), danach mit `Strg + Alt + F1` zurück.

**c) Mit dem Notfall-Zugang** (nur wenn vorher einmal `emergency-access` ausgeführt wurde)
1. `Strg + Alt + F2`, bei „login:“ `root` eingeben, dann das Notfall-Passwort aus Bitwarden.
2. `passwd nutzer` eingeben und zweimal ein neues Passwort setzen.
3. `exit`, dann `Strg + Alt + F1` und normal anmelden.

**d) Mit deinem Rettungs-Stick** (einfachster Weg, geht immer)
1. Ventoy-Stick in den PC stecken. Beim Einschalten **F10** drücken und **„UEFI: USB, Partition 2“** wählen.
2. Im Ventoy-Menü **NixOS-Rettung.iso** wählen und den ersten Eintrag starten.
3. Im Dock links auf **„Passwort retten“** klicken (oder im Terminal `passwort-retten` tippen).
4. Festplatten-Passwort eingeben, dann zweimal das neue Passwort. Fertig.
5. Stick abziehen, neu starten, normal anmelden.

Tastatur und Sprache sind dort schon deutsch, Firefox zeigt diese Anleitung.
Den Stick baust du einmal am PC mit `rescue-usb-build`.

**e) Mit dem normalen NixOS-Stick, von Hand** (falls der Rettungs-Stick fehlt)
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

## 1b. Anmeldebildschirm zeigt einen fremden Namen, kein Passwort geht

Das passiert, wenn in `einstellungen.nix` ein anderer `benutzername` stand als dein
Anmeldename. NixOS legt dann einen neuen Benutzer an.
Deine Dateien in `/home/<dein Name>` bleiben, aber dein Passwort gehört zum alten Namen.

- **Seit Version 4.43 verhindert:** `system-apply` prüft vor jedem Bauen, ob der Name stimmt,
  und stellt ihn automatisch richtig.
- **Falls es trotzdem passiert:** Rettungs-Stick starten → **„Passwort retten“**. Das Programm
  erkennt den falschen Namen, stellt ihn auf deinen Namen zurück, installiert das System neu
  (Dateien bleiben, braucht Internet, 10–30 Minuten) und fragt dann nach dem neuen Passwort.
- **Wichtig:** Ältere Einträge im Startmenü helfen in diesem Fall **nicht**, weil das Passwort
  des alten Namens gelöscht wurde. Also gleich zum Stick greifen.
- Hinweis: „Nutzer“ auf dem Anmeldebildschirm ist normal. Das ist nur der Anzeigename
  von `nutzer`. Ein Problem ist es erst, wenn `/home` einen zweiten Ordner bekommt.

---

## 2. Nach einem Update startet der PC nicht richtig oder etwas ist kaputt

1. Neu starten. Im Startmenü **„NixOS – All configurations“** wählen und den **vorletzten** Eintrag nehmen.
2. Anmelden und `system-rollback` eingeben. Damit wird dieser Stand der neue Normalzustand.

---

## 3. Festplatten-Passwort vergessen

Den Wiederherstellungsschlüssel aus Bitwarden oder vom Papier statt des Passworts eingeben.
Noch keinen? Jetzt anlegen: `disk-recovery-key`.

---

## 4. Konfiguration neu holen (z. B. nach Neuinstallation)

Diese Seite und die ganze Konfiguration liegen auf GitHub. Vom Live-Stick aus:
Firefox öffnen, die eigene GitHub-Seite aufrufen und **Code → Download ZIP** wählen.
Danach weiter mit [anleitung/02-installation.md](anleitung/02-installation.md).
Die private `persoenlich.nix` ist nicht auf GitHub. Sie liegt in der Sicherung bzw. in der letzten ZIP.

---

## Einmal vorsorgen (15 Minuten)

- `rescue-usb-build`: deinen Rettungs-Stick auf den Ventoy-Stick legen.
- `emergency-access`: Notfall-Passwort setzen und in Bitwarden speichern.
- `disk-recovery-key`: Wiederherstellungsschlüssel aufschreiben.
- Ventoy-Stick mit NixOS-ISO griffbereit halten.
