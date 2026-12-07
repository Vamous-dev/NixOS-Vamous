# Ironbeam auf zwei PCs: Warnung im Heimnetz

Du meldest dich jeden Tag zuerst bei Ironbeam an. Läuft Ironbeam aber schon auf dem
zweiten PC (Backup), stört das die Anmeldung. Deshalb melden sich die PCs im Heimnetz
gegenseitig, ob Ironbeam bei ihnen offen ist.

**Was du siehst (auf dem NixOS-PC):**
- „Ironbeam ist auf <PC> verbunden“: dort ist Ironbeam offen und online, also
  wahrscheinlich angemeldet.
- „Ironbeam auf <PC> geschlossen“: du kannst dich hier anmelden.
- „Ironbeam läuft auf zwei PCs!“ (dringend): auf einem der beiden schließen.

**Ehrlich:** Ob du wirklich *angemeldet* bist, weiß nur der Ironbeam-Server. Der PC sieht,
ob Ironbeam läuft und Internet-Verbindungen offen hat. Das ist ein starker Hinweis, kein Beweis.
Es ist egal, ob ein PC per LAN-Kabel und der andere per WLAN im Netz ist, solange beide
am selben Router hängen. (Hat der Router „WLAN-Gäste trennen / Client-Isolation“ an,
kommen die Meldungen nicht an.)

## NixOS-PC

Nichts zu tun. Läuft automatisch, wenn Ironbeam eingeschaltet ist
(Schalter `ironbeamNachbar` in `einstellungen.nix`).

## Windows-PC (einmalig, 2 Minuten)

1. Auf dem NixOS-PC den Ordner `~/nixos-config/windows` auf einen USB-Stick kopieren
   (oder die drei Dateien aus dem Ordner `windows` auf GitHub herunterladen).
2. Am Windows-PC `ironbeam-melder-einrichten.cmd` doppelklicken.
   Warnt Windows („Der Computer wurde geschützt“): **Weitere Informationen → Trotzdem ausführen**.
3. Fragt die Windows-Firewall nach PowerShell: **Privates Netzwerk** erlauben.

Ab dann läuft der Melder bei jeder Windows-Anmeldung unsichtbar mit (keine Admin-Rechte,
kein Fenster). Entfernen: `ironbeam-melder-entfernen.cmd` doppelklicken.

Wenn der Backup-PC später auch NixOS bekommt, ist der Windows-Melder nicht mehr nötig:
dann melden sich beide PCs automatisch gegenseitig.

## Probleme

| Problem | Lösung |
|---|---|
| Keine Meldung, obwohl Ironbeam am Windows-PC offen ist | Am NixOS-PC `journalctl --user -u ironbeam-nachbar` ansehen und Claude schicken. Router: Client-Isolation aus? |
| Meldungen nerven | In `einstellungen.nix` `ironbeamNachbar = false;`, dann `system-apply` |

Trades auf dem Backup-PC aufnehmen (Elgato + OBS): anleitung/19-trade-aufnahme-backup-pc.md.
