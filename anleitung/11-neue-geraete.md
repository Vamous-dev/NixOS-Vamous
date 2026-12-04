# Neue Geräte anschließen (Monitor, Maus, Tastatur, Drucker ...)

Die Konfiguration legt **nichts fest verdrahtet** an. Neue Geräte werden automatisch erkannt.

| Gerät | Was du tust |
|---|---|
| **Monitor** | Einstecken. Anordnung/Auflösung/Hz: Systemeinstellungen → Anzeige. Variable Bildwiederholrate und HDR stellst du dort ebenfalls ein (KDE). |
| **Bluetooth-Maus/Tastatur/Kopfhörer** | Bluetooth-Symbol → „Gerät hinzufügen“. Akkustand wird angezeigt. |
| **Logitech (Unifying/Bolt)** | Programm **Solaar** |
| **Gaming-Maus (Logitech G, Steelseries, Roccat ...)** | Programm **Piper** (Tasten, DPI, Licht) |
| **Razer** | In `geraete/<gerät>.nix` `razer = true;` → `system-anwenden` → Programm **Polychromatic** |
| **Grafiktablett (Wacom ...)** | Einstecken, Einstellungen → Grafiktablett |
| **Drucker/Scanner** | Einstecken oder im WLAN einschalten. Einstellungen → Drucker → Hinzufügen. Fast alle Hersteller sind dabei. |
| **Gamepad** | Einstecken oder per Bluetooth koppeln |
| **Stream Deck** | StreamController |
| **Webcam/Capture-Karte** | Einstecken, läuft sofort |
| **Hardware-Wallet** | Einstecken, BitBoxApp/Sparrow/Blockstream öffnen |
| **Nitrokey/YubiKey** | Einstecken (Nitrokey App 2 / Yubico Authenticator) |
| **Handy** | KDE Connect / GSConnect, oder per USB-Kabel (Dateien) |
| **Headset (Astro A50 Gen 4/5)** | KDE: Symbol unten rechts mit Akku-Zahl, siehe unten. GNOME: Symbol oben rechts |

**Ausnahmen, die du melden solltest:**
- **DisplayLink-Docks** (USB-Docks mit Monitoranschluss) brauchen einen Treiber, den man
  manuell herunterladen muss. Sag Claude Bescheid, dann wird er eingebaut.
- **Firmware-Updates** für Geräte: Einstellungen → Firmware (bzw. `fwupdmgr update`).
- Astro-A50-Firmware-Updates gehen nur über Logitech G Hub unter Windows.

## Headset Astro A50

Unten rechts im Systembereich steht ein farbiges Feld mit dem **Akkustand** (grün, ab 30 % orange,
ab 15 % rot, ⚡ = lädt, – = nicht gefunden). Maus drauf zeigt Akku und Chatmix.
**Rechtsklick** öffnet das Menü: Mithören (eigene Stimme hören), Klang, Lichter, Sprachansagen,
automatisch aus. Was davon erscheint, hängt davon ab, was dein Headset kann.

Siehst du nur „–“: Die Basisstation muss per USB am PC stecken. Danach „Neu einlesen“ im Menü.
Ist das Symbol weg (z. B. „Beenden“ geklickt): Programm **Headset (Astro A50)** im Startmenü öffnen.

**Firmware-Updates** für Headset und Basisstation gehen weiterhin nur mit Logitech G Hub unter Windows.

## Maus mit USB-Empfänger (z.B. BlueBuilt)

Funkmäuse mit kleinem USB-Stick (2,4 GHz) und Kabelmäuse funktionieren sofort: einstecken, fertig.
Kein Koppeln über Bluetooth nötig.

**Zeiger verloren?** Maus schütteln, dann wird der Zeiger kurz groß (KDE).
Unter GNOME die **Strg**-Taste drücken, dann erscheint ein Kreis um den Zeiger.
