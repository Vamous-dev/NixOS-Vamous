# Commands

Every command is typed in the terminal (dock: **Terminal + Claude**, or the work window `Meta+A`).
Short overview at any time: `system-help`

> **Old German names still work.** `system-anwenden` starts `system-apply`, `config-uebernehmen`
> starts `config-update`, and so on (full list at the bottom). Nothing you wrote down breaks.

---

## 1. Get a new config version (from GitHub)

| Command | What it does |
|---|---|
| `config-update` (or `nixos-config-update`) | Does everything by itself: fetches the newest version from GitHub, shows old → new version, builds and switches the system. Only asks for your password. Afterwards log out and back in once. Private files (`persoenlich.nix`, `geraete/`) are not on GitHub; when they change, Claude sends a ZIP, you save it anywhere in **Dokumente** or Downloads and the same command picks it up. |

## 2. System

| Command | What it does |
|---|---|
| `system-help` | Short overview of all commands, this machine and the config version |
| `system-settings` | Opens the settings (apps on/off etc.) in the editor |
| `system-apply [text]` | Applies changed settings: password once, check, build, switch, commit, upload to GitHub. Optional text = commit message |
| `system-test` | Trial build only, shows what would change, changes nothing |
| `system-update` | Installs updates (also runs automatically on weekend nights) |
| `system-rollback` | Undoes the last change or update (like Windows System Restore) |
| `system-discard` | Throws away changes that were not applied yet |
| `system-log` | What changed when? Version, commits, system states, GitHub link |
| `system-health` | Checks the PC (also runs every Sunday by itself) |
| `system-cleanup` | Deletes old system states, frees disk space |

## 3. GitHub

| Command | What it does |
|---|---|
| `github-connect URL` | One time: connect to your GitHub repository and upload the full history |
| `system-backup` | Upload now. Every change is its own commit, authored by your GitHub account |

After every upload you see one of these lines:

- `☁️ Uploaded to GitHub: N commit(s) → https://github.com/...` worked
- `☁️ GitHub is already up to date` nothing new to upload
- `❌ GitHub upload FAILED` / `STOPPED` with the reason. Your PC is fine, only the upload is missing. Try again with `system-backup`.

**Privacy:** `persoenlich.nix` (private bookmarks) is never uploaded. Before every upload all new
commits are checked for private data (Mega links, forum member numbers, private e-mail addresses,
Claude memory exports, archives, notes). If something is found, nothing is uploaded.

## 4. Emergency

| Command | What it does |
|---|---|
| `emergency-access` | Run ONCE: sets an emergency password (root). With it you can reset your normal password at `Ctrl+Alt+F2`, without a USB stick |
| `rescue-usb-build` | Builds your rescue stick (German keyboard, Firefox shows RETTUNG.md, icon "Passwort retten") and puts it on the Ventoy stick |
| `installer-usb-build <device>` | Builds an install stick for ONE device (e.g. a friend's PC): graphical installer with its language, keyboard and time zone, "alongside Windows" and encryption preselected, without your private files. Setup starts by itself at the first login |

PC doesn't start properly: restart, pick an OLDER entry in the boot menu, then `system-rollback`.
Password not accepted: see [RETTUNG.md](RETTUNG.md).

## 5. Disk

| Command | What it does |
|---|---|
| `disk-check` | Shows whether the disk is encrypted |
| `disk-recovery-key` | Creates a recovery key (like the BitLocker key on Windows) |

## 6. Trading

| Command | What it does |
|---|---|
| `sierrachart-start` | Starts Sierra Chart (installs itself the first time) |
| `sierrachart-install [folder]` | (Re)installs Sierra Chart, or takes over your Windows Sierra Chart folder |
| `sierrachart-stop` | Closes Sierra Chart completely (also invisible, hanging parts). Use it when no window appears, then click Sierra Chart again |
| `trading-icons` | Puts the real Sierra Chart (globe) and Ironbeam icons on the dock icons. Runs by itself with system-apply and dock-reset |
| `ironbeam-stop` | Closes Ironbeam completely (also when it hangs or shows an error). Then click Ironbeam again |
| `sierra-mcp-install` | Lets Claude READ Sierra Chart (charts, studies, data; never orders). `--remove` takes it out again. Guide: anleitung/21 |
| `sierrachart-only` | Minimises every window except Sierra Chart (also `Meta+Esc`) |
| `ironbeam-start` | Starts the Ironbeam app (installs itself the first time) |
| `ironbeam-install` | (Re)installs the Ironbeam app |
| `cme-refresh` | Fetches the CME Liquidity Tool charts for the desktop widget right now (normally every evening at 20:00) |
| `cme-liquidity` | Opens the CME Liquidity Tool in its own small window (no Brave), quantity preset to 100 (`cmeMenge`). On KDE the tool also sits right on the desktop as a widget; on GNOME the icon top right opens this window |
| `trading-log` | Collects everything about the Sierra Chart / Ironbeam installation into `Dokumente/trading-log.txt` and the clipboard, to send to Claude |
| `systemctl --user status trade-aufnahme` | Is the automatic trade recording running? |
| `trade-sound choose` | Pick the monitor output that goes to the Elgato, so the trade videos on the backup PC have sound (only if it is not found automatically; `trade-sound auto` undoes it) |
| `journalctl --user -u trade-aufnahme` | What the trade recording did (incl. backup PC: ready, recording, fallback) |

**Volland** (options analysis) has no desktop app. It sits in the dock as a web app with its own window.

## 7. Notes, terminal, Claude

| Command | What it does |
|---|---|
| `note` | Opens your notes (`~/Notizen/Notizen.md`) with VS Code keys: `Ctrl+S` save, `Ctrl+Q` close, `Ctrl+Z` undo, `Ctrl+F` find |
| `note trading` | Opens a separate note file `~/Notizen/trading.md` (any name) |
| `folders` | Shows what lives where (explanation + tree of Dokumente); `folders 3` goes deeper |
| `desktop-save-layout` | Remembers where the desktop widgets are, per monitor. Restored at every login and after every update |
| `desktop-restore-layout` / `desktop-show-layout` | Puts the widgets back now / shows which monitor is where and what is saved |
| `notes-connect` / `notes-sync status` | Log the Notes tab in to Standard Notes once / show the sync state |
| `scripts-folder` | Refreshes `Dokumente/Skripte`: every script of the config sorted by topic, each in its own folder with a German README (what it does, when it runs, how to start it). Read-only copies, also refreshed at login and after `system-apply` |
| `zip-cleanup` | Moves old nixos-config ZIPs to the trash, keeps the newest 3 (`zip-cleanup 5` keeps 5) |
| `claude` | Claude Code, only in `Dokumente` and the Sierra Chart folder (switches there by itself) |
| `terminal-claude` | Terminal with two tabs: normal and Claude |
| `desktop-log` | Collects sticky-note / desktop setup info into `Dokumente/desktop-log.txt` and the clipboard |
| `heat-watch` | CPU temperature as a live curve of the last 10 minutes, with CPU load and the program working the most (also the Wave button "Hitze"). `Ctrl+C` ends it. Also `hitze-kurve` |
| `heat-week` | Weekly heat report: the PC watcher records one line per minute (temperature, load of performance and efficiency cores, throttling, biggest CPU users, whether an update / Sierra Chart / Android / web widgets were running). This prints the last 7 days by day and time of day into `Dokumente/Berichte/` (date in the name) and the clipboard, to send to Claude. It also happens by itself every Sunday from 18:00, or the next time the PC is on (e.g. Monday); old reports stay. Also `hitze-woche` |
| `heat-report` | PC is hot and you don't know why: short report (temperature over the last 10 minutes, biggest CPU users, throttling, fan, NixOS update yes/no, programs using the most memory) into `Dokumente/Berichte/` (date and time in the name) and the clipboard, to send to Claude. No window titles or names in it. Same as clicking the "PC wird heiß" message. Also `hitze-bericht` |
| `net-watch` | Live network: ping to router and internet, download/upload (also the Wave button "Netz") |
| `spotify-login` | Sign in once for the Spotify menu (plays without a window, needs Premium) |
| `spotify-menu status` | What the Spotify menu sees (also `play-pause`, `next`, `volume-up`, `shuffle`, `liked` …) |
| `wave-log` | Problems with Wave: saves Wave's messages to `Dokumente/wave-fehler.txt` and the clipboard, to send to Claude |
| `video <link>` | Plays a YouTube video in mpv with the newest yt-dlp (when FreeTube shows error 403) |
| `youtube-window` | YouTube in its own window (also the YouTube icon in the dock): own profile separate from Brave, ads blocked by Brave Shields. `youtube-window <link>` opens one video |
| `work-window` | One Brave window with tabs: terminal, Claude, notes, X (also `Meta+A`). Switch with `Ctrl+1` to `Ctrl+4` |
| `claude` | Claude in the terminal |
| `claude-desktop-install` | Installs or updates the Claude app |
| `pc-customize` | AI chat to personalize the PC: Claude in `Dokumente/Mini-Programme` writes and changes your small scripts (desktop icon **PC anpassen (Claude)**) |
| `claude-memory` | Starts Claude in the Obsidian vault (knows all chats and notes) |
| `claude-export-import` | Turns the newest claude.ai export or memory ZIP from Downloads into Obsidian notes (stays on the PC, never on GitHub) |

## 8. Terminal

| Name in the search | Opens |
|---|---|
| `terminal-wave` / `console-wave` | **Wave Terminal** (main terminal, in the dock) |
| `terminal-original` / `console-original` | KDE Konsole, the original terminal |
| `Terminal + Claude` | Konsole with a second tab running Claude |

Type `terminal` or `console` in the search (Meta key) to see them. Every command works in both.
Wave's telemetry and auto-update are switched off. Switch Wave off: `waveTerminal = false;` in einstellungen.nix.

## 9. Programs and helpers

| Command | What it does |
|---|---|
| `screenshot` | Screenshot of an area (also `Alt+S`) |
| `wecker-sync handy` | Alarm clock on PC **and** phone: shows the link/QR code for the ntfy app (easier: alarm icon next to the clock → „Handy verbinden“) |
| `wecker-sync test` | Test alarm in 20 seconds, rings on PC and phone |
| `wecker-sync aus` | Stops a ringing alarm on PC and phone |
| `translate-selection` | Translates selected text (easier: `Meta+Y`) |
| `translate-chat` | Replaces the German text in a chat input field with English (easier: `Meta+Shift+Y`) |
| `translator-repair` | Translator says "rate limited" / no translation: picks a working server (also runs every hour) |
| `dictate` | Dictation on/off: speak, press again, the text appears where the cursor is. German and English, offline (easier: `Meta+H`) |
| `arrange-windows` | Brave left, Spotify top right, terminal bottom right (also `Meta+G`) |
| `language-switch en` / `de` | Switches the desktop to English or German |
| `theme-switch` | Switches the desktop theme |
| `wallpaper-dynamic [name]` | Wallpaper that follows the sun (bright in the morning, dark in the evening) on all screens, e.g. `wallpaper-dynamic Lakeside`, `wallpaper-dynamic Zufall` = random. `wallpaper-dynamic list` shows all 136 names |
| `wallpaper-mode chart` / `rotate` / `next` / `random` | Wallpaper: live BTC chart on all screens (clickable), pictures every 30 minutes, the next picture or a random picture now. Same as the wallpaper button next to the clock |
| `wallpaper-mode dynamisch` / `gemischt` / `statisch` | Which pictures the rotation uses: only dynamic (follow the sun), mixed, or only static |
| `wallpaper-shuffle` | Random picture from the collection on all screens (switches the dynamic wallpaper off until the next change in the settings) |
| `freetube-repair` | If FreeTube stops playing: updates it and clears its cache. YouTube often blocks FreeTube; then use `youtube-window` |
| `headset-indicator` | Restarts the headset tray icon (Headset) |
| `dock-reset` | Puts the dock back into the order from `dockProgramme` right now (with dividers); anything pinned by hand is removed. Also tidies the icons next to the clock (`leisteAusblenden`), lists them, and swaps in the new clock if KDE's clock is still there |
| `desktop-repair` | Brings back a vanished desktop or panel: restarts the desktop shell; if the panel is gone, restores the last backup of the panel settings (taken before every automatic change). Without a usable backup Plasma creates a standard panel and dock-reset rearranges it |
| `headsetcontrol -b` | Headset battery in the terminal |
| `foliate` | E-book reader (EPUB), select a word to translate |
| `kindle` | Real Kindle app with all books AND your own PDFs (sets itself up the first time, see anleitung/17-kindle.md) |
| `kindle-setup` | Runs the Kindle setup again (finished steps are skipped) |
| `android-fix` | Android apps: on-screen keyboard off, German keyboard layout, Android in German (runs once by itself) |
| `android-paste` | Types the clipboard (e.g. a Bitwarden password) key by key into the Android field you clicked, works where Ctrl+V is refused (also `Meta+Ctrl+V`) |
| `android-clipboard-push --test` | Checks that Android has the same clipboard as the PC (an Android app must be open) |
| `audible` | Audible (Android app). First time: opens the Play Store to install it |
| `android-apps` | Lists the installed Android apps (what the Android menu next to the clock shows) |
| `android-stores` | Installs F-Droid and Aurora Store, only if the manufacturer's signing key matches |
| `android-stores --check file.apk fdroid` | Checks whether an APK is signed by the real F-Droid (or `aurora`) key |
| `android-restore` | After a reinstall: opens every missing Android app from your list in its store, you click Install |
| `android-apps menu` | Opens the Android menu as a small window (same as the dock icon "Android-Apps") |
| `android-start package.name` | Starts any installed Android app (starts Android first if needed) |
| `android-install file.apk` | Installs an Android app from an APK file (or double-click it in Dolphin) |
| `kindle-usb` | Copies the PDFs from your Kindle (USB cable) to Dokumente/Kindle-Dokumente |
| `ai-app list` | Shows your AIs in the AI menu and whether each opens as a real app or in the AI window |
| `ai-app open grok` | Opens one AI (claude, lumo, chatgpt, perplexity, grok, zai ...) like a click in the AI menu |
| `ai-app logos` | Fetches the real logos for the AI menu again (normally happens once by itself) |
| `ai-app menu` | Opens the AI menu as a small window (same as the dock icon "KI") |
| `crow` | Translator (tray icon, German ↔ English) |
| `s-tui` | Temperature and clock speed live |

## 10. Keyboard shortcuts

| Keys | Action |
|---|---|
| `Meta+B` | Brave |
| `Meta+A` | Work window |
| `Meta+G` | Arrange windows |
| `Meta+Y` | Translate selected text (English → German) |
| `Meta+S` | Sierra Chart |
| `Meta+Esc` | Only Sierra Chart (minimise everything else) |
| `Meta+H` | Dictation on/off |
| `Meta+Ctrl+V` | Android apps: type the clipboard (e.g. password) into the field |
| `Alt+S` | Screenshot (area) |
| `Meta+Shift+R` | Screen video (area), press again to stop |
| `Meta+Alt+R` | Screen video (whole screen) |
| `Ctrl+Meta+Arrow` | Switch workspace |

## Old names → new names

| Old (still works) | New |
|---|---|
| `config-uebernehmen` | `config-update` (also `nixos-config-update`) |
| `system-anwenden` | `system-apply` |
| `system-testen` | `system-test` |
| `system-zurueck` | `system-rollback` |
| `system-verwerfen` | `system-discard` |
| `system-aufraeumen` | `system-cleanup` |
| `system-protokoll` | `system-log` |
| `system-einstellungen` | `system-settings` |
| `system-sichern` | `system-backup` |
| `system-hilfe` | `system-help` |
| `system-gesundheit` | `system-health` |
| `github-verbinden` | `github-connect` |
| `festplatte-pruefen` | `disk-check` |
| `festplatte-notfallschluessel` | `disk-recovery-key` |
| `notfall-zugang` | `emergency-access` |
| `rettungsstick-bauen` | `rescue-usb-build` |
| `sierrachart-starten` / `-installieren` | `sierrachart-start` / `-install` |
| `nur-sierrachart` | `sierrachart-only` |
| `ironbeam-starten` / `-installieren` | `ironbeam-start` / `-install` |
| `notiz` | `note` |
| `terminal-mit-claude` | `terminal-claude` |
| `pc-anpassen` | `pc-customize` |
| `arbeitsfenster` | `work-window` |
| `bildschirmfoto` | `screenshot` |
| `markierung-uebersetzen` | `translate-selection` |
| `fenster-anordnen` | `arrange-windows` |
| `diktieren` | `dictate` |
| `sprache-umschalten` | `language-switch` |
| `design-wechseln` | `theme-switch` |
| `freetube-reparieren` | `freetube-repair` |
| `claude-gedaechtnis` | `claude-memory` |
| `claude-export-uebernehmen` | `claude-export-import` |
| `claude-desktop-einrichten` | `claude-desktop-install` |
| `zip-uebernehmen.sh` | `zip-import.sh` |
| `ki-app` / `ki-fenster` | `ai-app` / `ai-window` |
| `proton-fenster` | `proton-window` |
| `youtube-fenster` | `youtube-window` |
| `hintergrund-wechseln` | `wallpaper-shuffle` |
| `erste-schritte` | `first-steps` |
| `notizen-abgleich` | `notes-sync` |
| `hitze-bericht` / `hitze-kurve` / `hitze-woche` | `heat-report` / `heat-watch` / `heat-week` |

Detailed guides (German): [`anleitung/`](anleitung/)
