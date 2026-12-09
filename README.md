# Personal NixOS for trader Vamous

**A complete, declarative NixOS setup for a day trader moving from Windows.**
One flake, four machines, zero Nix knowledge needed for daily use.

| | |
|---|---|
| 📈 **Trading first** | Sierra Chart and Ironbeam run under Wine in isolated prefixes, install themselves on first click, and open on a fixed monitor. Open positions are screen-recorded automatically. |
| ⚡ **CachyOS performance** | CachyOS kernel (BORE scheduler, LTO) with automatic fallback, plus the CachyOS-Settings tweaks rebuilt piece by piece (no hours-long x86-64-v3 rebuilds). |
| 🎮 **Nobara-style gaming** | Steam with Proton-GE, Gamescope session, GameMode, MangoHud, Lutris, Heroic, ProtonPlus, ntsync. Emulators Cemu, Ryubing and Eden (`spieleEmulatoren`). |
| 🛟 **Idiot-proof** | Every change is type-checked with plain-language errors before anything is touched. Failed builds leave the running system untouched; every state can be rolled back with one command. |

[![check](../../actions/workflows/pruefung.yml/badge.svg)](../../actions/workflows/pruefung.yml)

**Every command:** [COMMANDS.md](COMMANDS.md) · **Rescue:** [RETTUNG.md](RETTUNG.md) · **History:** [CHANGELOG.md](CHANGELOG.md)

> Configuration files, comments and the user manuals in `anleitung/` are in **German** (the owner's language).
> This README and [COMMANDS.md](COMMANDS.md) are the English overview. All helper commands have English names.

---

## 💻 Machines

Your real machines live in `geraete/<name>.nix` and `hardware/<name>/`. Both folders are
**private** (in `.gitignore`, like `persoenlich.nix`): they stay on your PC and in your ZIP,
never on GitHub. Public templates for new machines:

| Template | For | Desktop | Kernel |
|---|---|---|---|
| [`vorlagen/geraete/pc.nix`](vorlagen/geraete/pc.nix) | Desktop PC, trading + gaming, dual boot | KDE Plasma 6 | CachyOS (BORE) |
| [`vorlagen/geraete/laptop.nix`](vorlagen/geraete/laptop.nix) | Laptop | GNOME | latest |
| [`vorlagen/geraete/tablet.nix`](vorlagen/geraete/tablet.nix) | Surface / touch PC | GNOME | linux-surface |

New machine: copy a template to `geraete/<name>.nix`, then `./einrichten.sh <name>`.

All machines: UEFI, full-disk encryption (LUKS2 with TRIM and a recovery key), neutral host and user names.

## ✏️ How it is personalised

Everything a user may change lives in three files. Everything else is plumbing.

| File | Contents |
|---|---|
| [`einstellungen.nix`](einstellungen.nix) | **All machines.** 100+ on/off switches (apps, privacy, updates), dock order, keyboard shortcuts, autostart, workspaces, window layout, alarms, trading hours, wallpaper rotation |
| `persoenlich.nix` | **Private, git-ignored.** Brave bookmarks (with folders), Brave home page, web apps. Public template: [`persoenlich-beispiel.nix`](persoenlich-beispiel.nix) |
| `geraete/<machine>.nix` (private) | Per machine: desktop (`plasma`/`kde`, `gnome` or `cosmic`, switch with `desktop-switch`), kernel and CPU scheduler, monitors (EDID name, resolution, refresh rate, position, rotation, HDR, VRR), keyboard, hostname |

Builds use `path:` flake references, so the git-ignored `persoenlich.nix` is still used locally.
Without it (e.g. in a fresh clone or in CI) the example file is used.
`system-backup` uploads the version history commit by commit. `persoenlich.nix` is never tracked, and every upload is checked for private data first (see [GitHub and privacy](#-github-and-privacy)).

## 📦 What's inside

### Trading
- **Sierra Chart** and **Ironbeam** under Wine, each in its own prefix. First click in the dock downloads the official Sierra Chart zip (no installer window).
- Sierra Chart autostarts and is pinned maximised to a fixed monitor (KWin rule). `Meta+Esc` minimises everything else.
- **Automatic trade recording:** reads open positions from Sierra Chart's local DTC server (read-only, never sends orders). While a position is open, `gpu-screen-recorder` records the main monitor with sound, without any window or prompt. Files: `Videos/Trades/5.12.26_16:04_Trade-1.mp4`.
- Economic news alarm before high-impact events, "do not disturb" during trading hours, world clocks.
- **Volland** (options analysis, no desktop app) in the dock as a web app with its own window.
- TradingView, NexusFi, ForexFactory, Bloomberg, FinancialJuice as bookmarks or web apps.

### Browsers and communication
- **Brave** as main browser, deliberately with **no enterprise policies**. Bookmarks are seeded as normal bookmarks: missing ones are added, nothing is ever overwritten or re-added after deletion. Password saving is switched off once (Bitwarden handles passwords).
- **Mullvad Browser** and **Tor Browser**.
- **Ferdium** (WhatsApp, Telegram, Matrix, forums in one window), Signal, Threema, Vesktop (Discord), Thunderbird.
- Web apps (own window and icon via Brave): Proton Mail, Volland, X, Loom, Kindle and more. They share the already running Brave (no extra browser engine), and Brave's memory saver puts background tabs and web apps to sleep.
- Slim dock (12 daily apps). Everything else: `Meta` + first letters + Enter.

### Work, notes and learning
- **Wave Terminal** as the main terminal (official AppImage, telemetry off). Search `terminal` or `console` → `terminal-wave` / `console-wave`; KDE Konsole stays as `terminal-original` / `console-original`.
- **Claude** desktop app and Claude Code in the terminal (`Terminal + Claude` opens Konsole with a Claude tab).
- **Work window** (`Meta+A`): one Brave window with tabs for terminal, Claude, notes and X, using a local `ttyd` bound to 127.0.0.1 with a random password and origin check.
- `note`: notes in the terminal with **micro** (VS Code keys, autosave).
- **Obsidian** vault with a converter that turns a claude.ai data export into one note per chat.
- OnlyOffice, VSCodium, Cursor, Calibre, **Foliate** (EPUB reader with translate-on-select).
- **Crow Translate** in the tray, plus `Meta+Y`: translate any selected text (PDF, browser, e-book) to German in a notification.
- Sticky note, trash, calculator and four labeled world clocks (New York, London, Berlin, Panama) on the desktop, plus a **PC anpassen (Claude)** icon: an AI chat that writes small programs in `Dokumente/Mini-Programme`. `Meta+G` arranges browser / Spotify / terminal on the main monitor.

### Security and privacy
- Full-disk encryption with recovery key helper, Proton VPN, Mullvad VPN, IVPN.
- **Bitwarden** as the only password manager (native app, no browser extension).
- Crypto wallets (BitBox, Blockstream Green, Sparrow, Electrum, Feather), sandboxed.
- ClamAV, filesystem snapshots, Vorta backups, weekly health check, optional pentest toolset.

### Desktop and hardware
- KDE Plasma 6 on the PC with fixed 3-monitor layout (recognised by EDID, re-applied on hot-plug), same wallpaper on all screens: a dynamic wallpaper that follows the sun (default), or a curated collection.
- **Spectacle** for screenshots (`Alt+S`) and screen recording (`Meta+Shift+R`).
- Kdenlive, OBS, Haruna, mpv, FreeTube (Flatpak, updated every 3 hours), a **YouTube window** in the dock (own profile separate from Brave, ads blocked; stand-in while FreeTube shows error 403), Spotify: a **Spotify menu** next to the clock plays music without any window (play/pause, next/previous, volume, shuffle, repeat, liked songs, playlists) through a small background player (spotify_player, Premium); the official app stays in the dock.
- **CME Liquidity Tool** right on the desktop as a widget, like the weather and command note (own login, no Brave, quantity preset to 100), plus a **CME** bookmark folder in Brave with the tool and CME's Atlassian docs.
- **Headset** tray app (battery, sidetone, EQ, lights) built on HeadsetControl. Elgato capture, gamepads, printers and scanners without driver hunting.
- Distrobox, Bottles, AppImage support, Flathub with Flatseal.

### Performance (PC)
- CachyOS kernel `bore-lto` from the binary cache of `nix-cachyos-kernel`, falls back to Zen with `scx_lavd` if unavailable.
- From CachyOS-Settings: process priorities, memory and I/O tuning, USB stick write-back, real-time audio, `ntsync`, faster shutdown, OOM protection.
- Safe tweaks for all machines (from CachyOS, Fedora/Bazzite, Nobara): zram, tuned I/O schedulers, SSD TRIM.

### Gaming (Nobara style)
- Steam with **Proton-GE** and a **Gamescope** "Big Picture" session, **GameMode**, **MangoHud**/GOverlay, vkBasalt.
- Lutris, Heroic (Epic, GOG, Amazon), ProtonPlus.

Full list with where each app comes from: [`anleitung/12-programme-uebersicht.md`](anleitung/12-programme-uebersicht.md).

## 🚫 Deliberately NOT included

- **No secrets:** no passwords, e-mail addresses, 2FA codes or keys. Logins happen once inside the apps.
- **No real names:** user and hosts are neutral (`pc`, `laptop1`, `laptop2`, `studio`). Commits carry only the GitHub account name and its private noreply address.
- **No personal notes or Claude memory:** archives, memory exports, `Notizen/` and `Obsidian/` are git-ignored and blocked by the upload check.
- **No hardware IDs:** `hardware/<machine>/` is filled on the machine during setup.
- **No browser policies or forced extensions.**
- **No nagging security tools** (no OpenSnitch). Security must not get in the way of trading.
- **No encrypted DNS** (the VPNs handle that), **no x86-64-v3 userland rebuilds**.
- **No piracy sites** as bookmarks.

## 🧰 Commands

Full list with every command, shortcut and the old German names: **[COMMANDS.md](COMMANDS.md)**.
Old German names (`system-anwenden`, `config-uebernehmen`, ...) still work as aliases.

| Command | What it does |
|---|---|
| `config-update` / `nixos-config-update` | One command for a new version: finds the newest config ZIP in Documents/Downloads, imports it with its history, applies it and uploads to GitHub |
| `system-apply` | Apply changes: asks for the password up front, checks, builds, switches, commits, uploads |
| `system-test` | Build only, show what would change |
| `system-update` | Update all inputs and apply |
| `system-rollback` | Roll back to the previous system |
| `system-discard` | Throw away changes that were not applied yet |
| `system-log` | Version, recent commits, system states, GitHub link |
| `system-health` / `system-cleanup` | Check the PC / free disk space |
| `github-connect URL` | One-time: connect to a GitHub repo and upload the full history |
| `system-backup` | Upload to GitHub now (every change is its own commit) |
| `system-help` | Short overview in the terminal |
| `disk-check` / `disk-recovery-key` | Disk encryption status / create a recovery key |
| `emergency-access` | One-time: set an emergency root password (rescue without USB stick) |
| `rescue-usb-build` | Build your own rescue stick and copy it to the Ventoy stick |
| `sierrachart-start` / `ironbeam-start` | Start the trading apps (they install themselves on first start) |
| `note`, `work-window`, `terminal-claude` | Notes, work window, terminal with Claude tab |

🛟 **Emergency:** login fails, broken update, forgotten disk password: [`RETTUNG.md`](RETTUNG.md) (German, step by step).

## 🛟 Rescue and critical points (read this first)

Step-by-step German guide with every command: **[RETTUNG.md](RETTUNG.md)**.

| Situation | What to do |
|---|---|
| Password rejected at login | Check NumLock / keyboard (eye icon shows what you type). Then `Ctrl+Alt+F2` → log in as `nutzer`. Still no: emergency root login (`emergency-access`), else rescue stick → **Passwort retten** |
| Login screen shows a different user, `/home` got a second folder | User name in `einstellungen.nix` changed. Blocked since 4.43. If it still happens: rescue stick → **Passwort retten** repairs the name and reinstalls (files stay). Older boot entries do **not** help here |
| PC broken after an update | Boot menu → "NixOS – All configurations" → previous entry, then `system-rollback` |
| Disk password forgotten | Recovery key from Bitwarden / paper (`disk-recovery-key`) |
| New machine / reinstall | Rescue stick → Firefox opens this repo → Code → Download ZIP → `anleitung/02-installation.md` |

**Critical rules**
1. Never unzip a new config over `~/nixos-config`. Save it in `Dokumente` and run `config-update`.
2. Never change `benutzername` in `einstellungen.nix` (login name `nutzer`). The build fixes it automatically, but don't rely on it.
3. `persoenlich.nix` is **not** on GitHub. Keep a copy (last ZIP, backup drive).
4. Keep these ready: LUKS recovery key, emergency root password (Bitwarden), Ventoy stick with `NixOS-Rettung.iso` (`rescue-usb-build`).
5. Windows updates may change the boot order. `F10` at power-on always shows the boot menu.
6. Disk full → `system-cleanup`.

## ☁️ GitHub and privacy

- Every change is its own commit with an English message, so the history shows every step.
- Commits are authored by the GitHub account through its private `noreply` address (counts as activity, shows no e-mail).
- `persoenlich.nix` (private bookmarks) is git-ignored and checked again before each upload.
- Before every upload all new commits are scanned for private data: Mega links, forum member numbers, private e-mail addresses, Claude memory exports, archives and notes. A hit stops the upload, nothing is sent.
- Every upload ends with a clear line: uploaded (with link), already up to date, or failed with the reason.

## 🛡️ Why it is hard to break

1. **Validation before every build.** Wrong types, typos and unknown switches stop with a German message that names the line.
2. **All or nothing.** If a build fails, the running system stays as it is.
3. **Time travel.** Every generation stays bootable; `system-rollback` or pick an older entry at boot.
4. **Full log.** Every change is committed with a description (`system-log`) and uploaded to GitHub.
5. **CI.** GitHub Actions evaluates every machine plus edge-case combinations and lints every script.

## 📁 Layout

```
einstellungen.nix        switches for all machines
persoenlich.nix          private bookmarks (git-ignored)
persoenlich-beispiel.nix public template
geraete/*.nix            one file per machine
COMMANDS.md              all commands explained
RETTUNG.md               rescue guide (German)
anleitung/               user manuals (German)
module/                  NixOS modules (one topic each)
werkzeuge/               helper commands (English names) and scripts
zip-import.sh            imports a new config ZIP with its history
pakete/                  own packages (AppImages, tray apps, icons)
hardware/<machine>/      generated on the machine
flake.nix, flake.lock    inputs (nixos-26.11)
CHANGELOG.md             every change
```

## 📚 Guides (German) in short

| Guide | What it covers |
|---|---|
| [01 Prepare Windows](anleitung/01-vorbereitung-windows.md) | BitLocker key, backup, USB stick and BIOS settings before installing |
| [02 Installation](anleitung/02-installation.md) | Installing NixOS next to Windows, disk layout, encryption, `einrichten.sh` |
| [03 Everyday use](anleitung/03-alltag.md) | Changing settings, updates, rollback, notes, GitHub backup |
| [04 New NixOS release](anleitung/04-neue-nixos-version.md) | Moving to the next NixOS version twice a year |
| [05 Troubleshooting](anleitung/05-probleme-loesen.md) | Typical errors and how to fix them |
| [06 Sierra Chart](anleitung/06-sierra-chart.md) | Install, move over from Windows, DTC server for trade recording |
| [07 Windows programs](anleitung/07-windows-programme.md) | Windows programs and their Linux counterparts |
| [08 Programs](anleitung/08-programme.md) | What is installed and why, plus setup tips (browser, Ferdium, Obsidian, Loom ...) |
| [09 Speed and gaming](anleitung/09-geschwindigkeit-und-gaming.md) | CachyOS kernel, schedulers, Steam, Proton-GE, Gamescope |
| [10 Wallpapers](anleitung/10-hintergrundbilder.md) | Dynamic (sun-following) wallpapers, sources and licenses |
| [11 New devices](anleitung/11-neue-geraete.md) | Connecting monitors, mice, keyboards, printers |
| [12 Program overview](anleitung/12-programme-uebersicht.md) | Every app and where it comes from (nixpkgs, Flatpak, AppImage, web) |
| [13 First steps](anleitung/13-erste-schritte.md) | Checklist after the first login (sign-ins, 2FA, sync) |
| [14 Firmware](anleitung/14-firmware.md) | UEFI, Dasharo, Libreboot, Heads and firmware updates |
| [15 Tiling](anleitung/15-kacheln.md) | Automatic window tiling on KDE, GNOME and COSMIC |
| [16 Emulators](anleitung/16-emulatoren.md) | Cemu (Wii U) and Ryubing/Eden (Switch) for Zelda, where your own game files go |
| [17 Kindle](anleitung/17-kindle.md) | Kindle with all books AND your own PDFs (Android app), or PDFs straight from the Kindle via USB |
| [18 Ironbeam on two PCs](anleitung/18-ironbeam-zweiter-pc.md) | Warning when Ironbeam is open on the backup PC too |
| [19 Trade recording on the backup PC](anleitung/19-trade-aufnahme-backup-pc.md) | The backup PC records each trade through the Elgato (OBS), with automatic fallback |
| [22 Install stick for another PC](anleitung/22-installations-stick.md) | `installer-usb-build <device>`: graphical installer alongside Windows, then setup runs by itself (English steps for the friend) |
| [23 Automatic tests](anleitung/23-tests.md) | Security check and simulated users (login, guest, attacker on the network) on GitHub |

## Getting started

1. [Prepare Windows](anleitung/01-vorbereitung-windows.md) (BitLocker key, backup, USB stick, BIOS)
2. [Install NixOS and run `einrichten.sh`](anleitung/02-installation.md)
3. [Set up Sierra Chart](anleitung/06-sierra-chart.md)

To use it yourself: clone, `cp persoenlich-beispiel.nix persoenlich.nix`, adapt `geraete/*.nix` and `einstellungen.nix`.
