# Installations-Stick für einen anderen PC (z.B. einen Freund)

Ein Stick, der NixOS **neben Windows** installiert und danach alles von selbst einrichtet.
Der Installer ist **Calamares**, derselbe grafische Installer wie bei Manjaro, KDE neon oder Lubuntu.

## Was der Stick schon weiß

- Sprache, Tastatur und Zeitzone aus der Gerätedatei (`geraete/<gerät>.nix`)
- KDE Plasma ist vorausgewählt
- Partitionen: **„Neben Windows installieren“**, **Verschlüsselung angehakt**, btrfs
- Die Konfiguration liegt nach der Installation schon im neuen System (`~/nixos-config`),
  **ohne** deine privaten Dateien: keine `persoenlich.nix`, keine anderen Geräte, kein `hardware/`
- Beim ersten Anmelden startet die Einrichtung (`einrichten.sh <gerät>`) von selbst

## Stick bauen (auf deinem PC)

Die Gerätedatei muss in `geraete/` liegen (z.B. `geraete/freund.nix`). Dann:

```bash
installer-usb-build freund
```

Steckt dein Ventoy-Stick, landet `NixOS-Install-freund.iso` direkt darauf. Sonst liegt die
Datei in `Dokumente/NixOS-Configs/`.

Der Anmeldename gehört **nicht** in die Gerätedatei: Er kommt aus dem Installer.

---

# Installing NixOS (for the person who gets the PC)

Takes about 1–2 hours, most of it waiting. A LAN cable is easiest.

## 1. In Windows, before you start

1. **BitLocker / Device encryption:** Start → type `cmd` → *Run as administrator* →
   `manage-bde -status C:`. If it says *Protection On*: Settings → Privacy & security →
   Device encryption → **Off**, and wait until it says decrypted. (The installer cannot shrink an
   encrypted Windows drive.) Write down your recovery key anyway:
   https://account.microsoft.com/devices/recoverykey
2. **Back up** your important files.
3. **Fast Startup off:** Control Panel → Power Options → *Choose what the power buttons do* →
   *Change settings that are currently unavailable* → untick **Turn on fast startup**.
4. Free space: at least **150 GB** free on the drive you want to install on.

## 2. Start from the stick

1. Plug in the stick, restart, press the boot menu key (often **F12**, **F11** or **F8**).
   If that doesn't work: enter the BIOS (**Del** or **F2**) and turn **Secure Boot off**.
2. Pick the entry **"UEFI: …"** of the stick. On a Ventoy stick pick `NixOS-Install-…iso`.
3. The desktop and the installer open by themselves after about a minute.
4. The installer needs **internet**. No LAN cable? Click the network icon at the bottom right
   (next to the clock), pick your Wi-Fi, type its password. The red line *"not connected to the
   Internet"* then disappears by itself.

## 3. The installer

Everything is preselected. Check, then click **Next**:

| Page | What to do |
|---|---|
| Welcome, Location, Keyboard | already set (language, time zone, keyboard) |
| Users | your name, login name (lowercase, e.g. `alex`), a password you can type |
| Desktop | **Plasma** (already selected) |
| Unfree software | **tick it** (needed for the NVIDIA driver) |
| Partitions | **Install alongside**, pick the drive with Windows, drag the slider. **Encrypt system** stays ticked: choose a passphrase you type at every start |
| Summary | **Install** |

Restart at the end and pull out the stick.

## 4. First start

1. In the black boot menu pick **NixOS** (Windows is listed there too).
2. Type the disk passphrase, then log in.
3. A terminal opens by itself and builds your system (30–60 minutes).
   **Keep it open.** Type your password once when it asks.
4. When it says **"✅ Fertig!"** (= done): restart. Finished.

Something went wrong? Restart the PC. The setup starts again by itself until it has worked.
