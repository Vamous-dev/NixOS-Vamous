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
| **Headset (Astro A50 Gen 4/5)** | Akku/Mithörton/Chatmix: `headsetcontrol` (GNOME: Symbol oben rechts) |

**Ausnahmen, die du melden solltest:**
- **DisplayLink-Docks** (USB-Docks mit Monitoranschluss) brauchen einen Treiber, den man
  manuell herunterladen muss. Sag Claude Bescheid, dann wird er eingebaut.
- **Firmware-Updates** für Geräte: Einstellungen → Firmware (bzw. `fwupdmgr update`).
- Astro-A50-Firmware-Updates gehen nur über Logitech G Hub unter Windows.

## Maus mit USB-Empfänger (z.B. BlueBuilt)

Funkmäuse mit kleinem USB-Stick (2,4 GHz) und Kabelmäuse funktionieren sofort: einstecken, fertig.
Kein Koppeln über Bluetooth nötig.

**Zeiger verloren?** Maus schütteln, dann wird der Zeiger kurz groß (KDE).
Unter GNOME die **Strg**-Taste drücken, dann erscheint ein Kreis um den Zeiger.
