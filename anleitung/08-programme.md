# Deine Programme: was installiert ist und warum

Grundregel: **nativ aus NixOS** (schnell, automatisch aktuell). Geschlossene Apps, die man
lieber einsperrt (WhatsApp, Discord, Spotify, Blockstream), laufen als **Flatpak** in einer Sandbox.

## Deine bisherigen Apps

| Du nutzt | Unter NixOS | Wie |
|---|---|---|
| Bitwarden, Proton Pass | Bitwarden, Proton Pass | Flatpak (Sandbox) |
| Signal, Telegram | Signal, Telegram | nativ (Open Source) |
| WhatsApp | **ZapZap** (WhatsApp Web als App) | Flatpak, abgeschottet. Eine offizielle Linux-App gibt es nicht. |
| Discord | **Vesktop** (ohne Tracking, Bildschirm mit Ton teilen) | nativ; offizielles Discord optional als Flatpak |
| Brave | Brave, **vergisst alles beim Schließen** | nativ + Richtlinien |
| Helium | Helium (mit Verlauf) | AppImage über **Gear Lever**, siehe unten |
| Proton Mail, Proton VPN | Proton Mail, Proton VPN | nativ |
| Proton Drive | Web-Version im Browser | Eine Linux-App ist angekündigt, aber noch nicht erschienen. |
| Aegis (2FA) | bleibt auf dem Handy; am PC **Ente Auth** | Ente Auth kann Aegis-Exporte importieren |
| Cursor, VS Code | Cursor, **VSCodium** (VS Code ohne Microsoft-Tracking) | nativ |
| OBS, Thunderbird, OnlyOffice | dieselben | nativ |
| Sierra Chart | Sierra Chart über Wine | eigene Umgebung, siehe 06 |
| TradingView | TradingView Desktop | nativ |
| FreeTube | FreeTube | nativ |
| Send to Kindle | **Calibre** („An Gerät senden“ per E-Mail) oder amazon.com/sendtokindle | nativ |
| Claude Desktop | offizielle Linux-App von Anthropic, direkt im System | installiert sich beim ersten Anmelden selbst, Updates jeden Montag automatisch |
| Icedrive | Icedrive-AppImage über **Gear Lever** | siehe unten |
| Gmail, X | im Browser (Helium: ⋮ → „Als App installieren“) | Empfehlung: Gmail nach Proton Mail umziehen |
| Wispr Flow | **Handy** (Diktieren, läuft komplett lokal) | nativ |
| WinRAR, 7-Zip | im Dateimanager eingebaut (Rechtsklick → Entpacken) | rar, 7z, zip |
| Mullvad VPN, IVPN | beide | nativ. **Immer nur ein VPN gleichzeitig verbinden.** |

## AppImages mit Gear Lever (Helium, Icedrive)

1. Programm-Seite öffnen und die **AppImage**-Datei laden:
   - Helium: https://github.com/imputnet/helium-linux/releases (Datei `...x86_64.AppImage`)
   - Icedrive: https://icedrive.net/apps/desktop-laptop (Linux)
2. Die Datei doppelklicken → **Gear Lever** öffnet sich → „Integrieren“.
3. Fertig, das Programm steht im Startmenü. Gear Lever meldet auch Updates.

## Bitcoin & Krypto

| App | Zweck | Absicherung |
|---|---|---|
| BitBoxApp | BitBox02 | USB-Regeln eingebaut |
| Blockstream App (Green) | BTC, Liquid, Lightning, Jade | Flatpak (Sandbox) |
| Sparrow | BTC für Profis, Hardware-Wallets, Multisig | nativ |
| Electrum | BTC + Lightning | **Firejail-Käfig** (sieht deine Dateien nicht) |
| Feather | Monero (XMR) | nativ |
| Aqua | nur Android/iOS | – |

Tipp: Für größere Beträge immer die Hardware-Wallet benutzen. Auf dem NitroPad (Trading) ist
alles dabei, aber keine Spiele und keine Hacker-Tools, damit es schlank bleibt.

## Sicherheit & Datenschutz

| App | Zweck |
|---|---|
| OpenSnitch *oder* Portmaster | Programm-Firewall (immer nur eine aktiv, Schalter `programmFirewall`) |
| Mullvad Browser, Tor Browser | anonym surfen |
| VeraCrypt | verschlüsselte Container/USB-Sticks |
| KeePassXC | Offline-Passwortdatei für Notfälle |
| Metadata Cleaner, BleachBit | Metadaten entfernen, Datenmüll löschen |
| ClamTk | Virenscanner für Downloads/USB-Sticks |
| Vorta | verschlüsselte Backups (z.B. auf die Samsung T5) |
| Timeshift + Schnappschüsse | Sicherungspunkte deiner Dateien |

## Mit deinem GrapheneOS-Handy

| Am PC | Am Handy (F-Droid/Accrescent/Play) | Wofür |
|---|---|---|
| KDE Connect (PC) / GSConnect (Laptops) | KDE Connect | Dateien, Zwischenablage, Benachrichtigungen |
| LocalSend | LocalSend | Dateien schicken, ohne Cloud |
| Syncthing | Syncthing-Fork | Ordner automatisch abgleichen, ohne Cloud |
| Ente Auth / Ente Photos | Ente Auth / Ente Photos | 2FA-Codes und Fotos, Ende-zu-Ende verschlüsselt |
| Proton-Apps | Proton-Apps | Mail, Pass, VPN, Drive |
| Signal, Molly | Signal / Molly | Messenger |

## Selbst gehostete Cloud

Das ist **Nextcloud**. Der Nextcloud-Client ist installiert. Daneben sind Filen
(verschlüsselte Cloud aus Deutschland) und Syncthing dabei.

## Fotobearbeitung (statt Adobe)

| Adobe | Open Source |
|---|---|
| Photoshop | GIMP, Krita, Pinta (einfach) |
| Lightroom | darktable, RawTherapee |
| Illustrator | Inkscape |
| InDesign | Scribus |
| Premiere | Kdenlive |

## Elgato

Elgato hat keine Linux-Apps. Stattdessen:
- **Stream Deck** → StreamController (fertig eingerichtet)
- **Facecam/Cam Link/Capture-Karten** → laufen ohne Treiber; Regler in „Kamera-Regler“ (cameractrls) oder guvcview
- **Key Light** → über die Elgato-App am Handy steuern

## Programme anderer Systeme

- **Distrobox** (Oberfläche **BoxBuddy**): fertige Debian-, Fedora- und Arch-Box.
  In BoxBuddy die Box wählen → Programm installieren → erscheint im Startmenü.
- **Bottles**: Windows-Programme mit Oberfläche. Sierra Chart bleibt in seiner eigenen Umgebung.
- **Gear Lever**: AppImages.
- **Flatpak/Discover/GNOME Software**: App-Store.
