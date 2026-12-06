# Firmware: UEFI, Dasharo, Libreboot, Heads & Co.

**Deine Geräte brauchen hier nichts.** NUC, Latitude und Surface haben ihr originales UEFI,
das NitroPad hat **Dasharo (UEFI)**. Alle starten über UEFI, genau so ist die Konfiguration gebaut.

`einrichten.sh` erkennt die Firmware selbst. Die Einstellung heißt `firmware` (in `einstellungen.nix`,
pro Gerät überschreibbar) und wird bei Bedarf automatisch in `geraete/<gerät>.nix` eingetragen.

| Firmware | Einstellung | Startmenü | Verschlüsselung | Sicher? |
|---|---|---|---|---|
| Original-UEFI (NUC, Dell, Surface) | `"uefi"` | systemd-boot oder GRUB | wie im Installer | ✅ getestet, Standard |
| **Dasharo** UEFI (NitroPad) | `"uefi"` | systemd-boot | wie im Installer | ✅ wie normales UEFI |
| System76 Open Firmware | `"uefi"` | systemd-boot | wie im Installer | ✅ wie normales UEFI |
| Libreboot, Canoeboot (SeaBIOS oder GRUB) | `"bios"` | GRUB auf der Festplatte | Installer verschlüsselt alles, GRUB entsperrt | ⚠️ erst beim ersten Start sicher |
| Skulls (SeaBIOS) | `"bios"` | GRUB auf der Festplatte | wie oben | ⚠️ erst beim ersten Start sicher |
| **Heads** (Nitrokey) | `"heads"` | Heads liest das GRUB-Menü | `/boot` **unverschlüsselt**, Rest verschlüsselt | ⚠️ erst beim ersten Start sicher |

## Ohne UEFI (Libreboot, Canoeboot, Skulls)

Nichts Besonderes tun. Im Installer normal installieren, mit Verschlüsselung.
`einrichten.sh` merkt, dass kein UEFI da ist, fragt einmal „Heads?“ (→ **Nein**) und
trägt die Startfestplatte (z.B. `/dev/sda`) selbst ein.

Libreboot/Canoeboot mit **GRUB-Payload**: Im Libreboot-Menü den Eintrag
„Load SeaBIOS“ oder „Search for GRUB2 configuration on external media/internal HDD“ wählen.
Beides findet NixOS.

## Heads (Nitrokey, NitroPad mit Heads)

Heads prüft bei jedem Start, ob jemand `/boot` verändert hat. Dafür muss `/boot` **lesbar** sein.

1. Im Installer bei „Partitionen“ **Manuell** wählen:
   - 1 GB **ext4**, Einhängepunkt **`/boot`**, **nicht** verschlüsseln
   - Rest **btrfs**, Einhängepunkt **`/`**, **verschlüsseln**
2. `einrichten.sh` → bei „Ist auf diesem Gerät Heads installiert?“ **j** antworten.
3. **Nach jedem Update** (auch dem automatischen am Wochenende) meldet Heads beim nächsten Start,
   dass sich `/boot` geändert hat. Das ist richtig so:
   - „Update checksums and sign all files in /boot“ wählen
   - Nitrokey einstecken, PIN eingeben. Fertig.
   - Hast du **kein** Update gemacht und Heads meldet trotzdem eine Änderung: **nicht** signieren,
     PC aus und um Hilfe fragen. Dann hat jemand am PC manipuliert.

## Was erst beim ersten Start sicher ist

Ohne passendes Gerät lässt sich nur prüfen, dass die Konfiguration fehlerfrei zusammenpasst
(das ist automatisch getestet). Ob Libreboot, Skulls oder Heads das Startmenü wirklich finden,
zeigt erst der erste Start. Geht es schief: Startmenü des Installers nehmen oder vom Stick starten
und `system-rollback` ausführen.
