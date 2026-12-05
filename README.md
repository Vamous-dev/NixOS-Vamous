# 🐧 NixOS für Trader – idiotensicher, für mehrere Geräte

Eine komplette NixOS-Konfiguration für den Umstieg von Windows, gebaut für einen Daytrader
mit Sierra Chart. **Programmieren musst du nicht:** Alles Einstellbare sind Schalter
(`true`/`false`) und Listen in drei Dateien. Jede Änderung wird vorher geprüft, und jeder
Systemstand lässt sich mit einem Befehl zurückholen.

![Prüfung](../../actions/workflows/pruefung.yml/badge.svg)

## 💻 Geräte

| Datei | Gerät | Oberfläche | Schwerpunkt |
|---|---|---|---|
| [`geraete/nuc.nix`](geraete/nuc.nix) | Intel NUC 13 (i7), 3 Monitore | KDE Plasma | Haupt-PC: Trading, CachyOS-Kernel und Tuning, Gaming, Dual-Boot mit Windows |
| [`geraete/nitropad.nix`](geraete/nitropad.nix) | NitroPad NS51 (Dasharo) | GNOME | Trading unterwegs, **Stabilität vor Tempo** (LTS-Kernel) |
| [`geraete/latitude.nix`](geraete/latitude.nix) | Dell Latitude 5490 | GNOME | Alltag |
| [`geraete/surface.nix`](geraete/surface.nix) | Microsoft Surface Studio | GNOME | Touch und Stift |

## ✏️ So wird es persönlich

| Datei | Was du dort einstellst |
|---|---|
| [`einstellungen.nix`](einstellungen.nix) | **Alle Geräte:** über 100 Schalter (welche Programme, Datenschutz, Updates), Dock-Reihenfolge, Tastenkürzel, Autostart, Arbeitsflächen, Fenster-Anordnung, Wecker, Handelszeiten |
| [`persoenlich.nix`](persoenlich.nix) | Brave-Lesezeichen (mit Ordnern), Brave-Startseite, Web-Apps (Proton Mail, X, Loom, Kindle ...) |
| [`geraete/<gerät>.nix`](geraete/) | Pro Gerät: Oberfläche, Monitore (Auflösung, Hz, Lage, HDR), Kernel, Tastatur, Computername |

Eigene Kopie: Repo klonen, `persoenlich.nix` durch [`persoenlich-beispiel.nix`](persoenlich-beispiel.nix)
ersetzen (die echte Datei enthält die Lesezeichen des Besitzers), Geräte-Dateien anpassen.

## 📦 Was drin ist

**Trading**
- Sierra Chart und Ironbeam (Windows-Programme über Wine, getrennte Umgebungen). Installieren sich beim ersten Klick im Dock selbst.
- Sierra Chart startet automatisch auf festem Monitor, maximiert. Meta+Esc blendet alles andere aus.
- **Automatische Trade-Aufnahme:** Ist in Sierra Chart eine Position offen, wird der Hauptmonitor unsichtbar aufgenommen, bei „flat“ gestoppt (`Videos/Trades/5.12.26_16:04_Trade-1.mp4`). Liest nur Positionen, sendet nie Orders.
- News-Wecker vor wichtigen Wirtschaftsdaten, „Nicht stören“ während der Handelszeit, Weltuhren.
- TradingView, NexusFi, Volland, ForexFactory, Bloomberg als Lesezeichen/Web-Apps.

**Browser und Kommunikation**
- Brave als Hauptbrowser (ganz normal, **keine Richtlinien**), dazu Mullvad Browser und Tor Browser.
- Lesezeichen werden als normale Lesezeichen angelegt, nie überschrieben, nur ergänzt.
- Ferdium (WhatsApp, Telegram, Matrix, NexusFi in einem Fenster), Signal, Threema, Vesktop (Discord), Thunderbird.
- Mini-Übersetzer (Crow Translate) im Systembereich, **Meta+Y** übersetzt markierten Text überall.

**Arbeiten und Lernen**
- Claude (App und Terminal), „Arbeitsfenster“ (Meta+A): Terminal, Claude, Notizen und X als Tabs in einem Fenster.
- Notizen im Terminal (`notiz`, Editor micro mit VS-Code-Tasten), Obsidian mit Claude-Gedächtnis-Tresor.
- OnlyOffice, VSCodium, Cursor, Foliate (E-Books mit Übersetzen), Calibre, Kindle-Web-App.
- Haftnotiz, Papierkorb und Taschenrechner auf dem Schreibtisch, Meta+G ordnet Fenster fest an.

**Sicherheit und Datenschutz**
- Festplattenverschlüsselung (LUKS) mit Notfallschlüssel, Proton VPN, Mullvad VPN, IVPN.
- Bitwarden als einziger Passwort-Manager (App, keine Browser-Erweiterung). Brave speichert keine Passwörter.
- Krypto-Wallets (BitBox, Blockstream Green, Sparrow, Electrum, Feather), abgeschottet.
- Virenscanner, Schnappschüsse, Backup (Vorta), wöchentliche Gesundheitsprüfung.

**Alltag und Hardware**
- Spectacle für Bildschirmfotos (Alt+S) und Videos (Meta+Umschalt+R), Kdenlive, OBS, VLC, mpv, FreeTube.
- Astro A50: eigenes Symbol mit Akku, Mithören, Klang, Lichtern. Elgato-Capture, Gamepads, Drucker und Scanner ohne Treibersuche.
- Spotify, Steam und Gaming-Tuning (CachyOS-Einstellungen), Distrobox, Bottles, Flatpak-Store.
- Automatische Updates am Wochenende nachts, gleiches Hintergrundbild auf allen Monitoren.

Komplette Liste mit Herkunft: [anleitung/12-programme-uebersicht.md](anleitung/12-programme-uebersicht.md).

## 🚫 Was bewusst NICHT drin ist

- **Keine Zugangsdaten:** keine Passwörter, E-Mail-Adressen, 2FA-Codes, Schlüssel. Die gehören in Bitwarden, Logins macht man einmal im Programm.
- **Kein echter Name:** Benutzer und Rechner heißen neutral (`pc`, `laptop1`, `laptop2`, `studio`), Git-Autor ist `nixos`.
- **Keine Brave-Richtlinien** und keine Zwangs-Erweiterungen. Erweiterungen wie DeepL oder Loom installiert man selbst.
- **Keine Programm-Firewall wie OpenSnitch**, die ständig nachfragt. Sicherheits-Tools dürfen nicht beim Arbeiten stören.
- **Kein verschlüsseltes DNS** (die VPNs übernehmen das), **kein x86-64-v3-Selbstbau** (dauert Stunden).
- **Keine Hardware-Kennungen:** `hardware/<gerät>/` wird bei der Einrichtung auf dem Gerät selbst befüllt.
- **Keine Raubkopie-Seiten** als Lesezeichen.

## 🚀 Umstieg

| | Anleitung | Dauer |
|---|---|---|
| 1 | [Vorbereitung unter Windows](anleitung/01-vorbereitung-windows.md) (BitLocker-Schlüssel!, Sicherung, USB-Stick, BIOS) | ~1 h |
| 2 | [NixOS installieren & einrichten](anleitung/02-installation.md) (mit Festplattenverschlüsselung) | ~1 h |
| 3 | [Sierra Chart einrichten](anleitung/06-sierra-chart.md) | ~20 min |

Danach: [Alltag](anleitung/03-alltag.md) · [Deine Programme](anleitung/08-programme.md) ·
[CachyOS & Gaming](anleitung/09-geschwindigkeit-und-gaming.md) · [Neue Geräte](anleitung/11-neue-geraete.md) ·
[Probleme lösen](anleitung/05-probleme-loesen.md) · [Erste Schritte](anleitung/13-erste-schritte.md) ·
[Firmware](anleitung/14-firmware.md) · [Fenster kacheln](anleitung/15-kacheln.md)

## 🧰 Befehle

Alle Befehle mit Erklärung: **[BEFEHLE.txt](BEFEHLE.txt)**. Die wichtigsten:

| Befehl | Was er macht |
|---|---|
| `system-anwenden` | Änderungen übernehmen (fragt das Passwort gleich am Anfang, prüft, protokolliert) |
| `system-update` | Updates installieren |
| `system-zurueck` | Letzte Änderung rückgängig |
| `system-hilfe` | Kurzübersicht |

Neue Version ohne GitHub (per ZIP): ZIP nach Downloads, dann
`rm -rf /tmp/neu && mkdir /tmp/neu && unzip ~/Downloads/nixos-config.zip -d /tmp/neu`,
`bash /tmp/neu/nixos-config/zip-uebernehmen.sh`, `system-anwenden`.

## 🛡️ Warum das idiotensicher ist

1. **Prüfung vor jeder Änderung:** Tippfehler, falsche Werte und unbekannte Schalter werden mit deutscher Meldung abgefangen, bevor am System etwas passiert.
2. **Alles oder nichts:** Schlägt etwas fehl, läuft das alte System unverändert weiter.
3. **Zeitreise:** Jeder Systemstand bleibt erhalten (`system-zurueck` oder beim Start auswählen).
4. **Lückenloses Protokoll:** jede Änderung mit Datum in Git und Logdatei.
5. **Automatischer Test auf GitHub** für alle Geräte und alle Skripte.

## 📁 Was liegt wo?

```
einstellungen.nix      ← Schalter für alle Geräte
persoenlich.nix        ← Lesezeichen, Startseite, Web-Apps
geraete/*.nix          ← pro Gerät
BEFEHLE.txt            ← alle Befehle erklärt
anleitung/             ← Anleitungen
module/, werkzeuge/,   ← die Technik (nicht anfassen)
pakete/
hardware/<gerät>/      ← wird auf dem Gerät automatisch befüllt
flake.nix, flake.lock  ← Versionen (nicht anfassen)
CHANGELOG.md           ← alle Änderungen
```

## Hinweis

`persoenlich.nix` enthält die echten Lesezeichen des Besitzers, darunter geteilte Mega-Ordner.
Das ist bewusst so veröffentlicht.
