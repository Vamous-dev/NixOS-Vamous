# Geschwindigkeit (CachyOS) und Gaming (wie Nobara)

## CachyOS auf dem PC

| Was | Wo einstellen (geraete/pc.nix) |
|---|---|
| CachyOS-Kernel (BORE-Scheduler, Clang-LTO, für moderne CPUs) | `kernel = "cachyos";` |
| Scheduler | `cpuScheduler = "bore";` (Standard), `"lavd"` (Gaming), `"bpfland"` (Desktop) |
| Weitere CachyOS-Optimierungen: ananicy-cpp mit CachyOS-Regeln, zram mit zstd, Speicher- und Netzwerk-Tuning (BBR), Festplatten-Scheduler, schnelleres Herunterfahren | `cachyosOptimierungen = true;` |

**Woher kommt der Kernel?** Aus dem Projekt [nix-cachyos-kernel](https://github.com/xddxdd/nix-cachyos-kernel),
das die offiziellen CachyOS-Patches für NixOS baut. Mit `cachyosZwischenspeicher = true;` werden fertig
gebaute Kernel von dessen Server geladen. Das ist schnell, du vertraust dabei aber dem Betreiber dieses
Servers. Mit `false` baut dein PC den Kernel selbst (ca. 30–60 Min. pro Kernel-Update). Beides ist
gleich schnell im Betrieb.

**Laptop 1:** Absichtlich Langzeit-Kernel ohne Tuning. Beim Handeln zählt Stabilität.
**Laptop 2:** neuester normaler Kernel.

Probleme nach einem Kernel-Update? Beim Start einen älteren Eintrag wählen, dann `system-zurueck`.
Oder in `geraete/pc.nix` `kernel = "zen";` setzen.

### Plan B, falls der CachyOS-Kernel einmal fehlt

Du musst nichts tun:
- Die Version des CachyOS-Kernels ist in `flake.lock` festgeschrieben. Er verschwindet also nicht einfach.
- Gibt es ihn trotzdem nicht mehr, nimmt das System **automatisch den Zen-Kernel** und zeigt eine gelbe Warnung.
  Statt BORE läuft dann der CachyOS-Scheduler `lavd`, und alle anderen CachyOS-Optimierungen bleiben aktiv.
  So bleiben etwa 90 % des Tempos erhalten.
- Schlägt ein Update wegen CachyOS fehl, sagt dir `system-update` das direkt. Das alte System läuft dann unverändert weiter.

Die Warnung schaltest du dauerhaft ab, indem du in `geraete/pc.nix` Folgendes setzt:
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
