# 16 – Zelda mit Emulatoren (Breath of the Wild, Tears of the Kingdom)

Mit `spieleEmulatoren = true;` (in `geraete/<gerät>.nix`, auf dem PC schon an) sind drei
Emulatoren installiert. Du findest sie im Startmenü unter **Spiele**.

| Programm | Konsole | Wofür |
|---|---|---|
| **Cemu** | Wii U | **Breath of the Wild** (Wii-U-Fassung). Läuft am besten von allen. |
| **Ryubing** | Switch | **Tears of the Kingdom** (und die Switch-Fassung von BotW). Sehr stabil. |
| **Eden** | Switch | Alternative zu Ryubing. Oft etwas schneller auf schwacher Grafik. |

## Wichtig: nur eigene Spiele

Die Emulatoren sind legal. **Spiele, Schlüssel (`prod.keys`) und Firmware sind nicht
dabei** und dürfen nicht aus dem Internet geladen werden. Du liest sie aus **deiner
eigenen Konsole** und **deinen eigenen Spielen** aus:

- Wii U: Anleitung der Cemu-Macher → https://cemu.cfw.guide/installing-games
- Switch: Anleitung im Ryubing-Handbuch (Schlüssel und Firmware von der eigenen Switch)

Rechtlicher Hinweis: In Deutschland ist das Umgehen eines Kopierschutzes (§ 95a UrhG)
auch für Privatkopien eigentlich nicht erlaubt. Das Auslesen eigener Spiele ist deshalb
eine Grauzone, für die du selbst verantwortlich bist.

## Wohin kommen die Dateien?

Die Ordner sind schon angelegt:

| Was | Ordner |
|---|---|
| Wii-U-Spiele (BotW, Update, DLC) | `~/Spiele/Wii-U` |
| Switch-Spiele (`.nsp` / `.xci`, Updates, DLC) | `~/Spiele/Switch` |

### Cemu (Breath of the Wild)

1. Cemu öffnen. Beim ersten Start fragt ein Assistent nach dem Spieleordner:
   `~/Spiele/Wii-U` wählen (später: **Optionen → Allgemeine Einstellungen → Spielpfade**).
2. Update und DLC von BotW installieren: **Datei → Spiel, Update oder DLC installieren**.
3. **Optionen → Grafikpakete → Neueste Community-Grafikpakete herunterladen**
   (das sind Einstellungen/Mods, keine Spieldateien). Für BotW einschalten:
   Auflösung **1280x720** und **FPS++**.

### Ryubing (Tears of the Kingdom)

1. Ryubing öffnen → **Datei → Ryujinx-Ordner öffnen** → in den Ordner `system` die
   eigene `prod.keys` legen. Ryubing neu starten.
2. **Werkzeuge → Firmware installieren** → die eigene Firmware (Ordner oder ZIP) wählen.
3. **Optionen → Einstellungen → Allgemein → Spieleverzeichnisse** → `~/Spiele/Switch` hinzufügen.
4. Rechtsklick auf das Spiel → **Updates verwalten** bzw. **DLC verwalten**.

### Eden (falls Ryubing zu langsam ist)

1. Eden öffnen → **Datei → Eden-Ordner öffnen** → in den Ordner `keys` die eigene
   `prod.keys` legen. Eden neu starten.
2. **Werkzeuge → Firmware installieren** → eigene Firmware wählen.
3. Doppelklick auf „Spieleordner hinzufügen“ → `~/Spiele/Switch`.

## Was der PC schafft (ehrlich)

Der PC hat eine **Intel Intel-Grafik** (Onboard-Grafik). Das reicht für:

- **Breath of the Wild (Cemu):** gut spielbar mit 720p und um die 30 FPS.
  Die ersten Minuten ruckelt es, bis die Shader einmal gebaut sind. Danach flüssiger.
- **Tears of the Kingdom (Ryubing/Eden):** startet und ist spielbar, aber nur mit
  **niedriger Auflösung (0,75x oder 1x)** und meist **20–30 FPS**, in großen Gebieten
  und Kämpfen auch weniger. Für ein wirklich flüssiges TotK bräuchte es eine echte Grafikkarte.

Tipps für mehr Tempo:

- Grafik-Schnittstelle **Vulkan** wählen (in allen drei Emulatoren).
- Netzteil am PC, nichts anderes nebenher (Brave mit vielen Tabs kostet Leistung).
- FPS anzeigen: Emulator aus dem Terminal mit `mangohud` starten, z. B.

```
mangohud cemu
```

## Ausschalten

In `geraete/<gerät>.nix` `spieleEmulatoren = false;` setzen und danach:

```
system-apply
```

Deine Spiele und Spielstände in `~/Spiele` und in den Emulator-Ordnern bleiben dabei erhalten.
