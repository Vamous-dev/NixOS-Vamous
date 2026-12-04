# 🐧 NixOS-Konfiguration – idiotensicher, für mehrere Geräte

Ein komplettes NixOS für den Umstieg von Windows. **Programmieren musst du nicht:**
Alles Einstellbare sind Schalter (`true`/`false`) und Listen in zwei Dateien.

| Datei | Gilt für |
|---|---|
| [`einstellungen.nix`](einstellungen.nix) | **alle** Geräte: Programme, Sprache, Datenschutz |
| [`persoenlich.nix`](persoenlich.nix) | Lesezeichen und Brave-Startseiten |
| [`geraete/nuc.nix`](geraete/nuc.nix) | Intel NUC 13 – KDE Plasma, CachyOS-Kernel + Tuning, Gaming, Sierra Chart |
| [`geraete/nitropad.nix`](geraete/nitropad.nix) | NitroPad NS51 – GNOME, Trading, **Stabilität vor Tempo** |
| [`geraete/latitude.nix`](geraete/latitude.nix) | Dell Latitude 5490 – GNOME, Alltag |
| [`geraete/surface.nix`](geraete/surface.nix) | Microsoft Surface Studio – GNOME, Touch-Treiber wie Nobara |

![Prüfung](../../actions/workflows/pruefung.yml/badge.svg)

## 🚀 Umstieg

| | Anleitung | Dauer |
|---|---|---|
| 1 | [Vorbereitung unter Windows](anleitung/01-vorbereitung-windows.md) (BitLocker-Schlüssel!, Sicherung, USB-Stick, BIOS) | ~1 h |
| 2 | [NixOS installieren & einrichten](anleitung/02-installation.md) (mit Festplattenverschlüsselung) | ~1 h |
| 3 | [Sierra Chart einrichten](anleitung/06-sierra-chart.md) | ~20 min |

Danach: [Alltag](anleitung/03-alltag.md) · [Deine Programme](anleitung/08-programme.md) ·
[CachyOS & Gaming](anleitung/09-geschwindigkeit-und-gaming.md) · [Neue Geräte anschließen](anleitung/11-neue-geraete.md) ·
[Probleme lösen](anleitung/05-probleme-loesen.md) · [Welches Programm kommt woher?](anleitung/12-programme-uebersicht.md) · [Erste Schritte](anleitung/13-erste-schritte.md) · [Firmware (Dasharo, Libreboot, Heads)](anleitung/14-firmware.md) · [Fenster kacheln](anleitung/15-kacheln.md)

## 🧰 Deine Befehle (auch im Startmenü unter „NixOS: …“)

| Befehl | Was er macht |
|---|---|
| `system-einstellungen` | Einstellungen öffnen |
| `system-anwenden` | Änderungen übernehmen (prüft vorher, protokolliert, sichert) |
| `system-update` | Updates installieren |
| `system-zurueck` | Letzte Änderung rückgängig |
| `system-protokoll` | Was wurde wann geändert? |
| `festplatte-notfallschluessel` | Wiederherstellungsschlüssel für die Verschlüsselung |
| `sprache-umschalten en` / `de` | Englisch / Deutsch (auch per Klick im Startmenü) |
| `system-hilfe` | Alle Befehle |

## 🛡️ Warum das idiotensicher ist

1. **Prüfung vor jeder Änderung** – Tippfehler, falsche Werte und unbekannte Programme werden
   mit deutscher Meldung abgefangen, bevor am System etwas passiert.
2. **Alles oder nichts** – schlägt etwas fehl, läuft das alte System unverändert weiter.
3. **Zeitreise** – jeder Systemstand bleibt erhalten (`system-zurueck` oder beim Start auswählen).
   Deine Dateien sichern zusätzlich Schnappschüsse und Vorta.
4. **Lückenloses Protokoll** – jede Änderung mit Datum in Git, Logdatei und auf GitHub.
5. **Automatischer Test auf GitHub** – alle drei Geräte plus Extrem-Kombinationen und alle Skripte.
6. **Datenschutz** – kein echter Name im System (Benutzer `nutzer`, Rechner `pc`/`laptop1`/`laptop2`),
   verschlüsselte Festplatte, drei VPNs, Programm-Firewall (wählbar).

## 📁 Was liegt wo?

```
einstellungen.nix      ← DEINE Datei für alle Geräte
persoenlich.nix        ← DEINE Lesezeichen
geraete/*.nix          ← DEINE Dateien pro Gerät
einrichten.sh          ← einmalig nach der Installation ausführen
anleitung/             ← alle Anleitungen
hardware/<gerät>/      ← wird bei der Einrichtung automatisch befüllt
module/, werkzeuge/    ← die Technik (nicht anfassen)
flake.nix, flake.lock  ← Versionen (nicht anfassen)
CHANGELOG.md           ← größere Änderungen
```

## 🔒 Niemals ins Repository

Passwörter, E-Mail-Adressen, 2FA-Codes, Wiederherstellungsschlüssel. Die gehören in Bitwarden.
Logins (YouTube, X, Ironbeam ...) machst du einmal im Browser.

## Bevor das Repository öffentlich wird

In `persoenlich.nix` stehen die Mega-Links „Books“ und „Videos“ (Ordner Learning-Resources).
Der Teil nach `#` ist der Schlüssel: Wer den Link sieht, kann die Bücher öffnen.
Vor dem Veröffentlichen diese Zeilen löschen (sie bleibt sonst auch in alten Commits sichtbar).
