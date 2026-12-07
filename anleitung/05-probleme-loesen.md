# Probleme lösen

## Allgemeine Regel

1. **Nichts kaputtmachen kann man mit `system-apply`.** Schlägt es fehl, läuft das alte System weiter.
2. Ist etwas nach einer Änderung komisch: `system-rollback`.
3. Startet der PC nicht richtig: beim Hochfahren im Menü einen **älteren Eintrag** wählen.

## Häufige Meldungen

| Meldung | Bedeutung | Lösung |
|---|---|---|
| `❌ Schreibfehler in einstellungen.nix` | Semikolon, Anführungszeichen oder Klammer fehlt | Zeilennummer steht dabei. Prüfen: endet die Zeile mit `;`? Text in `"…"`? |
| `undefined variable 'ja'` | `ja`/`nein` statt `true`/`false` | `true` oder `false` schreiben |
| `❌ Diese Programme … gibt es nicht` | Programmname falsch | Auf https://search.nixos.org/packages den genauen Namen suchen |
| `❌ grafikkarte = … kenne ich nicht` | Tippfehler | genau `"intel"`, `"amd"` oder `"nvidia"` |
| `Die Ersteinrichtung fehlt noch` | `einrichten.sh` lief noch nicht | `cd ~/nixos-config && nix-shell -p git --run ./einrichten.sh` |
| `No space left on device` | Festplatte voll | `system-cleanup` |
| `unable to download` | kein Internet | WLAN/LAN prüfen, später nochmal |

## Hardware

| Problem | Lösung |
|---|---|
| USB-Stick startet nicht | BIOS (F2): Secure Boot **aus**, im Boot-Menü (F10) den **UEFI**-Eintrag nehmen |
| `Der PC wurde nicht im UEFI-Modus gestartet` | Neu installieren, dabei im Boot-Menü den UEFI-Eintrag des Sticks wählen. Ausnahme Libreboot/Heads: anleitung/14-firmware.md |
| Windows fehlt im Startmenü | Normal bei Windows auf anderer Festplatte: im BIOS-Bootmenü (F10) „Windows Boot Manager“ wählen. Oder Claude fragen, das lässt sich einbauen. |
| Uhr unter Windows falsch | Kommt durch Dual-Boot; `windowsDualBoot = true;` muss gesetzt sein |
| Ein Monitor bleibt schwarz | Systemeinstellungen → Anzeige. Kabel/Port tauschen. Intel-Grafik schafft max. 4 Monitore |
| PC wird sehr heiß / Lüfter laut | `intelKuehlung = true;` lassen. Energieprofil (Akku-/Blitzsymbol in der Taskleiste) auf „Ausgewogen“. Temperatur: `sensors` in der Konsole |
| Logitech-Tastatur geht nicht | Programm **Solaar** öffnen → koppeln |
| Kein Ton | Lautsprechersymbol unten rechts → richtiges Ausgabegerät wählen |

## Festplatten-Passwort vergessen

Beim Start statt des Passworts den **Notfallschlüssel** eingeben (`disk-recovery-key`).
Ohne beides sind die Daten verloren – das ist der Sinn der Verschlüsselung.

## Programm-Firewall nervt / blockiert etwas

Portmaster (nur wenn eingeschaltet): in seiner Oberfläche das Programm erlauben.
Ganz ausschalten: `programmFirewall = "aus";` → `system-apply` (das ist der Standard).

## Sierra Chart

Siehe [06-sierra-chart.md](06-sierra-chart.md#probleme).

## Wo stehen die Details?

- Letzter Lauf: `~/.local/state/nixos-config/letzter-lauf.log`
- Alle Aktionen: `~/.local/state/nixos-config/protokoll.log`
- Einrichtung: `~/.local/state/nixos-config/einrichtung.log`

Diese Dateien kannst du Claude schicken. Dann ist das Problem meist schnell gefunden.

## Fehler mit „cachyos“ beim Update / Warnung „CachyOS-Kernel nicht gefunden“

Das Projekt hinter dem CachyOS-Kernel ist von Freiwilligen gemacht und kann ausfallen. Dein System läuft weiter:

1. Öffne `geraete/<gerät>.nix` (Befehl `system-settings`).
2. Ändere `kernel = "cachyos";` in `kernel = "zen";` und `cpuScheduler = "bore";` in `cpuScheduler = "lavd";`.
3. Speichern und dann `system-apply`.

Der Zen-Kernel kommt direkt von NixOS und ist fast genauso schnell. Zurückwechseln geht später genauso.

## Hotel-/Flughafen-WLAN: Anmeldeseite erscheint nicht

Im Browser `http://neverssl.com` aufrufen, dann erscheint sie. Vorher das VPN trennen.

## Monitor-Probleme (PC)

| Problem | Lösung |
|---|---|
| Hauptmonitor flackert in der Helligkeit | Adaptive Sync ist dafür schon aus (`vrr = "never"` in `geraete/<gerät>.nix`) |
| Hauptmonitor schaltet sich ständig aus und an | Sollte seit Plasma 6.4 behoben sein. Falls doch: Notlösung `POWERDEVIL_NO_DDCUTIL=1` (Hilfe holen) |
| Seitenmonitor-Farben zu knallig | Im Menü des Monitors den **sRGB-Modus** wählen |
| Sierra-Chart-Charts leer | OpenGL in Sierra Chart ausschalten (siehe anleitung/06) |
| Monitore falsch angeordnet | Abmelden und wieder anmelden. Die Anordnung wird bei jeder Anmeldung neu gesetzt |

## Fenster „KDE-Passwortspeicher“ (KWallet) fragt nach einem Passwort

Gib dein **Anmelde-Passwort** ein (das vom Login-Bildschirm). Der Passwortspeicher öffnet sich
danach bei jeder Anmeldung von selbst.

## FreeTube spielt nichts mehr ab

YouTube ändert öfter etwas. FreeTube aktualisiert sich zwar täglich selbst, aber im Notfall sofort:
Terminal → `freetube-repair`. Das holt die neueste Version und startet FreeTube neu.
Hilft das nicht: in FreeTube Einstellungen → Allgemein → „Bevorzugte API“ auf **Invidious** stellen.

**Fehler „[BAD_HTTP_STATUS: 403]“ (seit Mitte November 2026):** Das liegt nicht an deinem PC und
meist auch nicht am VPN. YouTube hat seine Wiedergabe umgebaut, FreeTube bricht dadurch bei vielen
Videos ab, und auch die Invidious-Server sind gerade oft gesperrt. Einen Fix gibt es noch nicht.
FreeTube holt sich alle 3 Stunden die neueste Version und läuft wieder, sobald der Fix da ist.
Bis dahin: **YouTube im Dock** (an FreeTubes Platz). Das ist ein eigenes Fenster mit eigenem Profil,
getrennt von Brave (kein Brave-Verlauf), die Werbung blockt Brave Shields. Einmal bei YouTube
anmelden, dann bleibt der Login. Einzelnes Video ohne Fenster: `video <YouTube-Link>`.
