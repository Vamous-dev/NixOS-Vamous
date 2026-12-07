# Windows-Programme und ihre Linux-Gegenstücke

> Die ausführliche Liste deiner Programme steht in [08-programme.md](08-programme.md).

| Unter Windows | Unter NixOS | Schalter in einstellungen.nix |
|---|---|---|
| Sierra Chart | Sierra Chart über Wine | `sierraChart = true;` |
| Edge / Chrome | Firefox, Google Chrome | `browserFirefox`, `browserChrome` |
| Microsoft Office | LibreOffice (öffnet .docx/.xlsx) | `office = true;` |
| OBS Studio | OBS Studio (mit Intel-Hardware-Beschleunigung) | `aufnahme = true;` |
| HandBrake | HandBrake | `aufnahme = true;` |
| Logitech Options+ | Solaar | `logitech = true;` |
| Windows Explorer | Dolphin | immer dabei |
| Notepad / Notepad++ | Kate | immer dabei |
| Snipping Tool | Spectacle (Taste **Druck**) | immer dabei |
| Taschenrechner | KCalc | immer dabei |
| 7-Zip / WinRAR | Ark | immer dabei |
| Microsoft Store | Discover | `appStore = true;` |
| Systemwiederherstellung | `system-rollback` | immer dabei |
| Windows Update | `system-update` | immer dabei |
| VLC | Haruna | `videoPlayer = true;` |
| KeePass | Bitwarden | Passwörter von KeePass in Bitwarden importieren |
| Discord / Spotify | gleiche Programme (Spotify: offizielle App im Dock + grünes Spotify-Menü neben der Uhr) | `discord`, `spotify`, `spotifyMenue` |
| WhatsApp / Telegram | in Ferdium (Reiter) | `ferdium` |
| TeamViewer / AnyDesk | RustDesk | `fernwartung = true;` |
| Outlook | Thunderbird | `weitereProgramme = [ "thunderbird" ];` |
| VS Code | VS Code | `weitereProgramme = [ "vscode" ];` |
| Steam | Steam (mit Proton für Windows-Spiele) | `gaming = true;` |

Programm nicht in der Liste? Auf https://search.nixos.org/packages suchen oder Claude fragen.
