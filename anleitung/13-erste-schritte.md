# Erste Schritte nach der Installation

Diese Liste öffnet sich beim ersten Anmelden von selbst. Später findest du sie im Startmenü
unter **Erste Schritte**. Hake ab, was erledigt ist. Die Haken bleiben gespeichert.

## So läuft die Einrichtung ab

**Stufe 1 (nach wenigen Minuten):** `einrichten.sh` öffnet zuerst **Bitwarden**, dann **Claude**,
danach Proton Pass, Signal, WhatsApp (ZapZap), Telegram, Threema, Discord (Vesktop),
Proton Mail und Thunderbird. Gib danach **einmal dein Passwort im Terminal** ein.
Dann kannst du dich anmelden und Claude fragen, was du wo anklicken musst.

**Stufe 2 (im Hintergrund):** Das komplette System wird gebaut. Am Ende kommt die Meldung
„NixOS ist fertig eingerichtet“. Dann neu starten. Nach dem Neustart lädt der PC noch die
abgeschotteten Programme (Flatpaks, Bitwarden zuerst) und meldet „Alle Programme sind installiert“.

> Bitwarden, Proton Pass, WhatsApp und Threema laufen im fertigen System abgeschottet
> (Flatpak). Dort musst du dich nach dem Neustart **einmal neu anmelden**. Das ist der Preis für die Sandbox.

## Checkliste: das lässt sich nicht vorab erledigen

Anmeldungen, Konten und Lizenzen gehören nie in die Konfiguration (die ist öffentlich).
Darum bleiben diese Klicks. Die Reihenfolge ist so gewählt, dass jeder Schritt den nächsten leichter macht.

### Sofort (Stufe 1)
- [ ] **Bitwarden**: anmelden. Danach hast du alle anderen Passwörter.
- [ ] **Claude**: „Anmelden“ → Browser öffnet sich → bestätigen → zurück in die App.
- [ ] **Signal**: „Als verknüpftes Gerät“ → QR-Code mit dem Handy scannen.
- [ ] **WhatsApp (ZapZap)**: QR-Code mit dem Handy scannen.
- [ ] **Telegram, Threema**: QR-Code mit dem Handy scannen.
- [ ] **Discord (Vesktop)**: anmelden.
- [ ] **Proton Mail, Proton Pass**: anmelden.

### Nach dem Neustart
- [ ] Wenn verlangt: **Festplatten-Notfallschlüssel** im Terminal: `festplatte-notfallschluessel` und aufschreiben.
- [ ] **Bitwarden, Proton Pass, WhatsApp, Threema** (jetzt als Flatpak): einmal neu anmelden.
- [ ] **Helium**: AppImage laden und mit **Gear Lever** integrieren (anleitung/08-programme.md).
      Lesezeichen, Startseiten, Erweiterungen und Werbeblocker sind dann schon drin.
- [ ] In Helium anmelden: Ironbeam, X, YouTube, Gmail, Proton, Lichess, Volland, Perplexity, Z.ai.
- [ ] **Bitwarden-Erweiterung** in Helium: einmal anmelden.
- [ ] **Sierra Chart**: `sierrachart-installieren` (anleitung/06-sierra-chart.md), dann deine Sicherung von der externen SSD zurückkopieren.
- [ ] **Thunderbird**: dein Mail-Konto hinzufügen. Deutsch und Datenschutz sind schon eingestellt.
- [ ] **Spotify, Audible, OneNote**: anmelden.
- [ ] **Handy koppeln**: KDE Connect (bzw. GSConnect) auf dem Handy installieren und koppeln.
- [ ] **OBS**: einmal starten und Bildschirm-Freigabe erlauben (anleitung/03-alltag.md).
- [ ] **Monitore** prüfen. Falls etwas falsch ist: anleitung/05-probleme-loesen.md.

## Schon fertig eingestellt (nichts zu tun)

| Programm | Was schon passt |
|---|---|
| Helium, Brave | Startseiten, Lesezeichen-Ordner, Erweiterungen, Werbe- und Cookie-Blocker, verschlüsselte DNS |
| Thunderbird | Deutsch, keine Telemetrie, keine Werbe-Startseite, Bilder von Fremden blockiert |
| VSCodium, Cursor | Telemetrie aus, JetBrains-Schrift, automatisch speichern, Formatieren beim Speichern |
| Ghostty (Terminal) | Schrift, Abstand, Kopieren beim Markieren |
| OBS | Szene „Trading“ mit Hauptbildschirm, Ton und Mikrofon, verlustfreie Aufnahme |
| Desktop | Nachtlicht ab 20 Uhr, Weltuhren, Zwischenablage, Arbeitsflächen, Tastenkürzel |
| Wecker | NY-Opening und rote US-News von ForexFactory |
| Claude-App | installiert sich selbst, Updates jeden Montag |

Einmal angelegte Einstellungen werden **nie überschrieben**. Was du änderst, bleibt.
