# Hintergrundbilder: Quellen und Lizenzen

Ausgewählt wurden nur Bilder **ohne Namen oder Logo einer anderen Distribution**.
Die Bilder werden beim Bauen direkt von den Original-Quellen geladen (fest auf geprüfte
Versionen gepinnt) und nicht in diesem Repository verteilt.

| Gruppe | Quelle | Lizenz |
|---|---|---|
| „Illustration-36-Tag“ … „Illustration-43-Nacht“ | Fedora Design Team, [fedoradesign/backgrounds](https://github.com/fedoradesign/backgrounds) | CC BY-SA 4.0 – © Fedora Design Team |
| „Abstrakt-…“ (14 Bilder) | CachyOS-Projekt, [CachyOS/cachyos-wallpapers](https://github.com/CachyOS/cachyos-wallpapers) | keine Lizenzangabe im Repository → nur privat nutzen |
| KDE-Bilder | KDE Plasma | LGPL/CC |

Nicht enthalten: Ubuntu- und Arch-Bilder (Ubuntu-Quelle war beim Erstellen nicht erreichbar,
Arch-Bilder tragen fast alle das Logo). CachyOS-Bilder mit Logo, Schriftzug oder Maskottchen
wurden aussortiert.

**Auswählen:** Rechtsklick auf den Desktop → „Hintergrund festlegen“ (KDE) bzw.
Einstellungen → Hintergrund (GNOME).

## Gleiches Bild auf allen Bildschirmen

Alle Bildschirme zeigen immer dasselbe Bild. Es wechselt automatisch alle
`hintergrundDiashowMinuten` Minuten (in `einstellungen.nix`, 0 = nur beim Anmelden).
Sofort ein neues Bild: Startmenü/Terminal → `hintergrund-wechseln`.

## Designs wechseln

Startmenü → **Design wechseln**. Dort wählst du Farbschema, Gesamt-Design, Symbole oder Mauszeiger.
Alles ist installiert, nichts muss heruntergeladen werden. Zurück zum Standard: „Breeze“ (KDE) bzw. „Adwaita“ (GNOME).
Hell/Dunkel wechselt weiterhin automatisch nach Tageszeit (`hellDunkelAutomatisch`).
Effekte schaltest du in `einstellungen.nix` mit `effekte` und `wackelndeFenster`.

## Aussortiert (Dezember 2026)

Auf deinen Wunsch entfernt: alle NixOS-Logo-Bilder (simple, nineish, binary, catppuccin, gear,
mosaic, stripes, dracula, moonscape, waterfall/watersplash), die KDE-Fotos und dunklen Bilder
(Farbige Tassen, Fliegender Konqui, Gefallenes Laub, Grau, Kaltes Plätschern, Zu dunkler Stunde,
Pfad, Abendrot, Einer fällt auf, Berg, Am Wasser) und Illustration 36-Tag, 37-Nacht, 39, 41.
Die Liste steht in `module/hintergrundbilder.nix` (kdeAussortiert) und `module/hintergrundbilder-liste.nix`.
