# Geschwindigkeit (CachyOS) und Gaming (wie Nobara)

## CachyOS auf dem PC

| Was | Wo einstellen (geraete/<gerät>.nix) |
|---|---|
| CachyOS-Kernel (BORE-Scheduler, Clang-LTO, für moderne CPUs) | `kernel = "cachyos";` |
| Scheduler | `cpuScheduler = "bore";` (Standard), `"lavd"` (Gaming), `"bpfland"` (Desktop) |
| Alle übrigen CachyOS-Einstellungen (Liste unten) | `cachyosOptimierungen = true;` |

**Woher kommt der Kernel?** Aus dem Projekt [nix-cachyos-kernel](https://github.com/xddxdd/nix-cachyos-kernel),
das die offiziellen CachyOS-Patches für NixOS baut. Mit `cachyosZwischenspeicher = true;` werden fertig
gebaute Kernel von dessen Server geladen. Das ist schnell, du vertraust dabei aber dem Betreiber dieses
Servers. Mit `false` baut dein PC den Kernel selbst (ca. 30–60 Min. pro Kernel-Update). Beides ist
gleich schnell im Betrieb.

**Laptop 1:** Absichtlich Langzeit-Kernel ohne Tuning. Beim Handeln zählt Stabilität.
**Laptop 2:** neuester normaler Kernel.

Probleme nach einem Kernel-Update? Beim Start einen älteren Eintrag wählen, dann `system-rollback`.
Oder in `geraete/<gerät>.nix` `kernel = "zen";` setzen.

### Was `cachyosOptimierungen` alles einschaltet

Nachgebaut aus [CachyOS-Settings](https://github.com/CachyOS/CachyOS-Settings), Stand Dezember 2026.
Alles kommt fertig geladen, nichts muss stundenlang gebaut werden.

| Bereich | Was es bringt |
|---|---|
| Prozess-Prioritäten (ananicy-cpp mit CachyOS-Regeln) | Programme im Vordergrund bekommen mehr CPU als Hintergrund-Jobs |
| zram mit zstd, zswap aus, Speicherwerte wie CachyOS | Mehr nutzbarer Arbeitsspeicher, weniger Ruckler |
| Festplatten-Scheduler (NVMe: kyber, SSD: mq-deadline, HDD: bfq) | Flüssig auch bei großem Kopieren |
| Kleiner Schreibpuffer für USB-Sticks und die externe SSD | Fortschrittsbalken stimmt, „Sicher entfernen“ geht sofort |
| ntsync | Windows-Programme (Sierra Chart über Wine 11, Spiele über Proton) laufen flüssiger. Nutzen es von selbst |
| Audio-Echtzeit, Soundkarte ohne Stromsparen, PCI-Wartezeiten | Keine Knackser, kein „Plopp“ beim ersten Ton |
| Split-Lock-Bremse und NMI-Wächter aus, Hardware-Watchdog aus | Weniger Unterbrechungen und Ruckler |
| SATA ohne Stromsparen (nur am Desktop) | Keine kurzen Aussetzer |
| Netzwerk: BBR, fq, TCP Fast Open | Schnellere Verbindungen, weniger Verzögerung |
| Herunterfahren nach höchstens 10 Sekunden, mehr offene Dateien erlaubt | Kein Warten beim Ausschalten, Spiele und Wine stürzen nicht ab |
| Notbremse bei vollem Arbeitsspeicher (systemd-oomd) | Statt Einfrieren wird nur ein Hintergrund-Dienst beendet. Deine Programme sind ausgenommen |
| Kleine Protokolle (50 MB), Absturzberichte nach 3 Tagen weg | Spart Platz |
| Befehl `game-performance` | Startet ein Programm mit Höchstleistung, Standby solange aus. Steam: `game-performance %command%` |

Zusätzlich nur auf dem PC: Energieprofil **„Leistung“** ab dem Start (Lüfter etwas lauter, alles reagiert
sofort; umstellen im Energie-Menü unten rechts) und `nowatchdog`.

### Auf allen Geräten (ohne Risiko)

| Was | Woher | Was es bringt |
|---|---|---|
| Updates und Bauen nur mit übriger Kraft | NixOS-Gemeinschaft | Sierra Chart bleibt flüssig, auch während eines Updates |
| btrfs mit `noatime` und `zstd`-Komprimierung | Fedora, CachyOS | Mehr Platz, weniger Schreiben auf die SSD |
| Nicht auf das Netzwerk warten beim Start | Fedora, Bazzite | Schnellerer Start |
| KDE-Dateisuche nur nach Namen (ohne Wine- und OBS-Ordner) | Bazzite | Kein Rattern im Hintergrund |
| Aktueller CPU-Microcode | alle | Fehlerbehebungen von Intel/AMD |
| /tmp beim Start leeren | alle | Kein Müll über Monate |

Schon vorher drin bzw. bei NixOS Standard: dbus-broker, systemd im Startvorgang, wöchentliches TRIM,
gamemode und gamescope (wie Nobara/Bazzite), zram.

**Bewusst weggelassen:**
- **`mitigations=off`** (Sicherheitsschutz der CPU aus). Kostet Sicherheit beim Online-Banking und Trading.
  Dein i7 der 13. Generation ist von den teuren Lücken (Retbleed, Downfall) ohnehin nicht betroffen,
  also brächte es fast nichts.
- **/tmp im Arbeitsspeicher**: große Updates könnten dann mitten drin abbrechen.
- **System76-Scheduler** (Pop!_OS): macht dasselbe wie ananicy-cpp, beide zusammen stören sich.
- **preload**: Bei einer NVMe-SSD bringt das nichts mehr.
- **Clear-Linux-Optimierungen**: Das sind vor allem neu übersetzte Programme (wie x86-64-v3), also weggelassen.
- **x86-64-v3-Programmpakete** (deine Entscheidung). Hinweis: Der Kernel selbst ist die v3-Variante. Das passt zu deinem i7 der 13. Generation.
- **Mit LTO/PGO optimierte Pakete und noch neuere Treiber aus „Chaotic-Nyx“.** Das Projekt wurde eingestellt,
  sein Zwischenspeicher wird nicht mehr gepflegt. Alles andere müsste dein PC stundenlang selbst bauen.
  Nötig ist es auch nicht: NixOS bringt schon Mesa 26.3.1 (die neueste Version) und Wine 11 mit,
  und Firefox und der CachyOS-Kernel sind bereits optimiert gebaut.
- WLAN-Ländercode und Zeitserver von CachyOS: NixOS macht das schon selbst richtig.

### Plan B, falls der CachyOS-Kernel einmal fehlt

Du musst nichts tun:
- Die Version des CachyOS-Kernels ist in `flake.lock` festgeschrieben. Er verschwindet also nicht einfach.
- Gibt es ihn trotzdem nicht mehr, nimmt das System **automatisch den Zen-Kernel** und zeigt eine gelbe Warnung.
  Statt BORE läuft dann der CachyOS-Scheduler `lavd`, und alle anderen CachyOS-Optimierungen bleiben aktiv.
  So bleiben etwa 90 % des Tempos erhalten.
- Schlägt ein Update wegen CachyOS fehl, sagt dir `system-update` das direkt. Das alte System läuft dann unverändert weiter.

Die Warnung schaltest du dauerhaft ab, indem du in `geraete/<gerät>.nix` Folgendes setzt:
```nix
kernel = "zen";
cpuScheduler = "lavd";
```

## Gaming

Mit `gaming = true;` (PC) ist alles fertig, was Nobara mitbringt:

- **Steam** inkl. **Proton-GE**, Steam Big Picture als eigene Sitzung (Gamescope)
- **Gamemode** (beschleunigt Spiele automatisch), **MangoHud** (FPS-Anzeige) + GOverlay
- **Lutris** (alle Quellen), **Heroic** (Epic, GOG, Amazon), **ProtonPlus** (Proton-Versionen)
- Gamepads: Xbox, PlayStation, Switch, Steam Controller
- 32-Bit-Grafik, Wine, vkBasalt

Die Intel-Grafik im PC ist eine Onboard-Grafik: ältere und kleinere Spiele laufen gut, große
neue Spiele nur mit niedrigen Einstellungen. MangoHud zeigt dir die FPS (Umschalt+F12).

Zelda (Breath of the Wild, Tears of the Kingdom) mit Emulatoren: siehe
[16 – Emulatoren](16-emulatoren.md) (Schalter `spieleEmulatoren`).
