# Welches Programm kommt woher?

Es gibt fünf Wege. **Snap gibt es bewusst nicht** (gehört Canonical, langsam, nicht nötig).

| Weg | Was heißt das? | Updates |
|---|---|---|
| **Nativ** (NixOS) | Fest im System, wird mit `system-update` aktualisiert und kann zurückgesetzt werden | `system-update` |
| **Flatpak** | Aus Flathub, in einer Sandbox abgeschottet | automatisch, wöchentlich |
| **Wine** | Windows-Programm in einer eigenen Windows-Umgebung | im Programm selbst |
| **Web-App** | Webseite als eigenes Fenster mit Logo (Brave, ohne Adressleiste) | immer aktuell |
| **Distrobox** | Fertige Debian-/Fedora-/Arch-Box für Programme, die es nur dort gibt | in der Box |
| **AppImage** | Einzelne Datei, verwaltet mit Gear Lever | Gear Lever |

## Trading
| Programm | Weg | Grund |
|---|---|---|
| Sierra Chart | Wine | nur für Windows |
| Ironbeam-App | Wine (eigene Umgebung) | im Dock, installiert sich beim ersten Klick selbst |
| TradingView | Nativ | offizielle Linux-App |
| Volland, ForexFactory, Bloomberg, FinancialJuice, NexusFi | Lesezeichen / Web-App | nur im Browser |

## Browser und Passwörter
| Programm | Weg | Grund |
|---|---|---|
| Brave, Mullvad Browser, Tor Browser | Nativ | |
| Bitwarden | Nativ | dieselbe App von Stufe 1 an, nur einmal anmelden |

## Kommunikation
| Programm | Weg | Grund |
|---|---|---|
| Signal, Ferdium (WhatsApp, Telegram), Vesktop, Thunderbird, Element (Matrix), Proton Mail | Nativ | |
| Threema | Nativ | dieselbe App von Stufe 1 an |
| CME Liquidity Tool | Schreibtisch-Widget | Webseite von CME direkt auf dem Schreibtisch (eigenes Login, kein Brave), Menge voreingestellt auf 100. GNOME: kleines Fenster über Symbol oben rechts. Dazu Brave-Ordner „CME“ |
| Spotify | Nativ | Spotify-Menü neben der Uhr spielt ohne Fenster (spotify_player im Hintergrund, Premium, einmal `spotify-login`). Offizielle App im Dock, „Spotify Mini“ (Brave) im Startmenü |
| Gmail, X, Lichess, Audible, OneNote, Lumo, Loom, Kindle | Web-App | keine Linux-App |
| Proton VPN, Mullvad VPN, IVPN | Nativ | |

## Arbeit und KI
| Programm | Weg | Grund |
|---|---|---|
| Cursor, VSCodium, OnlyOffice, Obsidian, Calibre, Planify, Solanum, Espanso | Nativ | |
| Claude Desktop | Nativ (offizielles Paket von Anthropic) | wird mit `claude-desktop-install` geladen und jeden Montag aktualisiert |
| Claude Code, Handy (Diktieren) | Nativ | |
| Perplexity, Z.ai, DeepL | Start-Tabs in Brave | Webseiten |

## Medien und Bilder
| Programm | Weg |
|---|---|
| OBS, Spectacle, Kdenlive, HandBrake, Haruna, mpv | Nativ |
| FreeTube | Flatpak | täglich aktuell, damit es zu YouTube passt |
| GIMP, Krita, Pinta, Inkscape, darktable, RawTherapee, Scribus | Nativ |
| StreamController (Stream Deck) | Nativ |

## Krypto
| Programm | Weg | Grund |
|---|---|---|
| BitBoxApp, Sparrow, Feather, Electrum | Nativ | Electrum zusätzlich abgeschottet (Firejail) |
| Blockstream Green | Nativ | offizielles Programm von Blockstream |

## Dateien, Sicherheit, System
| Programm | Weg |
|---|---|
| Syncthing, Nextcloud, qBittorrent, Vorta, btrfs-assistant | Nativ |
| Icedrive | AppImage (Gear Lever) |
| VeraCrypt, ClamAV, BleachBit, Metadata Cleaner, Portmaster (optional) | Nativ |
| Sicherheits-Werkzeuge (Nmap, Wireshark, Burp, Metasploit ...) | Nativ |
| Bottles, Distrobox + BoxBuddy, Gear Lever, Steam, Lutris, Heroic | Nativ |
| Flatseal (Rechte der Flatpaks) | Flatpak |

Eigene Programme dazu: Name in `weitereProgramme` (nativ) oder `flatpakProgramme` (Flatpak) in `einstellungen.nix`.
