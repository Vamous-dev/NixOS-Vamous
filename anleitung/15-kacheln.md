# Fenster automatisch kacheln (wie COSMIC)

Neue Fenster ordnen sich von selbst nebeneinander an, ohne Überlappen. Ein/aus für alle Geräte:
`fensterKacheln = true;` in `einstellungen.nix` (nur ein Gerät: in `geraete/<gerät>.nix`).

| Desktop | Womit | Geräte |
|---|---|---|
| KDE Plasma | Krohnkite (KWin-Skript) | PC |
| GNOME | Pop Shell (von System76, dem COSMIC-Hersteller) | Laptop 1, Laptop 2, Surface |
| COSMIC | eingebaut | zum Ausprobieren: `desktop = "cosmic";` |

**Bleiben immer frei schwebend:** Sierra Chart, Ironbeam und alle anderen Windows-Programme (Wine),
Steam, Dialoge (Speichern, Passwortabfrage, Einstellungen). Deine Sierra-Chart-Regel
(fester Bildschirm, maximiert) gilt weiter.

## Spickzettel (Super = Windows-Taste)

| Taste | Was | KDE | GNOME | COSMIC |
|---|---|---|---|---|
| **Super + Pfeile** | zum Nachbarfenster springen | ✅ | ✅ | ✅ |
| **Super + Umschalt + Pfeile** | Fenster verschieben / tauschen | ✅ | ✅ | ✅ |
| **Super + G** | dieses Fenster schweben lassen / wieder einkacheln | ✅ | ✅ | ✅ |
| **Super + Y** | Kacheln aus / an | ✅ (alle Fenster schweben) | ✅ | ✅ |
| **Super + O** | Teilung drehen (nebeneinander ↔ untereinander) | ✅ | ✅ | ✅ |
| Größe ändern | Fenster breiter/schmaler | Super + Strg + Pfeile | Super + Enter, dann Umschalt + Pfeile, Enter = fertig | Super + R, dann Pfeile |
| Super + Enter | | Fenster nach vorne (Hauptfenster) | Anpassen-Modus (verschieben/Größe) | – |
| Super + \\ | anderes Layout (Spalten, Vollbild, ...) | nur KDE | – | – |

**Unterschiede, die bleiben:** Die Größe ändert jeder Desktop anders (Zeile „Größe ändern“).
KDE kennt zusätzlich mehrere Layouts (Super + \\). Super + L sperrt überall weiter den Bildschirm.

**KDE ohne Krohnkite:** Super + T öffnet den eingebauten Kachel-Editor von KDE (Zonen selbst zeichnen,
Fenster mit Umschalt hineinziehen). Das funktioniert weiter. Die alten KDE-Tasten Super + Pfeile
(„Fenster an den Rand“) sind durch das automatische Kacheln ersetzt.

## Wenn es stört

- **Kurz:** Super + Y (alles schwebt wieder wie unter Windows), nochmal Super + Y = zurück.
- **Ein Programm nie kacheln:** Fenster anklicken, Super + G.
- **Dauerhaft aus:** `fensterKacheln = false;` → `system-anwenden`.
- KDE sofort ohne Neubau: Systemeinstellungen → Fensterverwaltung → KWin-Skripte → Krohnkite aus.

## COSMIC ausprobieren

COSMIC ist in NixOS 26.11 als stabile Version 1.x enthalten, aber noch jung: weniger Einstellungen als
KDE/GNOME, und manche Helfer dieser Konfiguration (Weltuhren, Nachtlicht-Zeiten, Monitor-Profile,
Tastenkürzel) gibt es dort noch nicht. Erst auf dem **Laptop 2** testen: in `geraete/laptop2.nix`
`desktop = "cosmic";` → `system-anwenden` → neu starten. Zurück: wieder `"gnome"` oder `system-zurueck`.

## Fenster füllen nicht den ganzen Bildschirm (KDE-Kachel-Raster)

Auch wenn das automatische Kacheln aus ist, hat KDE ein eigenes Raster: Fenster mit
**Umschalt gedrückt** ziehen, dann rastet es in ein Feld ein (blaue Fläche).
Ist ein Feld zu klein oder bleibt eine Ecke leer, das Raster ändern:

1. **Meta+T** drücken. Das Raster wird angezeigt.
2. Mit der Maus auf das Feld, das zu klein ist / leer bleibt: kleines **Papierkorb**-Symbol
   entfernt das Feld, der Nachbar wird größer. Trennlinien kann man auch einfach ziehen.
3. **Esc** zum Beenden.

Ein Fenster aus dem Raster lösen: einfach ohne Umschalt wegziehen.

## Meta+G: Fenster fest anordnen (empfohlen)

**Meta+G** drücken: Auf dem Hauptmonitor kommt Brave links in voller Höhe, Spotify rechts oben,
die Konsole rechts unten. Andere Fenster bleiben, wo sie sind. Welche Programme wohin:
`fensterAnordnung` in einstellungen.nix.
