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

## Live-Chart als Hintergrund (Standard)

Auf jedem Bildschirm füllt ein **Live-BTC-Chart** (TradingView) den Schreibtisch. Er liegt
hinter allen Fenstern wie ein Hintergrund, ist aber bedienbar: anklicken, Mausrad zum Zoomen,
ziehen zum Verschieben, Zeitrahmen und Symbol oben im Chart umstellen. Deine
Schreibtisch-Widgets (Uhren, Wetter, Kalender, Notizen) liegen darüber.

**Hintergrund-Menü**: im Dock ganz rechts das Symbol „Hintergrund“ (Bild mit grüner
Chart-Linie), dasselbe Symbol auch neben der Uhr. Ein Klick klappt das Menü auf:

- „BTC-Chart“: der Live-Chart (Standard)
- „Bilder: alle 30 Min wechseln“: Bilder statt Chart, alle 30 Minuten ein anderes
- „Welche Bilder?“: **Nur dynamische** (folgen der Sonne), **Gemischt** oder **Nur statische**
- „Nächstes Bild“ und „Zufallsbild“: sofort ein anderes Bild

Deine Wahl bleibt nach einem Neustart erhalten. Dasselbe im Terminal:

```bash
wallpaper-mode chart
```

```bash
wallpaper-mode gemischt
```

```bash
wallpaper-mode next
```

```bash
wallpaper-mode random
```

Einstellungen in `einstellungen.nix`: `btcChart` (an/aus), `btcChartSymbol`
(TradingView-Schreibweise, z.B. `"BINANCE:BTCUSDT"`), `btcChartZeitrahmen` (`"15"`, `"60"`, `"D"` …),
`btcChartAdresse` (eine andere Chart-Seite, z.B. `"https://..."`, statt TradingView).

Gut zu wissen: Der Chart ist eine echte Webseite. Je Bildschirm braucht er etwa so viel wie ein
Browser-Tab (Arbeitsspeicher, etwas Grafik), auch wenn Fenster davor liegen. Wer ihn nicht
braucht, schaltet mit dem Knopf auf Bilder um, dann läuft nichts mehr. Desktop-Symbole auf einem
Bildschirm liegen unter dem Chart (die Widgets nicht). TradingView sieht dabei deine IP-Adresse,
wie beim normalen Aufruf im Browser.

## Dynamischer Hintergrund (folgt der Sonne)

Auf dem PC (KDE) ist ein **dynamischer Hintergrund** eingestellt: **alle 30 Minuten ein anderes** von 136
dynamischen Bildern (`dynamischerHintergrund = "Zufall";`). Das Bild folgt dem Sonnenstand in deiner Zeitzone. Morgens hell, mittags kräftig, abends Dämmerung, nachts
dunkel, mit fließenden Übergängen. Alle Bildschirme zeigen dasselbe Bild.
Das kostet praktisch keine Leistung: Das Bild wird nur alle 5 Minuten neu berechnet,
es läuft kein Video und keine Animation.

**Ausprobieren** (sofort, ohne `system-apply`):

```bash
wallpaper-dynamic list
```

```bash
wallpaper-dynamic Lakeside
```

```bash
wallpaper-dynamic Zufall
```

**Dauerhaft festlegen:** in `einstellungen.nix` die Zeile
`dynamischerHintergrund = "Zufall";` durch einen Namen ersetzen (z.B. `"Firewatch2"`),
dann `system-apply`. „Zufall“ wechselt alle `hintergrundDiashowMinuten` Minuten.
`dynamischerHintergrund = "";` schaltet ihn aus, dann gilt wieder die normale Sammlung
mit Wechsel alle `hintergrundDiashowMinuten` Minuten.

Per Rechtsklick → „Hintergrund festlegen“ → Art „Dynamisch“ kannst du ebenfalls wählen
(dann aber pro Bildschirm). Deine Wahl bleibt, bis du `dynamischerHintergrund` änderst.

| Name | Art | Quelle | Rechte |
|---|---|---|---|
| Mojave, BigSur, BigSur-Grafik | Sonnenstand (BigSur-Grafik: Tag/Nacht) | Apple, über [mrsizo/plasma5-wallpapers-dynamic-collection](https://github.com/mrsizo/plasma5-wallpapers-dynamic-collection) | Apple, nur privat |
| Fuji | Sonnenstand | Max Kulakov, gleiche Sammlung | beim Künstler, nur privat |
| Pangong-See | Sonnenstand | Bhumil, gleiche Sammlung | beim Künstler, nur privat |
| Restaurant, Haus | Sonnenstand | Copycatken (dynamicwallpaper.club), gleiche Sammlung | beim Künstler, nur privat |
| Illustration-38/40/42/43 | Tag/Nacht (Wechsel bei Sonnenauf-/-untergang) | Fedora Design Team, aus den Tag- und Nacht-Bildern oben gebaut | CC BY-SA 4.0 |
| Dynamic | Sonnenstand (einfacher Farbverlauf) | im Plugin enthalten | CC BY-SA 4.0 |
| 91 Bilder der großen Sammlung (Firewatch2, Lakeside, Island, Cyberpunk, TokyoStreet, Blues …, Liste in `pakete/dynamische-hintergruende/sammlung.nix`) | Tag/Nacht (2 Bilder) oder mehrere Bilder über den Tag | [saint-13/Linux_Dynamic_Wallpapers](https://github.com/saint-13/Linux_Dynamic_Wallpapers) | bei den Künstlern bzw. Herstellern, nur privat |
| Adwaita, Amber, Fold, Pills, Tubes … (23) | Tag/Nacht | GNOME-Hintergründe, aus NixOS | CC BY-SA |
| Flow, Kay, Nexus, Orionids, Patak, Sub-Arctic, Coast, Waterfall, ScarletTree, Nuvole | Tag/Nacht | KDE Plasma, aus NixOS | LGPL/CC |

Aus der großen Sammlung aussortiert: Bilder mit Maskottchen oder Logos anderer Systeme,
Figuren aus Serien und Bands, fast schwarze Bilder und doppelte. Bilder, die nach einem
System hießen, haben neutrale Namen bekommen (z.B. Island, Blues, Bloom, Lake).
Beim ersten Bauen werden rund 850 MB Bilder geladen und auf höchstens 4K verkleinert
(dauert einmalig einige Minuten). `system-cleanup` löscht die Originale danach.

Das Plugin selbst: [zzag/plasma5-wallpapers-dynamic](https://github.com/zzag/plasma5-wallpapers-dynamic)
(GPL-3.0, von einem KDE-Entwickler), fest auf einen geprüften Stand gepinnt
(`pakete/dynamische-hintergruende/`). Die Bilder werden beim Bauen geladen und nicht in
diesem Repository verteilt. Der Ort für den Sonnenstand kommt aus `zeitzone`
(Europe/Berlin → Berlin), es wird nichts geortet.

## Gleiches Bild auf allen Bildschirmen (Sammlung)

Gilt, wenn `dynamischerHintergrund = "";` ist.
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
