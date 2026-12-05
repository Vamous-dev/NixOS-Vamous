# Personal NixOS for trader Vamous

**A complete, declarative NixOS setup for a day trader moving from Windows.**
One flake, four machines, zero Nix knowledge needed for daily use.

| | |
|---|---|
| 📈 **Trading first** | Sierra Chart and Ironbeam run under Wine in isolated prefixes, install themselves on first click, and open on a fixed monitor. Open positions are screen-recorded automatically. |
| ⚡ **CachyOS performance** | CachyOS kernel (BORE scheduler, LTO) with automatic fallback, plus the CachyOS-Settings tweaks rebuilt piece by piece (no hours-long x86-64-v3 rebuilds). |
| 🎮 **Nobara-style gaming** | Steam with Proton-GE, Gamescope session, GameMode, MangoHud, Lutris, Heroic, ProtonPlus, ntsync. |
| 🛟 **Idiot-proof** | Every change is type-checked with plain-language errors before anything is touched. Failed builds leave the running system untouched; every state can be rolled back with one command. |

![check](../../actions/workflows/pruefung.yml/badge.svg)

> Configuration files, comments and the user manuals in `anleitung/` are in **German** (the owner's language).
> This README is the English overview.

---

## 💻 Machines

| File | Hardware | Desktop | Kernel | Role |
|---|---|---|---|---|
| [`geraete/nuc.nix`](geraete/nuc.nix) | Intel NUC 13 (i7), 3 monitors, dual boot with Windows | KDE Plasma 6 | CachyOS (BORE) | Main trading + gaming PC |
| [`geraete/nitropad.nix`](geraete/nitropad.nix) | NitroPad NS51 (Dasharo coreboot) | GNOME | LTS | Mobile trading, stability over speed |
| [`geraete/latitude.nix`](geraete/latitude.nix) | Dell Latitude 5490 | GNOME | latest | Everyday laptop |
| [`geraete/surface.nix`](geraete/surface.nix) | Microsoft Surface Studio | GNOME | linux-surface | Touch and pen |

All machines: UEFI, full-disk encryption (LUKS2 with TRIM and a recovery key), neutral host and user names.

## ✏️ How it is personalised

Everything a user may change lives in three files. Everything else is plumbing.

| File | Contents |
|---|---|
| [`einstellungen.nix`](einstellungen.nix) | **All machines.** 100+ on/off switches (apps, privacy, updates), dock order, keyboard shortcuts, autostart, workspaces, window layout, alarms, trading hours, wallpaper rotation |
| `persoenlich.nix` | **Private, git-ignored.** Brave bookmarks (with folders), Brave home page, web apps. Public template: [`persoenlich-beispiel.nix`](persoenlich-beispiel.nix) |
| [`geraete/<machine>.nix`](geraete/) | Per machine: desktop, kernel and CPU scheduler, monitors (EDID name, resolution, refresh rate, position, rotation, HDR, VRR), keyboard, hostname |

Builds use `path:` flake references, so the git-ignored `persoenlich.nix` is still used locally.
Without it (e.g. in a fresh clone or in CI) the example file is used.
`system-sichern` only ever uploads a snapshot of tracked files, never local history.

## 📦 What's inside

### Trading
- **Sierra Chart** and **Ironbeam** under Wine, each in its own prefix. First click in the dock downloads the official installer.
- Sierra Chart autostarts and is pinned maximised to a fixed monitor (KWin rule). `Meta+Esc` minimises everything else.
- **Automatic trade recording:** reads open positions from Sierra Chart's local DTC server (read-only, never sends orders). While a position is open, `gpu-screen-recorder` records the main monitor with sound, without any window or prompt. Files: `Videos/Trades/5.12.26_16:04_Trade-1.mp4`.
- Economic news alarm before high-impact events, "do not disturb" during trading hours, world clocks.
- TradingView, NexusFi, Volland, ForexFactory, Bloomberg, FinancialJuice as bookmarks or web apps.

### Browsers and communication
- **Brave** as main browser, deliberately with **no enterprise policies**. Bookmarks are seeded as normal bookmarks: missing ones are added, nothing is ever overwritten or re-added after deletion. Password saving is switched off once (Bitwarden handles passwords).
- **Mullvad Browser** and **Tor Browser**.
- **Ferdium** (WhatsApp, Telegram, Matrix, forums in one window), Signal, Threema, Vesktop (Discord), Thunderbird.
- Web apps (own window and icon via Brave): Proton Mail, X, Loom, Kindle and more. They share the already running Brave (no extra browser engine), and Brave's memory saver puts background tabs and web apps to sleep.
- Slim dock (11 daily apps). Everything else: `Meta` + first letters + Enter.

### Work, notes and learning
- **Claude** desktop app and Claude Code in the terminal. Terminal opens with a second Claude tab.
- **Work window** (`Meta+A`): one Brave window with tabs for terminal, Claude, notes and X, using a local `ttyd` bound to 127.0.0.1 with a random password and origin check.
- `notiz`: notes in the terminal with **micro** (VS Code keys, autosave).
- **Obsidian** vault with a converter that turns a claude.ai data export into one note per chat.
- OnlyOffice, VSCodium, Cursor, Calibre, **Foliate** (EPUB reader with translate-on-select).
- **Crow Translate** in the tray, plus `Meta+Y`: translate any selected text (PDF, browser, e-book) to German in a notification.
- Sticky note, trash and calculator widgets on the desktop. `Meta+G` arranges browser / Spotify / terminal on the main monitor.

### Security and privacy
- Full-disk encryption with recovery key helper, Proton VPN, Mullvad VPN, IVPN.
- **Bitwarden** as the only password manager (native app, no browser extension).
- Crypto wallets (BitBox, Blockstream Green, Sparrow, Electrum, Feather), sandboxed.
- ClamAV, filesystem snapshots, Vorta backups, weekly health check, optional pentest toolset.

### Desktop and hardware
- KDE Plasma 6 on the NUC with fixed 3-monitor layout (recognised by EDID, re-applied on hot-plug), same wallpaper on all screens from a curated collection.
- **Spectacle** for screenshots (`Alt+S`) and screen recording (`Meta+Shift+R`).
- Kdenlive, OBS, VLC, mpv, FreeTube (Flatpak, updated daily), Spotify.
- **Astro A50** tray app (battery, sidetone, EQ, lights) built on HeadsetControl. Elgato capture, gamepads, printers and scanners without driver hunting.
- Distrobox, Bottles, AppImage support, Flathub with Flatseal.

### Performance (NUC)
- CachyOS kernel `bore-lto` from the binary cache of `nix-cachyos-kernel`, falls back to Zen with `scx_lavd` if unavailable.
- From CachyOS-Settings: process priorities, memory and I/O tuning, USB stick write-back, real-time audio, `ntsync`, faster shutdown, OOM protection.
- Safe tweaks for all machines (from CachyOS, Fedora/Bazzite, Nobara): zram, tuned I/O schedulers, SSD TRIM.

### Gaming (Nobara style)
- Steam with **Proton-GE** and a **Gamescope** "Big Picture" session, **GameMode**, **MangoHud**/GOverlay, vkBasalt.
- Lutris, Heroic (Epic, GOG, Amazon), ProtonPlus.

Full list with where each app comes from: [`anleitung/12-programme-uebersicht.md`](anleitung/12-programme-uebersicht.md).

## 🚫 Deliberately NOT included

- **No secrets:** no passwords, e-mail addresses, 2FA codes or keys. Logins happen once inside the apps.
- **No real names:** user and hosts are neutral (`pc`, `laptop1`, `laptop2`, `studio`), commit author is `nixos`.
- **No hardware IDs:** `hardware/<machine>/` is filled on the machine during setup.
- **No browser policies or forced extensions.**
- **No nagging security tools** (no OpenSnitch). Security must not get in the way of trading.
- **No encrypted DNS** (the VPNs handle that), **no x86-64-v3 userland rebuilds**.
- **No piracy sites** as bookmarks.

## 🧰 Commands

All commands with explanations: [`BEFEHLE.txt`](BEFEHLE.txt) (German).

| Command | What it does |
|---|---|
| `config-uebernehmen` | Take over the newest `nixos-config.zip` from `Dokumente/NixOS-Configs` and apply it |
| `system-anwenden` | Apply changes: asks for the password up front, checks, builds, switches, logs, backs up |
| `system-testen` | Build only, show what would change |
| `system-update` | Update all inputs and apply |
| `system-zurueck` | Roll back to the previous system |
| `github-verbinden URL` | One-time: connect to a GitHub repo and upload |
| `system-sichern` | Upload a snapshot to GitHub (tracked files only) |
| `system-hilfe` | Short overview |
| `notfall-zugang` | One-time: set an emergency root password (rescue without USB stick) |
| `rettungsstick-bauen` | Build your own rescue stick (German keyboard, Firefox opens RETTUNG.md, "Passwort retten" button) and copy it to the Ventoy stick |

🛟 **Emergency:** login fails, broken update, forgotten disk password: [`RETTUNG.md`](RETTUNG.md) (German, step by step).

## 🛟 Rescue and critical points (read this first)

Step-by-step German guide with every command: **[RETTUNG.md](RETTUNG.md)**.

| Situation | What to do |
|---|---|
| Password rejected at login | Check NumLock / keyboard (eye icon shows what you type). Then `Ctrl+Alt+F2` → log in as `puter`. Still no: emergency root login (`notfall-zugang`), else rescue stick → **Passwort retten** |
| Login screen shows a different user, `/home` got a second folder | User name in `einstellungen.nix` changed. Blocked since 4.43. If it still happens: rescue stick → **Passwort retten** repairs the name and reinstalls (files stay). Older boot entries do **not** help here |
| PC broken after an update | Boot menu → "NixOS – All configurations" → previous entry, then `system-zurueck` |
| Disk password forgotten | Recovery key from Bitwarden / paper (`festplatte-notfallschluessel`) |
| New machine / reinstall | Rescue stick → Firefox opens this repo → Code → Download ZIP → `anleitung/02-installation.md` |

**Critical rules**
1. Never unzip a new config over `~/nixos-config`. Save it to `Dokumente/NixOS-Configs` and run `config-uebernehmen`.
2. Never change `benutzername` in `einstellungen.nix` (login name `puter`). The build fixes it automatically, but don't rely on it.
3. `persoenlich.nix` is **not** on GitHub. Keep a copy (last ZIP, backup drive).
4. Keep these ready: LUKS recovery key, emergency root password (Bitwarden), Ventoy stick with `NixOS-Rettung.iso` (`rettungsstick-bauen`).
5. Windows updates may change the boot order. `F10` at power-on always shows the boot menu.
6. Disk full → `system-aufraeumen`.

## 🛡️ Why it is hard to break

1. **Validation before every build.** Wrong types, typos and unknown switches stop with a German message that names the line.
2. **All or nothing.** If a build fails, the running system stays as it is.
3. **Time travel.** Every generation stays bootable; `system-zurueck` or pick an older entry at boot.
4. **Full log.** Every change is committed locally with date and description.
5. **CI.** GitHub Actions evaluates every machine plus edge-case combinations and lints every script.

## 📁 Layout

```
einstellungen.nix        switches for all machines
persoenlich.nix          private bookmarks (git-ignored)
persoenlich-beispiel.nix public template
geraete/*.nix            one file per machine
BEFEHLE.txt              all commands explained (German)
anleitung/               user manuals (German)
module/                  NixOS modules (one topic each)
werkzeuge/               helper commands and scripts
pakete/                  own packages (AppImages, tray apps, icons)
hardware/<machine>/      generated on the machine
flake.nix, flake.lock    inputs (nixos-26.11)
CHANGELOG.md             every change
```

## Getting started

1. [Prepare Windows](anleitung/01-vorbereitung-windows.md) (BitLocker key, backup, USB stick, BIOS)
2. [Install NixOS and run `einrichten.sh`](anleitung/02-installation.md)
3. [Set up Sierra Chart](anleitung/06-sierra-chart.md)

To use it yourself: clone, `cp persoenlich-beispiel.nix persoenlich.nix`, adapt `geraete/*.nix` and `einstellungen.nix`.
