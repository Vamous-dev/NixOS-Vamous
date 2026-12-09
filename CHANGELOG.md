# Änderungsprotokoll

Größere Änderungen. Jede kleine Änderung per `system-apply` steht automatisch im
Git-Verlauf (`system-log`) und auf GitHub.

## 2026-12-09 – Version 5.58: install stick for another PC, cleaner command note

- New command `installer-usb-build <device>`: builds an install stick (Calamares) that installs
  NixOS next to Windows, encrypted. The setup starts by itself at the first login, updates come
  from GitHub only. Guide: `anleitung/22-installations-stick.md`.
- New switches for PCs without trading: `handelszeit` (trading-hours helpers on/off) and
  `corsair` (Corsair mouse support with ckb-next).
- The command note hides commands of programs that are switched off.
- OBS works without the Elgato capture card on PCs that are not used for trading.
- Your own PCs build as before.

## 2026-12-07 – Version 5.57: Proton and AI menus right after the dock

- The last dock group is now Bitwarden, Thunderbird, Proton, AI. Proton and AI sit right
  after the last dock icon and still open like the Wi-Fi menu (`leisteMenuesLinks` in
  einstellungen.nix). The other pop-up menus stay on the right.
- After the update: `dock-reset`.

## 2026-12-07 – Version 5.56: Claude can read Sierra Chart (AI, read-only)

- New switch `sierraKiMcp` (on) and command `sierra-mcp-install`: sets up the open-source
  "Sierra Chart MCP" (MIT). Claude (terminal and desktop) can read chartbooks, charts, studies,
  drawings and data. It has no order, position or account functions; the bridge is installed
  read-only ("Allow Configuration Changes" = No). Fixed, reviewed version, built on your PC
  without npm install scripts. Guide: `anleitung/21-sierra-ki-mcp.md`.
- Not used: RiskCells (Windows-only, subscription, closed source).

## 2026-12-07 – Version 5.55: dock programs on the right, they pop up like the Wi-Fi menu

- AI menu, Proton, PC Performance, US News, alarm, Android and Spotify now sit as their own
  icons at the right end of the panel, in a fixed order (`leisteMenues` in einstellungen.nix).
  A click opens them right above the icon like the Wi-Fi menu: no title bar, as big as the
  content, a click elsewhere closes them. They are no longer in the left dock.
- PC Performance has a new icon (a gauge) and only measures while it is open.
- After the update: `dock-reset`.

## 2026-12-07 – Version 5.54: GitHub back directly in the Brave bar

- GitHub is again a single link directly in the Brave bookmarks bar, right of Privacy (the
  re-sort had put it into the Tools folder). Your private list comes with the ZIP. The re-sort
  runs exactly once more the next time you close Brave (backup: Bookmarks.vor-umsortieren).

## 2026-12-07 – Version 5.53: Android: F-Droid and Aurora Store (verified), apps come back after a reinstall

- F-Droid and Aurora Store are installed automatically once Android runs (`android-stores`).
  Before installing, every APK is checked with apksigner: it must be signed by the manufacturer's
  real key (fingerprints fixed in the config). Wrong key = nothing is installed, red message.
  Switch: `androidStores`.
- New private list `androidWiederherstellen` (persoenlich.nix): after a reinstall, `android-restore`
  (also at the end of the Android setup, start menu "Android-Apps zurückholen") opens every
  missing app in the right store (Play, F-Droid, Aurora), you click Install. App data does not
  come back this way. Your apps are already in the list (comes with the ZIP).

## 2026-12-07 – Version 5.52: dictation that works with one key

- `Meta+H` now runs the new command `dictate` (old name `diktieren`). It starts Handy in the
  background if it is not running yet, then switches dictation on or off. Before, `Meta+H`
  did nothing while Handy was closed.
- The very first time, the Handy window opens once to download the speech model (Parakeet V3,
  about 0.5 GB, German and English, fast without a graphics card). After that it runs hidden.
- Pasting the text works on KDE Wayland now: your user may use the virtual keyboard
  (`uinput` group) that Handy uses. Needs one log out and in after the update.
- Handy no longer needs manual settings (paste method, language). Guide: anleitung/08.

## 2026-12-07 – Version 5.51: desktop restarts made safe, new command desktop-repair

- After 5.49 the desktop (panel, wallpaper) could vanish: several helpers (widgets-reload,
  dock and panel tidy-up) could restart the desktop shell at the same time (most likely cause,
  not proven). Since the process is
  now found correctly, one of them could stop the shell another had just started, and the
  backup start ended together with the helper service.
- Now there is only one way to restart: one at a time, always through systemd, and with a
  backup of the panel settings first. If the shell does not come back or has no panel
  afterwards, the backup is restored by itself.
- New command `desktop-repair`: brings a vanished desktop or panel back.

## 2026-12-07 – Version 5.50: Proton menu in English, fits its content

- Proton menu in English (KDE widget, window title "Proton Menu", GNOME extension, start menu
  entries). "kalender" still finds Calendar in the search.
- The Proton window from the dock now sizes itself to its content (it grows when you set up
  a Meet link) instead of keeping an old, too large size.

## 2026-12-07 – Version 5.49: purple Proton icon gone, new alarm channel

- The purple Proton icon on the right of the panel is removed for good; Proton stays in the
  dock behind the AI menu. (It sat directly in the panel, not in the tray area.)
- `dock-reset` no longer says "Arbeitsfläche ließ sich nicht neu starten" when the restart
  worked (on NixOS the desktop process is called `.plasmashell-wrapped`). `widgets-reload` too.
- Alarm menu → "Connect phone": button "Neuen Kanal anlegen" (click twice), or
  `wecker-sync neuer-kanal`. Cancels the phone alarms in the old channel, makes a new one and
  plans everything there again.
- After the update: `dock-reset --leiste`.

## 2026-12-07 – Version 5.48: PC Performance looks like the system monitor

- The **PC Performance** window from the dock now has the scope of the KDE system monitor
  overview, in a darker, more compact look: rings for CPU (with performance and efficiency
  cores and every core), graphics, RAM and swap; cards for disks (read/write and how full),
  network and temperature with a 10-minute curve; chips for temperature, watts, fan and clock;
  a program table with CPU, memory, read and write (click a column to sort).
  "Systemmonitor ↗" opens the KDE system monitor (network per program is only there).
- Light: the program table is only measured while the window is open.
- Program names: wrapped KDE programs show their real name (no more ".plasmashell-wr").

## 2026-12-07 – Version 5.47: example bookmarks neutral, safer takeover of a cleaned history

- The public example file `persoenlich-beispiel.nix` no longer contains the router address
  and a private research link (your own `persoenlich.nix` keeps them). Removed from the whole
  GitHub history too.
- After a history cleanup, `config-update` (from GitHub and from the ZIP) now recognises every
  commit of your PC by its time and title in the cleaned history and moves over by itself.
  The old local history stays only on the PC (branch `local-before-…`), it is never uploaded.

## 2026-12-07 – Version 5.46: tray icons, found the real place (Plasma 6.8)

- Plasma 6.8 keeps the tray settings inside the panel's own tray widget, not in a separate
  tray area as before. All earlier attempts wrote to a place that no longer exists
  ("Kein Systembereich"). The tidy-up now finds both layouts. Claude, Bitwarden and Ferdium
  are switched off by their real names; power management and brightness go into the arrow menu.
- Test right away: `dock-reset --leiste`.

## 2026-12-07 – Version 5.45: CME widget readable

- The CME widget still showed the whole, tiny page from the morning: it only fetched new
  values after 12 hours. Old full-page images are now never shown again, and right after the
  update the widget fetches new ones by itself (about 3 to 5 minutes, "holt gerade …").
- Images in double resolution (sharp), the widget adapts to its size (button rows wrap).
- If cropping ever fails, you see a hint instead of the full page.
- New command `cme-log` (collects errors into Dokumente/cme-log.txt and copies them), also in
  the command note.

## 2026-12-07 – Version 5.44: PC Performance in the dock instead of on the desktop

- **PC Performance** is now an icon at the end of the dock (after its own divider): one click
  opens it as a small window right above the dock, a second click closes it. The widget on
  the desktop is removed once. While it is closed, nothing of it runs.
- In `dockProgramme` it is called `"pc-performance"` (move it anywhere in the list).

## 2026-12-07 – Version 5.43: GitHub upload works again after the history cleanup, US news in English

- After the GitHub history was cleaned, your PC said "GitHub upload STOPPED: GitHub has
  changes this PC doesn't have". This ZIP moves your PC onto the cleaned history once
  (same files, new commits). Your old local history stays on the PC as a branch
  `local-before-…` and is never uploaded. After that the upload works as usual.
- From now on `config-update` does this by itself from GitHub too, if it happens again.
- US news widget, panel and alarm messages are in English.

## 2026-12-07 – Version 5.42: quieter build

- The build no longer warns "diese Skripte fehlen in werkzeuge/skripte-liste.nix": the two
  helper scripts of the desktop layout and the tray tidy-up are now in Dokumente/Skripte
  with a description.
- The "colliding subpath" warnings for unrar and the NTFS tools are gone (the duplicate
  copies now have a lower priority, the same programs as before win).

## 2026-12-07 – Version 5.41: widgets adapt to their size, tray really reloaded, GitHub history cleaned

- Weather, temperature, PC Performance and US news grow and shrink evenly when you drag their
  size. Curves stay sharp. The command note gets a narrow layout (description under the command).
- Tray icons: the panel is now really reloaded after it was tidied up (before, the file was
  right but the running panel never loaded it). Test right after the update: `dock-reset --leiste`.
- The GitHub history was rewritten once to remove a personal name. Your PC takes this over
  automatically with this ZIP (`config-update`); your old local history stays on the PC as a
  branch `local-before-…` and is never uploaded.

## 2026-12-07 – Version 5.40: alarm on PC and phone, complete command note, PC Performance

**Alarm on PC and phone**

- New alarm menu next to the clock. You set a reminder once on the PC, it rings on the PC
  **and** on your phone (free app ntfy). Switching it off on one device switches it off on both.
- The red US news alarms and the fixed alarms from `einstellungen.nix` are included.
- Set up once: alarm icon → "Connect phone" → scan the QR code. Guide: `anleitung/20-wecker-pc-und-handy.md`.
- Command `wecker-sync` (set, remove, list, status).

**Command note complete and sorted, English names everywhere**

- The command note on the desktop now lists all commands, sorted into sections (update and
  system, trading, desktop and widgets, heat and network, notes and AI, programs, Android,
  disk and rescue).
- English names for the last German ones: `ai-app`, `ai-window`, `proton-window`,
  `youtube-window`, `wallpaper-shuffle`, `first-steps`, `notes-sync`. The German names keep
  working.
- `COMMANDS.md`: `config-update` is described as it works now (fetches from GitHub).

**PC Performance**

- The performance widget is now named **PC Performance**. It stays where it is.

## 2026-12-07 – Version 5.39: US news widget, tray icons gone for good, arrangement per monitor, CME lot 100

**US news widget with countdown and alarm**

- New desktop widget **US-News** (and dock icon after CME): the red (high impact) US news
  from Forex Factory with a countdown to the next one and an alarm before it. Everything is
  set in the widget itself. Placed once on the upper desktop in a free column, nothing else
  is moved.
- The news alarm now runs as one small background service (`news-wecker`) instead of
  many timers; old news timers are stopped.

**Desktop arrangement is fixed per monitor**

- The arrangement of the desktop widgets is now tied to the **monitor itself** (its name and
  serial number), not to the connector or the screen number. Extra monitors do not change it.
- The current arrangement is saved once automatically and is restored at **every login and
  after every update**. Moved something on purpose? Run `desktop-save-layout` once.
- If a monitor runs with a different resolution, widgets keep their distance to the nearest
  edge (right stays right, bottom stays bottom).
- New: `desktop-show-layout` shows which monitor is where and what is saved.
- Limits: desktop icons (files and folders) are placed by Plasma itself and are not covered.
  Tested with simulated monitors only.

**CME widget: only the chart with lot size 100**

- The CME widget now saves only the chart with lot size 100, cut cleanly (before, the whole
  page was saved and lot size 5 was ticked too).
- Interest rate futures ZT, ZF, ZN, TN, ZB and UB are in `cmeProdukte`, product buttons get
  their own row. After the update press ⟳ in the widget once.

**Tray icons gone for good, Proton menu in the dock, warmer night light**

- Claude, Bitwarden and Ferdium vanish from the right side completely, also while they
  run (they are in the dock). Power management and "Helligkeit & Farbe" go into the
  arrow menu. Plasma keeps its settings in memory and wrote the old ones back, so
  `dock-reset` now edits the panel file directly while the desktop is off for 2-3 s
  (new `werkzeuge/leiste-aufraeumen.py`). Runs after login, after `system-apply` and
  every 10 minutes; reloads only if something changed.
- Proton menu: no longer next to the clock, now a dock icon right after the AI menu
  (fold-out window like the AI menu).
- Night light: 3400 K in the evening (was 3500 K), 6500 K by day, one-hour transition.

**Privacy**

- No personal names in the config files any more. The upload check now only looks at
  commits that are new (not already on GitHub), also for a new branch.
- The GitHub check can also look for private words (first name, login name, device models)
  without them being in the repo: they go into the encrypted GitHub secret `PRIVAT_WOERTER`
  (one word per line). Without the secret this step is skipped.

## 2026-12-07 – Version 5.38: updates from GitHub always build

- 5.37 stopped on your PC with "fehlt: braveStartOrdner, lesezeichenUmsortieren,
  youtubeInLeiste": the new settings were only in the private file, which GitHub never
  brings. Now every setting has a default, and anything your private persoenlich.nix does
  not have yet is taken from the example file. An update from GitHub can no longer fail
  because of a missing private entry.
- After a failed build the message no longer claims "The NEW system is already running"
  when nothing was switched (an old link from an earlier run fooled it).
- `config-update` no longer says "No changes found" while it brings a new version.

## 2026-12-07 – Version 5.37: Brave bookmarks bar sorted into topic folders

- The bookmarks bar is sorted once into topic folders: CME, Trading, AI, Mail & Cloud, Tools,
  Personal, Entertainment, Learning-Resources, Privacy. Loose links and the old folders
  "Meine Lesezeichen" and "Start" go into Tools, no link is lost, no duplicates. It runs the
  next time Brave is closed; a backup `Bookmarks.vor-umsortieren` is kept in Brave's profile.
- New settings: `lesezeichenUmsortieren` (the plan, in persoenlich.nix), `braveStartOrdner`
  and `youtubeInLeiste` (YouTube can live in a folder instead of directly in the bar).
- Your own folder list comes with the config ZIP (persoenlich.nix is private and never on GitHub).

## 2026-12-07 – Version 5.36: CME values without a web page, new Android icon, Android sleeps after 10 minutes

**Android: new icon, frees memory after 10 minutes**

- The Android menu has a new icon: a green phone with app tiles (next to the clock, in the
  dock window and on GNOME). New icon name, so KDE shows it right away.
- Android now shuts down completely after **10 minutes** without an open Android app and frees
  its memory (it could hold several GB). Before, it only counted Android's own sleep mode,
  which came after the screen turned off, so Android often stayed on for hours. On KDE it now
  asks the window manager whether an Android window is open. Checked every minute.

**CME Liquidity Tool: your view at once, values without a web page**

- The tool always shows values up to the previous day (CME computes them overnight). So the
  PC now fetches all charts once every evening at 20:00, invisibly with your own CME login:
  ES, NQ, Gold (GC), Crude Oil (CL), each as Cost To Trade (lot size 100), Bid-Ask Spread and
  Book Depth, 1D, Chicago hours. The desktop widget shows these pictures right away, without
  a web page and without loading; switch product and analysis at the top. ⟳ / `cme-refresh`
  fetches now, "Live" opens the real tool. BTC and SPY are not offered by the tool.
- The dock program sets your view on opening (ES, Cost To Trade, lot size 100, Chicago) and
  presses "View Chart"; then you can click around freely.
- Settings: `cmeStart`, `cmeProdukte`, `cmeMenge`, `cmeZeitzone`, `cmeSammelnUm`.

## 2026-12-07 – Version 5.35: panel in three parts, AI menu in the dock, real app names in PC performance

**Panel in three parts, tray icons really hidden, Sierra icon read more robustly**

- Panel: dock on the left, date and time in the middle (two stretching spacers keep
  the clock centered), tray and menus on the right. `dock-reset` now swaps in the big
  panel clock itself (if Plasma doesn't know the new clock yet, it reloads the desktop
  once and tries again). On 5.34 KDE's small clock was still there.
- Tray: Bitwarden, Claude, Ferdium and power management are hidden for real. Electron
  apps all report the same tray name; Plasma tells them apart as `name@program`, and
  `dock-reset` now writes exactly that. Also runs 1 and 4 minutes after login (apps
  register their icon late) and after `system-apply`. Contacts is removed completely.
  If something changed, the desktop reloads for 2-3 seconds so the panel shows it.
- Sierra Chart/Ironbeam icon: every icon group of the .exe is read on its own, single
  icons as fallback; an older real icon is kept instead of the drawn fallback.
- Messages of `dock-reset` and `trading-icons` in German, no raw D-Bus errors.

**AI menu only in the dock, AI network icon, real logos built in**

- The AI menu is no longer next to the clock (it was there twice). It stays in the dock;
  the tray icon is removed once by itself. GNOME keeps it top right (no dock menu there).
- New dock icon: an AI network (nodes and lines) instead of the letters "AI", chosen from three drafts.
- **Real logos, reliably:** Claude, Lumo, ChatGPT, Perplexity, Grok, Z.ai, Gemini, Le Chat,
  DeepSeek and Copilot now bring their real logo with the system (pakete/ki-logos.nix: loaded at
  build time from the dashboard-icons collection, pinned version and checksums, not stored in this
  repo). Before, the logos were fetched from the sites, which block simple downloads, so the
  coloured placeholders stayed. Own AIs still fetch their logo once.
- Start menu entries of the AI windows use the real logos too.

**PC performance shows the real app instead of "electron"**

- The program lists (PC performance widget, heat report, heat week) now name the real app
  behind Electron, Chromium and Python: Bitwarden, Proton Pass, Claude, Ferdium, Standard
  Notes, ... instead of "electron". The name comes from the app's own path (package or
  app folder); helper processes without one get the name of the app that started them.
- CPU list in the widget also shows small values (from 0.1 %) with one decimal, and says
  "Gerade rechnet kein Programm nennenswert" when nothing works. Its bars scale to the
  biggest entry, so small differences are visible.
- Core columns are easier to see, plus "stärkster Kern" (the busiest single core).

## 2026-12-07 – Version 5.34: Wallpaper menu next to the clock instead of the dock

- The wallpaper menu (picture with a green chart line) is back on the right next to the clock
  and opens as a fold-out menu there. The dock icon is gone again.
- Setting it up next to the clock now retries a few times if Plasma is still starting, so it
  shows up for sure on PCs where it was missing.

## 2026-12-07 – Version 5.33: scripts folder

- New folder **Dokumente/Skripte**: every script of the config (about 120) sorted into 9
  topic folders, each with a German README.md and a copy to read. An overview sits on top.
  Kept up to date at login and after `system-apply`; your own files in it stay. Command
  `scripts-folder`, switch `skripteOrdner`.
- Command note: `config-update` is described as it works now (new version from GitHub).

## 2026-12-07 – Version 5.32: sharper widget text, bigger panel clock, tidier tray

**Sharper text in all desktop widgets**

- Text in the own widgets (command note, weather, calendar, tray menus and the others)
  looked slightly blurry on a 100 % screen. They now use the same sharp text rendering
  as KDE's own widgets (native rendering on whole-number scaling).

**Bigger panel clock, Bitwarden, Claude and Contacts out of the panel**

- Time and date of the panel clock are bigger (time semi-bold, date clearly readable).
- The "Contacts" widget next to the clock is gone (Merkuro, unused, removed).
- Bitwarden and Claude go into the small arrow menu next to the clock. Both share one
  tray name (Electron), so they are hidden only when both are on `leisteAusblenden`.

## 2026-12-07 – Version 5.31: CME and wallpaper menu in the dock, AI menu with real logos

**CME Liquidity Tool also in the dock, desktop widget comes back**

- New in the dock next to Volland: **CME Liquidity Tool** as a slim program of its own
  (small WebKit window, own login, quantity preset to 100, no Brave).
- The desktop widget is placed once more if it was removed while it showed the
  QtWebEngine error. If the web part still cannot load, the widget shows an
  "Im Fenster öffnen" button instead of an error.

**AI menu: real logos, real apps first**

- **Real logos** in the AI menu: real apps show their own icon (from their start menu entry),
  the AI windows show the site's own logo, fetched once and kept only on this PC
  (`~/.local/share/ki-fenster/logos`, never in the repo). Until then the coloured tile stays.
  The AI window also keeps the site's icon when it opens. Command: `ki-app logos`.
- **Real apps first:** ChatGPT now opens the official ChatGPT app from OpenAI (`chatgptApp = true`,
  needs an account). New tile **ChatGPT "ohne Konto"** (`chatgpt-gast`) keeps questions without an
  account in the AI window. Checked again (December 2026): Perplexity, Grok chat and Z.ai still
  have no official Linux app, they stay in the AI window.

**Wallpaper menu in the dock**

- New dock icon **Hintergrund** (picture with a green chart line, at the end of the dock): one click
  opens the wallpaper menu right above it (BTC chart, pictures every 30 minutes, only dynamic /
  mixed / only static, next picture, random picture), a second click closes it.
- The same menu next to the clock now has this clear icon too and is set up once more on
  existing PCs, so it shows up for sure.

## 2026-12-07 – Version 5.30: Sierra Chart globe icon, instances only while open, dock order, sound in trade videos

- **Sierra Chart** shows the real globe icon from SierraChart_64.exe again (as on
  Windows). It is fetched with `system-apply` and `dock-reset` (new command
  `trading-icons`), no Sierra restart needed. Fallback: a drawn globe.
- Only the main Sierra Chart is pinned (globe, no number). Instance 2, 3 ... 10 ...
  appears next to it with its number only while it runs. Open one: right-click
  Sierra Chart → "Weitere Instanz öffnen". Instance N = Sierra's folder
  SierraChartInstance_N (File → New Instance). Numbered icons were only a red circle
  before (KDE can't draw nested SVGs), fixed.
- Sierra Chart messages are German and come from "Sierra Chart".
- Dock order: Wave, Dolphin, Tor Browser, Brave | Thunderbird, Bitwarden, AI menu | ...
- Spotify twice in the dock: `dock-reset` asks KWin for the real Spotify window name
  while Spotify runs and maps it to the dock icon.

**Sound in the trade videos (backup PC)**

- The trading PC also sends its sound to the Elgato output (service `trade-ton`, command
  `trade-sound`), so the backup PC's recording has the sound. Your headset stays as it is.
  The output is found by itself, otherwise pick it with `trade-sound choose`. On the backup
  PC, OBS mutes its own microphone and desktop sound. Switch: `tradeAufnahmeTon`.

## 2026-12-07 – Version 5.29: AI menu with a clear "AI" icon

- The AI menu icon (dock and next to the clock) now shows the letters **AI** in white on a
  blue-purple tile instead of the sparkle, so it is recognisable at a glance. New icon name
  `nixos-ki-menue-ai`, so KDE does not keep showing the old cached picture.

## 2026-12-07 – Version 5.28: PC performance widget in detail

- **PC-Leistung** now shows much more: every core as its own column (blue = performance
  cores, purple = efficiency cores), the 4 programs using the most CPU and the most RAM,
  disk read/write, network down/up, CPU power in watts and fan speed (if the PC reports it).
  A bit taller now (360 × 530). GNOME: the same details in the temperature menu.
- Watts: the CPU energy counter may only be read by root (protection against measuring
  attacks), so a tiny system service `pc-watt` writes only a 5-second average to `/run/pc-watt`.
- Still nearly free: all values come from a few small kernel files every 5 seconds
  (measured here: under 1 millisecond), the programs list from the watcher's 20-second check.

## 2026-12-07 – Version 5.27: every Sierra Chart instance has its own numbered dock icon

- `sierraInstanzen = 2` (einstellungen.nix): the dock shows Sierra Chart 1, 2, ... side by
  side, each the real Sierra icon with a red number. Click 2 → instance 2 starts (or comes
  to the front), and its window stays on icon 2 instead of grouping with instance 1.
- Instance 1 = folder SierraChart. 2, 3 ... = Sierra's own instances (in Sierra:
  File → New Instance, folders SierraChartInstance_2 ...) or extra folders like
  drive_c/SierraChart2. Missing instance: a message says how to create it.
- How: instances 2+ start through a link SierraChart_64_N.exe (same program), so each has
  its own window name. Command: `sierrachart-start N`.

## 2026-12-07 – Version 5.26: YouTube window in the dock, PC performance widget, ls fixed

- **YouTube** now sits in the dock where FreeTube was: YouTube in its own small window
  (Brave app mode with its own profile, separate from your normal Brave, Shields block ads,
  no passwords saved). Reason: FreeTube shows error 403 since mid-November, a known YouTube
  problem without a fix yet. FreeTube stays installed and keeps updating; `freetube-repair`
  says so. Switch: `youtubeFenster`.
- `dock-reset` also puts the new clock in place if the panel still shows KDE's old clock
  (with "GMT-5" style names).
- New desktop widget **PC-Leistung** (left of the temperature widget, then movable): CPU load
  with performance (P) and efficiency (E) cores and clock speed, RAM used of total (plus
  swapped out, if any), graphics load and clock, and temperature. Each with a bar and a small
  curve of the last 10 minutes. A click opens the KDE system monitor (every program single).
- GNOME: the same values in the temperature menu at the top.
- Costs almost nothing: the PC watcher reads these values every 5 seconds from the kernel
  (a few small files, no program started) into the same tiny file in memory as the
  temperature. The widget only reads that file. Switch: `leistungWidget`.
- Graphics load = the share of time the Intel graphics is not resting (from the driver's
  rest counter). Without Intel graphics the line shows "nicht lesbar".
- `ls <folder>` works again in the terminal (it said "invalid value … for --icons").

## 2026-12-07 – Version 5.25: new Brave bookmarks also without logging out

- New bookmark folders (like **CME**) and links used to arrive only at the next login, and
  only if Brave was closed. Now `system-apply` / `config-update` adds them right away when
  Brave is closed, otherwise as soon as you close Brave once (then open it again).
  Your own bookmarks stay as they are.
- One-time clean-up of duplicates: folders with the same name are merged, the same link twice
  in one folder is kept once (with/without `www.` or `/` counts as the same), and the "Start"
  folder drops links that already sit in a topic folder (AI links only in "AI"). Backup first:
  `Bookmarks.vor-aufraeumen` in the Brave profile. New links are no longer added twice.

## 2026-12-07 – Version 5.24: new clock with cities, weather and calendar; tidier dock

**Dock: Claude and Android out, real Sierra Chart icon, one Spotify**

- Claude, Kindle and the Android-Apps icon are no longer pinned (Claude is in the AI menu, the
  Android menu with Kindle sits next to the clock). FreeTube stays. Tor Browser is now
  pinned right next to Brave.
- Sierra Chart: the real program icon from the .exe (the one Windows shows) is taken
  the next time Sierra Chart starts. Before, the wrong icon group was taken. The icon
  from the config stays as fallback.
- Spotify no longer shows twice in the dock (pinned + running).

**New clock bottom right: cities, weather and calendar in one**

- KDE's clock in the panel is replaced by our own (`eigeneUhr`, false = KDE clock again).
  Click it and you see on the left: the cities with place name first, then the time and
  the distance to UTC/GMT (e.g. "New York · UTC−5 · GMT−5"), plus a line with world time
  (UTC/GMT). Dubai is added. "＋ Stadt" adds a city (type a name, e.g. Tokio), the ✕ on
  a row removes it. Below: the weather for morning, noon, afternoon and evening, the
  switch "3 Tage" shows the next three days. On the right the calendar as before.
- The weather uses the place from the weather widget (never shown). Your own time zones
  from the old clock are taken over.

## 2026-12-07 – Version 5.23: Wallpaper button: dynamic, mixed or static pictures, next and random

- The wallpaper button next to the clock now offers: **BTC-Chart**, **Bilder: alle 30 Min wechseln**,
  which pictures (**Nur dynamische**, **Gemischt**, **Nur statische**), **Nächstes Bild** and
  **Zufallsbild**. The 30-minute rotation uses the chosen pictures. Mojave stays out.
- Terminal: `wallpaper-mode dynamisch|gemischt|statisch|next|random|list|status`.

## 2026-12-07 – Version 5.22: fix: CME Liquidity Tool and BTC chart widgets did not load

- The desktop shell could not find the Qt WebEngine module ("module QtWebEngine is not
  installed"), so web widgets stayed empty. The shell now gets the path itself
  (module/plasma-webengine.nix); after the update the desktop restarts once by itself.

## 2026-12-07 – Version 5.21: AI menu next to the clock and in the dock

- New **AI menu** (`kiMenue`): a small sparkle icon next to the clock (KDE) or top right (GNOME)
  and an icon **KI** in the dock, right after Claude. A click shows all your AI assistants as tiles,
  another click opens one. Under each name it says **App** or **Fenster**.
- **Real apps:** Claude (official app) and Lumo (Proton's app). ChatGPT's official Linux app
  (preview) needs an account, so ChatGPT opens in the AI window by default (questions without an
  account work there). `chatgptApp = true` switches to the official app.
- **AI window** for everything without an official Linux app (Perplexity, Grok, Z.ai, ChatGPT):
  one slim window program (WebKit) with its own profile in `~/.local/share/ki-fenster`, separate
  from Brave. Logins are kept. Foreign links open in Brave, sign in with Google/Apple/X works inside.
  Opening the same AI again brings its window to the front instead of a second one.
- Nothing runs before you click; the list is only read when the menu opens.
- Which AIs: `kiListe` in einstellungen.nix. Known: claude, lumo, chatgpt, perplexity, grok, zai,
  gemini, mistral, deepseek, copilot. Your own: `{ name = "Name"; url = "https://..."; }`.
- Commands: `ki-app list`, `ki-app open <name>`, `ki-app menu`.

## 2026-12-07 – Version 5.20: Spotify without a window, dock fix, world clocks in the panel, temperature curve, trade recording on the backup PC, YouTube in Brave

**Spotify menu plays without any window**

- The green Spotify menu next to the clock now controls everything itself: play/pause,
  previous/next, volume (− / + or click the bar), shuffle, repeat, "liked songs" and your
  playlists. No Spotify window has to be open.
- It plays through `spotify_player` in the background: a small Spotify Connect player
  without a window (about 30–60 MB memory instead of 300–500 MB for the big app). It only
  starts on the first ▶ and shows up in Spotify as the device "NixOS", so you can also send
  music here from your phone. If music is playing on another device, ▶ moves it here.
  "Hintergrund beenden" in the menu ends it. Needs Spotify Premium.
- Sign in once: the menu shows a button, or run `spotify-login` (two approvals in the browser).
- GNOME gets the same menu. The official Spotify app stays in the dock.

**Android menu: Contacts and Messages hidden**

- The Android menu no longer shows Contacts and Messages (Android's own apps). New list
  `androidAusblenden` in einstellungen.nix: write the name as shown in the menu to hide more.
  Play Store and your own apps stay. Hidden apps stay in the start menu.

**Dock order applies right away, new command `dock-reset`**

- The new dock order only came after logging out and in again. `system-apply` now
  rearranges the dock right away, and `dock-reset` puts it into the order from
  `dockProgramme` at any time (with dividers, hand-pinned extras removed).
- Before writing the dock it refreshes the start-menu index, so the dividers and the
  Android-Apps icon are known to the panel.
- Claude: the open Claude window now sits on its dock icon instead of a second Claude
  icon at the far right.

- Next to the clock: power management (performance profile), the built-in media player
  (double with the Spotify menu) and Claude's star are moved into the small arrow menu
  (^). List `leisteAusblenden` in einstellungen.nix; right-click → "Always show" brings
  one back. `dock-reset` also lists which programs have an icon there.

**World clocks in the panel clock instead of on the desktop**

- The clocks on the desktop (New York, London, Panama) are gone. The cities now show when
  you click the clock bottom right, with city names instead of codes like "GMT-5", and
  London is added (`weltuhren`). Berlin stays the main clock.
- Add a city: click the clock → "Wechseln …" (Switch) → "Zeitzonen hinzufügen …", tick it.
  Cities you add yourself are kept; the config only adds its list once per version.
- Desktop clocks can come back with `schreibtischUhren`.

**CPU temperature as a curve (desktop, GNOME bar, Wave) and a heat week**

- New desktop widget **CPU-Temperatur** (above the weather widget, then movable): big
  current temperature in colour (green, yellow, orange, red from the warning level), a curve
  of the last 10 minutes, CPU load as a faint area behind it, and which program works the
  most. A click copies the heat report for Claude (same as `heat-report`).
- GNOME: the temperature sits in the top bar, a click shows the same curve.
- Wave: new button **Hitze** = `heat-watch`, the curve in the terminal (also usable anywhere).
- Costs almost nothing: the PC watcher already reads the temperature; it now writes it every
  5 seconds into a tiny file in memory (no SSD writes). Switch: `temperaturWidget`.
- **Heat week:** the PC watcher also keeps a long-term record, one line per minute:
  temperature, load of the performance (P) and efficiency (E) cores, throttling, the biggest
  CPU users and whether an update, Sierra Chart, Android or the web widgets were running.
  Every Sunday from 18:00 (or the next time the PC is on) a compact report is saved by itself
  as `Dokumente/Berichte/JJJJ-MM-TT_hitze-woche.txt`, with a short message. `heat-week` makes
  one any time and also copies it to the clipboard. About 1.5 MB per week, days older than
  14 days are deleted. Switch: `hitzeAufzeichnung`.
- **Own folder for reports:** `Dokumente/Berichte`. Heat reports (click on the message or
  `heat-report`) now land there too, with date and time in the name; old reports stay.

**Trade recording on the backup PC**

- The trading PC tells the home network when a trade opens and when it is flat (a sign of
  life every 10 s). The backup PC (Windows with OBS + Elgato, set up by double-click from the
  `windows/` folder, or a NixOS PC) records the trade. The trading PC itself no longer
  records: if the backup PC is off, you get an urgent "no video" message. Switches:
  `tradeAufnahmeOrt` ("backup-pc", "trading-pc" or "beide"), `tradeAufnahmeRueckfall`
  (trading PC records when the backup PC is off, default off), `tradeAufnahmeVorlauf`
  (30 s before the entry, default off), `tradeAufnahmeEmpfaenger`. Guide: anleitung/19.
  The Trades tab shows "Video auf Backup-PC".

**YouTube in Brave**

- YouTube sits directly in Brave's bookmarks bar (next to GitHub), for entertainment in
  the browser. FreeTube stays as the ad-free app. Added once; delete it in Brave and it
  stays gone.

## 2026-12-07 – Version 5.19: live BTC chart wallpaper, CME on the desktop, heat report

**CME Liquidity Tool on the desktop, CME folder in Brave**

- The CME Liquidity Tool is no longer an icon next to the clock. It now sits right on the
  desktop as a widget, like the weather and the command note: the CME page inside the
  widget, own login (not Brave), buttons for start page, reload and smaller/larger text.
  Quantity (QTY / lot size) still preset to 100 (`cmeMenge`). The old icon is removed by itself.
- GNOME cannot show web pages on the desktop: there the icon top right opens the small window.
- New Brave bookmark folder **CME**: Liquidity Tool, its user guide, CME Client Systems Wiki
  and the Liquidity Tool datasets page on Atlassian. An existing "CME" folder only gets the
  missing links.

**Live BTC chart as wallpaper, wallpaper button next to the clock**

- **Live chart as wallpaper on every screen** (KDE): a TradingView BTC chart fills each desktop,
  sits behind all windows like a wallpaper, but can be clicked, zoomed, scrolled and switched
  (timeframe, symbol, drawing tools). Desktop widgets stay on top of it.
- **Wallpaper button next to the clock**: "BTC-Chart" (default), "Bilder: alle 30 Min wechseln"
  (dynamic wallpapers) or "Nächstes Bild". Your choice is kept after a restart.
  Terminal: `wallpaper-mode chart`, `wallpaper-mode rotate`, `wallpaper-mode next`.
- Settings: `btcChart`, `btcChartSymbol` (default BITSTAMP:BTCUSD), `btcChartZeitrahmen`
  (default 15 minutes), `btcChartAdresse` (any other chart page instead of TradingView).

**Heat warning you can click for a report**

- The "PC wird heiß" message no longer names `ps` as the culprit (that was the warning's own
  measuring command). It now measures every program itself over the last 40 seconds, leaves
  itself out and uses readable names ("NixOS-Update: Programme werden gebaut", "KDE: Dateisuche
  (Baloo)", "Android (Waydroid)", "Sierra Chart", ...).
- While a NixOS update (config-update, system-apply) is running, you get ONE calm message per
  update instead of a warning: building and unpacking uses all cores, that heat is normal.
- Click the message (or its button "Bericht kopieren") and a short report lands in the clipboard
  and in `Dokumente/hitze-bericht.txt`: temperature per minute for the last 10 minutes, biggest
  CPU users right now and on average, throttling, fan, power profile, update yes/no, programs
  with the most memory, and a one-line assessment. No window titles, names or files in it, so
  you can paste it straight to Claude. Same report in the terminal: `heat-report`
  (or `hitze-bericht`).
- The message now stays until you close it, so it can still be clicked.

## 2026-12-07 – Version 5.18: weather: noon, afternoon, evening and a 3-day view

- The weather widget now has a switch under the current weather: "Heute" shows noon
  (12:00), afternoon (16:00) and evening (20:00) with symbol, temperature and rain
  chance; "3 Tage" shows the same three times for today, tomorrow and the day after;
  "7 Tage" is the old week view. After 21:00 "Heute" already shows tomorrow.
- Same in the GNOME weather menu. Still never shows the place.

## 2026-12-07 – Version 5.17: new dock, Android menu, Ironbeam warning for your other PC

**Dock: new order with dividers, real Sierra Chart icon**

- Dock order (left to right, after the start menu): Wave, Dolphin, Brave, Claude | Thunderbird, Bitwarden |
  Ironbeam, Sierra Chart, Volland | Ferdium, X, FreeTube, Android apps, Kindle, Spotify.
  The `|` are fine dividers: write `"abstand-1"`, `"abstand-2"`, ... into `dockProgramme`
  (KDE only; a click on a divider does nothing, they are hidden in the start menu).
- Obsidian, Audible and Spectacle are no longer pinned (still installed, Meta key + type
  the name). Claude also keeps its icon next to the clock (it runs in the background).
- Sierra Chart keeps its own icon from the config (blue with candles). The icon inside the
  .exe is only a globe; the copy older versions took from it is removed once.

**Android menu next to the clock**

- New **Android menu** (green app grid next to the clock, like the Proton and Spotify menus;
  on GNOME top right): one click shows ALL installed Android apps with their own icon
  (Kindle, Audible, everything from the Play Store). Click starts the app, Android boots
  by itself if needed. New apps show up on their own. The last tile "Play Store" opens the Play Store to install more apps.
  Android's own system apps (Settings, Files, Clock ...) stay out. Switch: `androidMenue`.
- The same menu is also in the dock ("Android-Apps", opens as a small window at the mouse,
  click again closes it). Starter name for the dock: `android-apps`.
- Dock: "Android-Apps" right after FreeTube, Kindle stays in the dock as well. Audible is no
  longer in the dock, it lives in the Android menu (still in the start menu and as `audible`).
- The menu only reads files when it opens (`android-apps`), nothing runs in the background.

**Warning when Ironbeam is open on your other PC**

- New background service `ironbeam-nachbar`: the PCs in your home network tell each other
  every 10 seconds whether Ironbeam is open and online there (LAN and WLAN both work).
  You get a message when Ironbeam is connected or closed on the other PC, and an urgent
  warning when it runs on both at once. Starting Ironbeam also warns if it is still open on
  the other PC.
- For a Windows PC: `windows/ironbeam-melder-einrichten.cmd` (double-click once, no admin).
  Guide: `anleitung/18-ironbeam-zweiter-pc.md`. Switch: `ironbeamNachbar`.
- Honest limit: the PC sees "Ironbeam open with internet connections", which almost always
  means logged in, but only Ironbeam's server knows for sure.

## 2026-12-07 – Version 5.16: Thunderbird remembers mail passwords

- Thunderbird may save your mail passwords again (it was switched off because passwords
  belonged in Bitwarden). Tick "Use Password Manager to remember this password" once when it
  asks. They stay in your Thunderbird profile (~/.thunderbird) on the encrypted disk. That
  folder is not part of the config, so it never goes to GitHub.
- Thunderbird's menus are in German now (they were English).

## 2026-12-07 – Version 5.15: 136 dynamic wallpapers, new one every 30 minutes

- **136 dynamic wallpapers** instead of 12: a large collection (landscapes, cities, rooms,
  graphics), GNOME and KDE day/night pairs. Pictures with logos or mascots of other systems are
  left out, names are neutral. All are built once at 4K (download about 850 MB, takes a few minutes).
- New default `dynamischerHintergrund = "Zufall";`: a different dynamic wallpaper every
  `hintergrundDiashowMinuten` minutes (30), same on all screens. Mojave is left out of the rotation.
- `wallpaper-dynamic Zufall` picks one at random right away, `wallpaper-dynamic list` shows all.

## 2026-12-07 – Version 5.14: Meta+Ctrl+V types passwords into any Android field

- The clipboard reaches Android (`android-clipboard-push --test` says OK), but some fields,
  like the Kindle/Amazon login, refuse Ctrl+V. `Meta+Ctrl+V` (`android-paste`) now types the
  clipboard key by key like the real keyboard (ydotool, German layout), so it works in every
  Android field. No more adb and no "allow USB debugging" prompt.

## 2026-12-07 – Version 5.13: CME Liquidity Tool as a mini program next to the clock

- New icon next to the clock (KDE; on GNOME top right): one click opens the CME Liquidity
  Tool in its own small window (WebKit, own profile, nothing in Brave), a second click hides
  it again. Log in once with the free CME account, the login is kept.
- The quantity (QTY / lot size) is set to 100 when the tool opens. The CME page has no link
  option for this, so a small script fills the quantity field once; you can change it as usual.
  Other default: `cmeMenge`. Switch: `cmeLiquiditaet`. Command: `cme-liquidity`.

## 2026-12-07 – Version 5.12: Spotify as a real app, with a Spotify menu next to the clock

- The dock now has the official Spotify app instead of "Spotify Mini" (Brave). It plays
  reliably (its own copy protection, no Widevine setting in Brave needed) and works with a
  free Spotify account. Nothing in Brave's history any more.
- New **Spotify menu** (green icon next to the clock, like the Proton menu; on GNOME top right):
  one click shows cover, title and artist, previous / pause / next, and "open Spotify".
  It talks to Spotify over MPRIS and runs nothing in the background. Switch: `spotifyMenue`.
- "Spotify Mini" (Brave window) stays in the start menu as a fallback (`spotifyMini`).

## 2026-12-07 – Version 5.11: Proton apps without Brave, desktop helpers on GNOME, recording menu

- Proton menu: apps no longer open in Brave. Lumo is the real Lumo desktop app (built from
  Proton's source code, with the "Quick ask" mini window). Calendar, Drive, Docs, Sheets,
  Meet and Wallet open in the "Proton window": a small WebKit window with its OWN profile,
  so nothing lands in Brave's history. One login for all Proton apps. Mail too, unless
  `protonMailApp = true` (official app, paid plan). Proton apps also appear in the start menu.
- GNOME devices now get the same helpers as KDE: weather (top bar, never shows the place),
  the command note (commands, to-dos, shortcuts, notes, trades) and the recording menu.
  The calendar link goes into GNOME's own calendar (clock menu, Calendar app, reminders):
  enter it once with `calendar-link`.
- New recording menu next to the clock (KDE and GNOME), replaces the Kooha window on the
  desktop: record screen or area/window, PC sound, microphone, stop after 5 minutes, open
  last recording, "share with link" (Loom). Uses gpu-screen-recorder (graphics card does the
  work). Command: `screen-record`. Spectacle shortcuts and trade recording stay.
- Switches: lumoApp, protonMailApp, aufnahmeMenue (kooha is now off).

## 2026-12-07 – Version 5.10: config-update also takes new versions from GitHub

- `config-update` now first looks at GitHub. If GitHub has a newer version than every ZIP in
  Documents/Downloads (and this PC has no commits of its own), it takes it straight from
  GitHub, builds and switches. No ZIP download needed any more. Your private files
  (persoenlich.nix, geraete/, hardware/) are never touched.

## 2026-12-07 – Version 5.09: Notes tab: one click to connect the phone, faster sync

- Not logged in to Standard Notes yet: the blue status bar of the Notes tab now says
  "Nicht mit dem Handy verbunden · hier klicken". A click opens the login
  (notes-connect) in a terminal; after that the sync starts by itself.
- The hint under the tabs says whether the notes also go to the phone.
- Changes are sent 3 seconds after typing (was 20). A click on the status syncs now,
  or shows the error message if the last sync failed.

## 2026-12-07 – Version 5.08: desktop clocks without a gap

- The remaining clocks (New York, London, Panama) are set once more evenly and centred, also
  when the Berlin clock was already removed by hand. Positions are saved afterwards. By hand
  any time:  `clocks-align`

## 2026-12-07 – Version 5.07: safe updates, no crash messages at login

- `config-update`, `system-apply` and `system-update` keep running when the terminal window
  closes or crashes (it happened in Wave after 9 s): the build ignores the hang-up signal and
  all output also goes to ~/.local/state/nixos-config/letzter-befehl.log.
- Git safety net (werkzeuge/git-hooks, installed by every update): no commit can contain
  persoenlich.nix, geraete/, hardware/ or your login name (einstellungen.nix always stays at
  "nutzer"), and no upload starts if private words are in the commits. Older versions of
  system-apply wrote your login name into einstellungen.nix; that can no longer reach GitHub.
- Monitors: the monitor setup waits for KDE, only sends settings that really change and no
  longer produces "service crashed" messages from kscreen-doctor at login.
- Espanso no longer shows "Espanso is running!" at every login.

## 2026-12-07 – Version 5.06: Audible in the dock

- New dock icon "Audible" and command `audible`: the Android Audible app. First click opens
  the Play Store at Audible to install it, after that it starts directly.
- New `android-start package.name`: starts any Android app (starts Android first, takes the
  PC clipboard along). Apps with their own dock icon are listed in `androidApps` in
  module/kindle.nix.
- Android windows now group with their dock icon (StartupWMClass waydroid.<package>).

## 2026-12-07 – Version 5.04: Ironbeam starts reliably, and always before Sierra Chart

- Ironbeam (an Electron app) crashed under Wine with "A JavaScript error occurred in the main
  process: Error: open EBADF … getStderr". Cause: its output went into a pipe (our log), and
  Wine hands Electron a broken handle for it. Ironbeam and its installer now run with input
  and output on /dev/null, the known Wine workaround.
- That crash also blocked Ironbeam's own update ("IRONBEAM cannot be closed"). Without the
  crash, the updater can close Ironbeam normally. `ironbeam-install` closes a hanging
  Ironbeam first. New command `ironbeam-stop` closes Ironbeam completely.
- A second click on Ironbeam no longer starts a second copy.
- Ironbeam is now in the autostart, before Sierra Chart. Starting Sierra Chart also opens
  Ironbeam if it isn't running, with the note "First log in to Ironbeam", because Sierra Chart
  can only connect after the daily Ironbeam login.

## 2026-12-07 – Version 5.03: Sierra Chart no longer reopens by itself

- Sierra Chart kept reopening after you closed it. Cause: the autostart service restarted it
  "on failure", and under Wine Sierra Chart often ends with an error code even when you close
  it normally (or with `sierrachart-stop`). It now starts once after login and never restarts
  by itself. If it really crashes, the PC watchdog tells you.
- `sierrachart-stop` also stops the autostart service.

## 2026-12-07 – Version 5.02: desktop clocks without Berlin, centred again

- The Berlin clock is removed from the desktop (German time is already in the panel).
  New York, London and Panama stay and are put in one row, same size, centred on
  their screen; the result is saved. `clocks-align` now also prints the numbers it used.

## 2026-12-07 – Version 5.01: your machines stay private

- `geraete/` and `hardware/` are now PRIVATE like `persoenlich.nix`: only on your PC and in
  your ZIP, never on GitHub. GitHub only has templates in `vorlagen/` (pc, laptop, tablet).
- Your login name moved to `persoenlich.nix`; `einstellungen.nix` only has the neutral `nutzer`.
- Docs and the whole GitHub history no longer name machine models, monitors, disks or the
  login name. The upload check blocks disk IDs and a private word list
  (`geraete/privat-woerter.txt`).
- `config-update` moves everything over by itself, your real hardware files stay untouched.

## 2026-12-07 – Version 5.00: choose Plasma or GNOME per machine

- Every machine file (geraete/<gerät>.nix) now explains the choice at the top:
  `desktop = "plasma"` (same as "kde"), `"gnome"` or `"cosmic"`.
- New command `desktop-switch`: shows the current desktop; `desktop-switch gnome` or
  `desktop-switch plasma` changes it and applies the system (back to the old one if
  it fails). Log out and in once afterwards.

## 2026-12-07 – Version 4.99: PC watchdog: heat warning and Sierra Chart watchdog

- New small background service `system-waechter` (checks every 20 seconds, only reads).
- Heat: notification when the CPU reaches 92 °C (hitzeWarnungAb), naming the program
  that uses the most CPU, at most every 10 minutes, and once when it is cool again.
- Sierra Chart: notification when it ended or crashed (urgent if a position was open),
  when it stops answering, and when no new price data arrives for 3 minutes although
  data was flowing before and the futures market is open.
- `sierrachart-stop` tells the watchdog that the stop was intended.
- Switches: hitzeWarnung, hitzeWarnungAb, sierraWaechter.

## 2026-12-07 – Version 4.98: align the clocks exactly, keep widget positions

- `clocks-align`: puts all desktop clocks in one row with the same size, the same
  distance from the top and the same gaps, centered on their screen. Optional:
  `clocks-align 30 40` = 30 px gap, 40 px from the top. Saves the result.
- `desktop-save-layout`: remembers where every desktop widget is (stays on this PC).
  If a later config update moves or adds something, your positions are put back.
  `desktop-restore-layout` puts them back by hand.

## 2026-12-07 – Version 4.97: Proton menu on GNOME too

- The Proton menu now also works on GNOME devices (GNOME 48 to 51) as a small
  GNOME Shell extension: icon at the top right, same apps, same "copy Meet link"
  button. The config picks the right one by itself: KDE devices get the Plasma
  widget, GNOME devices get the extension (pakete/proton-menue-gnome). Same switch
  `protonMenue`. On GNOME the Meet link is stored in dconf, only on that PC.
- Both versions now say "Inoffiziell, kein Produkt von Proton AG". Own icons, no
  Proton logos.

## 2026-12-07 – Version 4.96: Wave buttons for performance and GPU

- Two new buttons in Wave's right bar (added only if missing, your layout stays):
  "Leistung" opens btop (CPU, RAM, temperature, processes), "GPU" opens nvtop
  (graphics load, also per program). Nothing runs until you click a button.

## 2026-12-07 – Version 4.95: no false GitHub alarm when GitHub is newer

- When GitHub already has newer versions than this PC (Claude uploaded them) and the PC
  has no changes of its own, the update now says "GitHub is already up to date (even
  newer than this PC)" instead of the red "GitHub upload STOPPED".

## 2026-12-07 – Version 4.94: experiment: Notes tab syncs with Standard Notes

- The "Notizen" tab of the command note can sync with one Standard Notes note called
  "PC-Notizblock", so the text is on the phone too. Turn on with
  `notes-sync-on`, log in once with `notes-connect`, turn off with `notes-sync-off`.
- Only that one note is touched and nothing is ever deleted. If PC and phone both
  changed, both versions are kept. An empty tab never overwrites the note. Overwritten
  versions are kept in ~/.local/state/nixos-config/notizen-sicherung.
- Uses sn-cli (pakete/sn-cli.nix, built from source, only when the switch is on).
  Not yet tested against the real Standard Notes server.
- Switch: notizenAbgleich.
- Switched ON by default (always connected). Log in once with `notes-connect`.

## 2026-12-07 – Version 4.93: Proton menu next to the clock, Standard Notes

- New small tray icon next to the clock. A click opens a compact menu (like the Wi-Fi
  one) with the Proton web apps: Mail, Calendar, Drive, Docs, Sheets, Meet, Lumo, Wallet.
  A button copies your permanent Meet room link to the clipboard; the link is pasted
  once into the menu and stays on this PC only. Nothing runs in the background.
- Standard Notes desktop app installed (notes on PC and phone).
- Switches: protonMenue, standardNotes.

## 2026-12-07 – Version 4.92: own weather and calendar widgets

- Weather widget without any place name (safe for streaming): temperature, symbol,
  feels-like, wind, humidity, 7 days. Data from Open-Meteo, no account. The place is
  typed once into the widget and only stored roughly (about 10 km), on this PC only.
  It replaces the KDE weather widget.
- Calendar widget for Proton Calendar: day, week and list view, reminders as KDE
  notification with sound. Read-only via the calendar share link (needs a paid Proton
  plan); "+ Termin" opens Proton Calendar. The link is pasted into the widget and
  stays on this PC only.
- Switches: wetterWidget, kalenderWidget.

## 2026-12-07 – Version 4.91: Android: plain Ctrl+V, Android stays out of the way

- Ctrl+V in Android apps: new user service `android-zwischenablage` puts every text you copy
  on the PC (e.g. a Bitwarden password) straight into Android's clipboard (Waydroid's
  vendor.waydroid.clipboard service). Kindle also takes the current clipboard when it starts.
  Check with `android-clipboard-push --test`. Meta+Ctrl+V stays as a fallback.
- Performance: Android only gets a small CPU share when the PC is busy (cpu.weight 20) and at
  most 4 cores, set by the `android-bremse` timer. Android sleeps 1 minute after the last
  Android app closes and is stopped completely after 15 minutes of sleep (frees the RAM).
- anleitung/17-kindle.md: banking apps (Revolut, Sparkasse, S-pushTAN) don't run in Waydroid
  (device integrity checks); use the banks' web banking, pushTAN stays on the phone.

## 2026-12-07 – Version 4.90: changed desktop widgets show up right away

- After system-apply / config-update the desktop shell restarts by itself when one of
  our own widgets (command note) changed. Windows stay open. Before, the old widget
  stayed visible until the next login.
- Command: `widgets-reload --immer` restarts the desktop shell by hand.

## 2026-12-07 – Version 4.89: Spotify Mini instead of the full Spotify app

- New switch `spotifyMini` (on): the Spotify web player in a small window (420x720,
  opens at the mouse), pinned in the dock. Search, playlists and playback, works with
  a free account too. The full Spotify app is off (`spotify = false`).
- Next/previous/pause: media icon bottom right in the panel (now always visible)
  and the media keys on the keyboard.

## 2026-12-07 – Version 4.88: no false "UNCHANGED" alarm after an update

- If the new system is running but a background service like fwupd-refresh fails
  (e.g. because polkit restarts at that moment), system-apply/config-update now say
  so honestly: "The new system IS running", name the service, and still finish
  (commit + GitHub upload). Before, it wrongly said "Your running system is UNCHANGED".

## 2026-12-07 – Version 4.87: command note gets a "Shortcuts" tab, uses less memory

- New tab "Shortcuts": all keyboard shortcuts (recording, translating, programs,
  windows, Sierra Chart) moved out of "Befehle", grouped and searchable.
- Trades tab: today's summary shows average and longest trade duration, every trade
  shows "Dauer" in bold.
- Less memory: the notes and trades tabs are only loaded while they are open; the
  trade list is only read (every 10 s) while the trades tab is open. Idle CPU: 0 %.

## 2026-12-07 – Version 4.86: GitHub in the Brave bookmarks bar, new folder Privacy

- New list `leistenLinks` in persoenlich.nix: single links placed directly in the
  Brave bookmarks bar (one click, no folder). GitHub is the first one.
- Added only once: if you delete it in Brave, it stays deleted.
- New Brave bookmark folder "Privacy": Have I Been Pwned, Mozilla Monitor, KYC Not Me,
  Privacy Guides, Awesome Privacy.

## 2026-12-07 – Version 4.85: command note gets "Notizen" and "Trades" tabs

- New tab "Notizen": free note field that looks like VS Code (dark, line numbers,
  current line, status bar), saves automatically, stays on this PC.
- New tab "Trades": the automatic trade recording now writes every closed trade to
  ~/Videos/Trades/trades.jsonl (symbol, long/short, size, entry/exit price and time,
  duration, ticks, $, best/worst moment, video path). The tab shows today's summary
  and each trade with a play button for the video, a comment field and "nach Plan".

## 2026-12-07 – Version 4.84: Haruna instead of VLC

- VLC is replaced by Haruna, KDE's own video player (built on mpv): fits the desktop,
  lighter, nicer. It opens all videos and audio files by default (Dolphin double-click,
  Spectacle/Kooha recordings).

## 2026-12-07 – Version 4.83: new command note with copy buttons and to-dos

- The yellow sticky note "Wichtige Befehle" is replaced by an own small desktop widget
  (QtQuick only, no browser engine): same place, same size, same commands and keys.
- Every command is a numbered button: one click copies it to the clipboard.
- Keys are shown as keycaps, sections have underlined headings and can be folded.
- Search field at the top, and "Meine To-dos" to tick off own tasks (saved).
- The old note text stays as a file in ~/.local/share/plasma_notes.

## 2026-12-07 – Version 4.82: Android apps: keyboard, passwords, more apps

- New `android-fix` (runs once by itself on the next Kindle click): on-screen keyboard off,
  German layout for the real keyboard (Y/Z and symbols were US before, so passwords came out
  wrong), Android in German.
- New `Meta+Ctrl+V` / `android-paste`: types the clipboard (e.g. a Bitwarden password) into the
  Android field you clicked, for when Ctrl+V doesn't reach Android.
- New `android-install file.apk`, and double-clicking an APK in Dolphin installs it. Apps from
  the Play Store appear in the start menu by themselves.
- anleitung/17-kindle.md: more Android apps, Bitwarden autofill inside Android, comparison with
  other distributions (they all use Waydroid too).

## 2026-12-07 – Version 4.81: Sierra Chart installs without the installer window

- The Sierra Chart installer failed under Wine ("Failed to open the file …
  Windows error code 3"). Sierra Chart is now installed from Sierra Chart's official
  Zip Installer: the newest `SierraChartXXXX.zip` is downloaded and unpacked into
  `C:\SierraChart`. No installer window, nothing to click. Sierra Chart recommends the zip
  for Wine/Crossover.
- If the download fails, the zip page opens in the browser; a zip in Downloads is used.
- Drive Z: in the Sierra Chart Wine environment points back to the Linux root (the
  4.69 workaround did not help). A half-finished folder from earlier attempts is moved
  aside as `SierraChart.unvollstaendig-<date>`.
- Guide: set "Use Single Network Receive Buffer for Linux Compatibility" = Yes once
  (Sierra Chart requires it under Linux/Wine).
- Clicking Sierra Chart while it already runs no longer starts a second copy; a message
  says it is running. New command `sierrachart-stop` closes hanging, invisible parts.
- Wine errors and the exit code of Sierra Chart now go into the log (`trading-log`).

## 2026-12-07 – Version 4.80: one wallpaper for all screens, clocks centered

- Change the wallpaper on one screen (right-click → wallpaper) and it applies to all
  screens within a few seconds, including the dynamic wallpaper and its settings.
- The world clocks at the top move once to the horizontal middle of their screen.

## 2026-12-07 – Version 4.79: Kooha back on the desktop

- Kooha (screen recorder) is back. It starts with the PC and lies on the desktop like the
  trash, sticky note and calculator: top left under the calculator, all other windows
  above it, not in the taskbar (Meta+D shows the desktop). Movable.
- Recordings are renamed to `Date_Time_Kooha` (e.g. `7.12.26_04:35_Kooha.mp4`).
- Spectacle shortcuts and trade recording stay unchanged.

## 2026-12-07 – Version 4.78: only one Kindle, quieter notifications

- The Kindle web app (read.amazon.de) is gone from the dock and start menu. Only
  "Kindle (mit PDFs)" stays: it shows all bought books and your own PDFs.
- Notifications disappear by themselves after 6 seconds.
- Virtual network interfaces (Waydroid, Docker, VMs) are no longer handled by
  NetworkManager, so "Kabelgebundene Verbindung 1 wurde deaktiviert" stops repeating.

## 2026-12-07 – Version 4.77: network monitor for trading

- New command `net-watch` and Wave button "Netz": every second ping to the router and
  the internet (green/yellow/red), plus download and upload. `net-watch HOST` pings a
  host of your choice (e.g. your broker's server). Uses almost no resources.

## 2026-12-07 – Version 4.76: Sierra Chart and Ironbeam no longer stop silently

- Ironbeam never started on the first click: the search for the program file stopped
  the script silently when the Wine environment did not exist yet. Fixed.
- Sierra Chart: when the installer download failed, the fallback search stopped the
  script silently. Now a clear message appears and the download page opens in the
  browser (save the installer in Downloads, click again).
- All Sierra/Ironbeam commands log every step (`*-trace.log`) and show a visible
  message if anything stops. `trading-log` never stops halfway and includes the traces.
- Own icons for Sierra Chart and Ironbeam in the dock; after installation the real
  program icon is taken from the .exe.
- Wave buttons: X shows the real X logo, Claude a star (Wave only knows Font Awesome
  icons, there is no Claude logo), Claude Chat a terminal symbol.

## 2026-12-07 – Version 4.75: Obsidian = one place for everything Claude, folders, zip-cleanup

- The Obsidian vault (`Dokumente/Obsidian`) is the one place for everything Claude:
  `Claude-Chats`, `Claude-Projekte`, `Claude-Gedächtnis`, plus new `Claude-Artefakte`,
  `Claude-Exporte` and a link to `Mini-Programme`. Nothing is overwritten, stays private.
- `claude-export-import` keeps the original ZIP in `Claude-Exporte`.
- New command `folders`: what lives where, plus a tree of Dokumente.
- New command `zip-cleanup`: old nixos-config ZIPs to the trash, the newest 3 stay.

## 2026-12-07 – Version 4.74: Claude in Wave, limited to Dokumente

- `claude` typed in any terminal (Wave, Konsole) only works in `Dokumente` and the
  Sierra Chart folder. Started anywhere else (e.g. the home folder), it switches to
  `Dokumente` by itself, so Claude never sees the whole PC.
- New Wave button "Claude Chat": opens Claude Code in a Wave block.
- `terminal-claude` started inside Wave runs Claude right there instead of a new window.
- Wave web button "Claude" now identifies as a mobile Chrome, because claude.ai
  refused Wave's built-in browser ("browser could not be verified").

## 2026-12-07 – Version 4.73: Kindle with your own PDFs

- Kindle for Web (read.amazon.de) never shows personal documents ("Send to Kindle" PDFs), and
  Kindle for PC is discontinued since June 2026. New: the real Android Kindle app in Waydroid,
  in its own window, with books AND documents, like the Kindle itself (`kindleApp = true`).
- Dock: "Kindle (mit PDFs)". First click opens a guided one-time setup (`kindle-setup`):
  downloads Android (~1 GB), adds the ARM translator (libhoudini), registers with Google once,
  installs Kindle from the Play Store.
- New `kindle-usb`: copies PDFs straight from a Kindle on the USB cable to
  `Dokumente/Kindle-Dokumente` (works right away, no account).
- The Kindle web app stays as it is.

## 2026-12-07 – Version 4.72: sticky note really updated

- Cause found: the old note was only searched on the desktop of screen 1. On a
  multi-monitor setup it can sit on another screen, so it was never replaced.
- Now the text file of the old note (`~/.local/share/plasma_notes`) is overwritten
  directly. Plasma reloads it immediately, on every screen. Old text stays as `.alt`.
- Note is enlarged to fit, more commands and KDE shortcuts on it.
- New command `desktop-log` for diagnosis.

## 2026-12-07 – Version 4.71: translator always reachable, chat translation

- Crow Translate no longer stops at "instance has been rate limited": `translator-repair`
  tests the public Mozhi servers and switches Crow to one that works (at login and every hour).
- Service order: DeepL first, then Google, then Bing. Crow is set to German → English
  (DeepL cannot auto-detect the source language).
- New `Meta+Shift+Y` (`translate-chat`): type German into any chat field (WhatsApp, Telegram,
  Discord, Brave ...), press the keys, the text is replaced with English. Uses ydotool.
- `Meta+Y` uses the same server and falls back automatically.
- Translator icon always visible at the bottom right of the panel. Clicking it opens the
  window right above the panel (where the mouse is), freely resizable.

## 2026-12-07 – Version 4.69: Sierra Chart installer fixed for real

- The Sierra Chart installer always uses Z:\SierraChart (greyed out). In Wine, Z: is the
  read-only Linux root, so every file failed ("Error saving downloaded files"). Now Z: points to
  drive C: in the Sierra Chart Wine environment, so Z:\SierraChart is a writable folder.
- New command `trading-log`: collects the Sierra Chart / Ironbeam install state, logs and the
  output of the last start into `Dokumente/trading-log.txt` and the clipboard.
  `sierrachart-start` and `ironbeam-start` now write everything they print to a log file.

## 2026-12-07 – Version 4.68: FreeTube 403 help, command video

- `freetube-repair` now also clears FreeTube's cache (subscriptions, history and settings stay)
  and explains what to do if error 403 persists. Since mid-November 2026 YouTube blocks
  FreeTube more often (known FreeTube issue #10114, no fix yet).
- New command `video <YouTube link>`: plays the video in mpv with the newest yt-dlp
  (updated once a day), which usually adapts to YouTube changes fastest.

## 2026-12-07 – Version 4.67: Sierra Chart shortcuts on the sticky note

- The sticky note "Wichtige Befehle" gets a section "SIERRA CHART" with your own trading
  shortcuts. They come from the new list `sierraKuerzel` in persoenlich.nix (private), so you
  can change them there. The note renews itself once with the new content.

## 2026-12-07 – Version 4.66: Sticky note with all commands and shortcuts, right away

- The yellow note "Wichtige Befehle" now also lists the keys for screenshots and screen
  videos, dictation, Brave and Sierra Chart, plus `freetube-repair` and `wave-log`.
- It replaces the old note right after `nixos-config-update` (about 30 seconds later), not only
  at the next login. Whenever the cheat sheet changes in a new version, it is renewed once in
  the same place (the previous text is kept as `.alt`). Your own notes are never touched.

## 2026-12-07 – Version 4.65: Wave settings apply right away

- `system-apply` / `nixos-config-update` now apply the Wave settings (X and Claude buttons,
  X as web start page) immediately, not only at the next login.
- Note: a web window that is already open keeps its page. Only new web windows start with X.

## 2026-12-07 – Version 4.64: Wave leaner, wave-log

- Wave keeps only the 3 most recently used tabs in memory (was 10), no transparency or blur
  effects. Your tabs and blocks stay as they are. 0.14.5 is still the newest stable Wave.
- New command `wave-log`: collects Wave's messages and memory use into
  `Dokumente/wave-fehler.txt` and the clipboard, to send to Claude.

## 2026-12-07 – Version 4.63: Claude and X buttons in Wave

- Wave's right bar gets the buttons "X" and "Claude" (web windows with x.com and claude.ai)
  on every machine, missing ones are added, nothing else changes. Wave AI stays available
  (Alt+Shift+A), so you can choose between Wave AI and Claude.

## 2026-12-07 – Version 4.62: Wave web blocks open X

- New web blocks in Wave (and the "web" button) open X instead of the Wave GitHub page,
  search goes to DuckDuckGo. Your tabs and blocks stay as they are.
- Fresh installs: right bar with terminal, CPU + memory, X and Claude.

## 2026-12-07 – Version 4.61: Wave at login, FreeTube in the dock and always up to date

- Wave starts automatically after login and reopens your tabs (`autostart` now knows `"wave"`).
- FreeTube is in the dock again (right side, before Ferdium).
- FreeTube checks for a new version 2 minutes after boot and then every 3 hours
  (before: once a day). The new version is used the next time you open FreeTube.
  Right away: `freetube-repair`.

## 2026-12-07 – Version 4.60: Updates work inside Wave

- Wave no longer runs in a sealed-off AppImage environment. It is unpacked and adapted to
  NixOS directly, so commands in Wave see the real system: `nixos-config-update`,
  `system-apply` and sudo work there now (before: "Unknown machine 'unknown'").

## 2026-12-07 – Version 4.59: Command cheat sheet and safer trash

- The yellow sticky note becomes a cheat sheet "Wichtige Befehle" (update, rollback, help,
  health, log, pc-customize, keys, emergency). It replaces the old note with the four manual
  update steps in the same place (old text kept as `.alt`). The 4.53 attempt did not work.
- Right-click on the desktop trash: "Papierkorb leeren" instead of just "Leeren", and
  "Papierkorb entfernen" is gone (the trash widget is locked). Other widgets stay movable.

## 2026-12-07 – Version 4.58: Wave stays as you set it up

- Your own Wave setup (tabs, terminal, X and Claude blocks, buttons) is never changed by
  `config-update`. Only telemetry and auto-update stay off.
- Fresh installs only: Wave starts plain. No Wave AI button (it would send terminal content
  to a cloud service), right bar with just terminal, X and Claude, web blocks open X,
  search via DuckDuckGo.

## 2026-12-07 – Version 4.57: Zelda emulators

- New switch `spieleEmulatoren` (per device, on for the PC): **Cemu** (Wii U, Breath of the Wild),
  **Ryubing** (Switch, Tears of the Kingdom, maintained Ryujinx fork) and **Eden** (Switch, alternative).
  All three come prebuilt from nixpkgs, nothing is compiled.
- Folders `~/Spiele/Wii-U` and `~/Spiele/Switch` for your own game files.
- Only the emulators are installed: games, keys and firmware come from your own console.
  Guide: anleitung/16-emulatoren.md (where files go, honest performance on Intel-Grafik).

## 2026-12-07 – Version 4.56: More bookmarks private

- Some trading bookmarks and a bookmark folder now live only in the private persoenlich.nix,
  removed from the public example and from the whole GitHub history.
- Privacy check before every upload: links that exist only in your private persoenlich.nix
  stop the upload.

## 2026-12-07 – Version 4.55: Bookmark for this repository

- Brave bookmark "Meine NixOS-Config (GitHub)" in "Meine Lesezeichen" points to this repository.
  Added once, existing bookmarks stay untouched.

## 2026-12-07 – Version 4.54: Dynamic wallpapers

- **Wallpaper follows the sun** (KDE): bright in the morning, dark at night, smooth
  transitions, same picture on all screens. Uses the KDE plugin "Dynamic" (zzag), pinned.
- 12 wallpapers: Mojave, BigSur, BigSur-Grafik, Fuji, Pangong-See, Restaurant, Haus,
  Illustration-38/40/42/43 (Fedora day/night pairs) and Dynamic. Sun position from the time zone.
- Switch: `dynamischerHintergrund = "Mojave";` in einstellungen.nix (`""` = off, back to the
  collection with rotation). Try one right away: `wallpaper-dynamic Fuji`, list: `wallpaper-dynamic list`.
- While it is on, the 30-minute rotation and the slideshow are off.

## 2026-12-07 – Version 4.53: Desktop clocks and "PC anpassen (Claude)"

- New desktop icon **PC anpassen (Claude)** (also in the start menu, command `pc-customize`,
  old name `pc-anpassen`): opens Claude in `Dokumente/Mini-Programme` to write small
  programs and personalize the PC. Claude may read all of `Dokumente` (own scripts live there),
  instructions for Claude in `Dokumente/Mini-Programme/CLAUDE.md` (created once, yours to edit).
- Four labeled clocks on the KDE desktop: New York, London, Berlin, Panama
  (`schreibtischUhren` in einstellungen.nix). Created once, never duplicated.
- The old "UPDATE NixOS" sticky note with the four manual steps is changed to
  `nixos-config-update`, but only if it contains nothing else (original kept as `<file>.alt`).

## 2026-12-07 – Version 4.52: Wave Terminal

- **Wave Terminal** is the main terminal (official AppImage 0.14.5, nixpkgs no longer has it).
  Telemetry and auto-update are off.
- Search `terminal` or `console`: `terminal-wave` / `console-wave` start Wave,
  `terminal-original` / `console-original` start KDE Konsole. The plain "Konsole" entry is hidden.
- Dock: Wave replaces "Terminal + Claude" (still in the menu). Meta+G also arranges Wave.
- Switch: `waveTerminal = false;` brings everything back as before.

## 2026-12-07 – Version 4.51: Cleaned history is taken over automatically

- When Claude removes private data from the GitHub history, the next `config-update`
  switches this PC to the clean history by itself (files stay, the old local history is kept
  as a branch and never uploaded). Before, the upload stopped with "private data found".

## 2026-12-07 – Version 4.50: Webmail link private, safer config-update

- The webmail bookmark is removed from the public example file and from the whole
  GitHub history. It lives only in the private persoenlich.nix.
- Privacy check before every upload also blocks webmail links.
- `config-update` picks the ZIP with the HIGHEST version, not the newest file. An old
  copy in Documents can no longer roll the system back. Older ZIP → nothing happens.
- README: CI badge links to the workflow page, English overview of the German guides.

## 2026-12-06 – Version 4.49: One command for every new version

- `config-update` (new long name `nixos-config-update`) does everything by itself: finds the
  newest config ZIP anywhere in Documents or Downloads (also subfolders and names like
  `nixos-config (2).zip`), imports it, applies it and uploads to GitHub. No yes/no question,
  only the password. It only asks if the ZIP is older than the installed version.
- New versions from Claude now build directly on top of the GitHub history (no merge commits).

## 2026-12-06 – Version 4.48: English commands, Volland, full GitHub history

- **All commands have English names**, e.g. `system-anwenden` → `system-apply`,
  `config-uebernehmen` → `config-update`, `system-zurueck` → `system-rollback`.
  The old German names keep working. Full list: COMMANDS.md.
- Command output, help (`system-help`) and menu entries are in English.
- **Volland** in the dock as a web app (no desktop app exists).
- **GitHub shows every step:** the ZIP carries the version history, `config-update` takes it over
  and every change is uploaded as its own commit (authored by the GitHub account, noreply address).
  The old one-commit snapshot on GitHub is replaced once.
- **Privacy check before every upload:** Mega links, forum member numbers, private e-mail
  addresses, Claude memory exports, archives and notes stop the upload. persoenlich.nix stays private.
- Every upload ends with a clear line: uploaded (with link), already up to date, or failed with the reason.
- `system-apply` shows the config version and hints at `config-update` when nothing changed.
- COMMANDS.md replaces BEFEHLE.txt.

## 2026-12-05 – Version 4.47: Sierra-Chart-Installation repariert

- Der Installer schlug Z:\SierraChart vor (Linux-Wurzel, nicht beschreibbar) und brach bei 14 %
  ab („Error saving downloaded files“). Er startet jetzt von Laufwerk C:, Ziel ist C:\SierraChart.
- Halbfertige Installationen werden beiseite gelegt, der nächste Klick beginnt sauber.
- Ironbeam-Installer startet ebenfalls von C:.

## 2026-12-05 – Version 4.46: Schlankes Dock, Rettungs-Stick, README-Notfallteil

- Dock: nur noch 11 Symbole (Dateien, Terminal, Bitwarden, Brave, Claude, Sierra Chart,
  Ironbeam, Ferdium, Thunderbird, Obsidian, Spectacle). Laufende Programme erscheinen
  auf ihrem Symbol statt als zweites Symbol daneben.
- Web-Apps sparsamer: Brave-Speichersparmodus an (Hintergrund-Tabs und Web-Apps schlafen).
- `rettungsstick-bauen`: eigener Rettungs-Stick mit deutscher Tastatur, Firefox öffnet
  RETTUNG.md auf GitHub, Symbol „Passwort retten“ (repariert auch einen geänderten Anmeldenamen).
- README: Abschnitt „Rescue and critical points“. RETTUNG.md: Abschnitt „fremder Name“.
- Neue Einstellung `githubSeite`.

## 2026-12-05 – Version 4.45: Config-ZIPs in Dokumente

- Neuer Ordner `Dokumente/NixOS-Configs` (wird automatisch angelegt).
- Neuer Befehl `config-uebernehmen`: nimmt die neueste nixos-config.zip von dort
  (oder aus Dokumente/Downloads), übernimmt sie und wendet sie an. Ein Befehl statt drei.

## 2026-12-05 – Version 4.44: Anmeldung sicher, Rettungs-Anleitung

- Anmeldebildschirm: NumLock immer an, Tastatur fest Deutsch.
- Neuer Befehl `notfall-zugang`: einmal ein Notfall-Passwort setzen. Damit lässt sich
  bei Strg+Alt+F2 das normale Passwort neu setzen, ohne USB-Stick.
- RETTUNG.md: alle Rettungswege Schritt für Schritt (Passwort, kaputtes Update,
  Festplatten-Passwort, Konfiguration neu holen), auch auf GitHub.
- Übersetzer: keine „Piper Voice Models Not Found“-Meldung mehr (Vorlesen über Mozhi).

## 2026-12-05 – Version 4.43: Schutz für die Anmeldung

- `system-anwenden`/`-testen`/`-update` prüfen vor dem Bauen: Steht in einstellungen.nix ein
  anderer `benutzername` als dein Anmeldename, wird er sofort richtiggestellt. So kann NixOS
  deinen Benutzer (und damit sein Passwort) nie mehr entfernen.
- Fehlt persoenlich.nix, wird abgebrochen statt still die Beispiel-Datei zu nehmen.
- `zip-uebernehmen.sh` nimmt den Anmeldenamen vom angemeldeten Benutzer, nicht aus der Datei.

## 2026-12-05 – Version 4.42: Bereit für GitHub

- README auf Englisch: komplette Beschreibung aller Programme und Einstellungen.
- persoenlich.nix ist privat (.gitignore). Gebaut wird trotzdem damit (path:-Flake).
  Öffentlich ist persoenlich-beispiel.nix (gleiche Lesezeichen ohne Mega-Links und NexusFi-Profil).
- `system-sichern` lädt nur einen Schnappschuss der Dateien hoch, nie den alten Verlauf.

## 2026-12-05 – Version 4.41: Brave-Startseite

- Brave öffnet beim Start den Bitcoin-Chart von cointrader.pro, Haus-Knopf ebenso
  (`braveStartseite` in persoenlich.nix). Normale Einstellung, keine Richtlinie.

## 2026-12-05 – Version 4.40: Meta+G ordnet Fenster an

- Meta+G: Brave links volle Höhe, Spotify rechts oben, Konsole rechts unten (Hauptmonitor).
  Anpassbar über `fensterAnordnung` in einstellungen.nix.

## 2026-12-05 – Version 4.39: Spectacle statt Kooha, automatische Trade-Aufnahme

- Kooha raus. Aufnehmen von Hand mit Spectacle (Meta+Umschalt+R), Videos/Datum_Uhrzeit_Aufnahme.
- Neu: automatische Trade-Aufnahme. Offene Position in Sierra Chart → unsichtbare Aufnahme des
  Hauptmonitors (gpu-screen-recorder), flat → Stopp. Videos/Trades/Datum_Uhrzeit_Trade-N.mp4.
  Sierra Chart einmal einstellen: anleitung/06.

## 2026-12-05 – Version 4.38: Übersetzen jetzt auf Meta+Y

- Meta+T gehört in KDE dem Kachel-Raster-Editor und hat sich mit dem Übersetzen überschnitten.
  Markierung übersetzen ist jetzt **Meta+Y**. Anleitung 15: Raster reparieren, wenn Platz leer bleibt.

## 2026-12-04 – Version 4.37: Englisch lesen mit Übersetzung

- Meta+T übersetzt markierten Text überall (Okular, Brave, Foliate) ins Deutsche, Anzeige oben rechts.
- Foliate als E-Book-Leser (Standard für EPUB/MOBI), mit Übersetzen beim Markieren.

## 2026-12-04 – Version 4.36: Passwort am Anfang, NexusFi-Symbol für Ferdium

- `system-anwenden` und `system-update` fragen das Passwort gleich am Anfang und halten es
  gültig, bis sie fertig sind. Vorher lief die Passwortabfrage nach langem Bauen ab.

- Symbol nexusfi.png landet in Bilder/Symbole. Anleitung 08: NexusFi als Ferdium-Reiter anlegen.

## 2026-12-04 – Version 4.35: Obsidian mit Claude-Gedächtnis

- Obsidian im Dock, Tresor Dokumente/Obsidian (Claude-Gedächtnis, Claude-Chats, Claude-Projekte).
- `claude-export-uebernehmen`: claude.ai-Datenexport oder Gedächtnis-ZIP in Notizen umwandeln.
- `claude-gedaechtnis`: Claude im Tresor starten, liest alle Notizen.

## 2026-12-04 – Version 4.34: Mini-Übersetzer

- Neu: Crow Translate als Symbol unten rechts (Deutsch ↔ Englisch automatisch, DeepL wählbar).
  Startet bei der Anmeldung, ohne Fenster.

## 2026-12-04 – Version 4.33: Haftnotizen, Papierkorb, Taschenrechner, BEFEHLE.txt

- KDE: Haftnotiz, Papierkorb und Taschenrechner auf dem Hintergrund des Hauptmonitors (einmalig).
- Neu: BEFEHLE.txt mit allen Befehlen und kurzer Erklärung. `system-hilfe` verweist darauf.

## 2026-12-04 – Version 4.32: Kindle

- Kindle als App im Dock (Amazons Kindle-Leser im eigenen Fenster, eine Linux-App gibt es nicht).
- Lesezeichen „Send to Kindle“ im privaten Ordner.

## 2026-12-04 – Version 4.31: Ordner Books und Whitepapers

- In „Dokumente“ werden die Ordner „Books“ und „Whitepapers“ angelegt (nur wenn sie fehlen).
  Weitere Ordner: Liste `dokumenteOrdner` in einstellungen.nix.

## 2026-12-04 – Version 4.30: Privater Ordner mit Books und Videos

- Privater Brave-Ordner: „Books“ (vorher „Trading-Bücher“) und neu „Videos“ (Mega).
  Steht ein Link schon in Brave, wird er nicht doppelt angelegt.

## 2026-12-04 – Version 4.29: Ferdium neben Thunderbird

- Dock: Ferdium direkt neben Thunderbird. Signal, Threema und Vesktop nicht mehr im Dock
  (weiter installiert, im Startmenü). Was die Konfiguration früher ins Dock gelegt hat, verschwindet
  jetzt auch wirklich, deine eigenen Einträge bleiben.

## 2026-12-04 – Version 4.28: WhatsApp und Telegram nur noch in Ferdium

- ZapZap (WhatsApp) und Telegram Desktop entfernt, beides läuft in Ferdium.

## 2026-12-04 – Version 4.27: Hintergrundbilder aussortiert

- Alle NixOS-Logo-Bilder, KDE-Fotos und dunklen/tristen Bilder sowie sechs Illustrationen entfernt.
  Sie tauchen weder in der Auswahl noch im Wechsel auf.

## 2026-12-04 – Version 4.26: Arbeitsfenster, Headset-Symbol für KDE

- Neu: **Arbeitsfenster** im Dock und auf Meta+A. Ein Brave-Fenster mit den Tabs Terminal,
  Claude, Notizen und X. Terminal über ttyd, nur lokal, mit Passwort und Herkunftsprüfung.
- Neu: Headset-Symbol im KDE-Systembereich (Akku, Chatmix, Mithören, Klang, Lichter, Auto-Aus).
  Startet automatisch. Firmware-Updates weiter nur über G Hub unter Windows.

## 2026-12-04 – Version 4.25: Mega-Ordner „Trading-Bücher“ in privatem Ordner

- Der Mega-Link liegt jetzt in Brave in einem privaten Ordner statt unter Trading.
- Gibt es einen Lesezeichen-Ordner in Brave schon, ergänzt das System nur fehlende Links.
  Was du in Brave löschst, kommt nicht wieder.

## 2026-12-04 – Version 4.24: Notizen im Terminal, Claude im zweiten Reiter

- `notiz` öffnet Notizen im Editor micro (Strg+S, Strg+Z, Strg+C/V, Maus wie in VS Code).
  micro ist auch der Standard-Editor im Terminal.
- Terminal im Dock öffnet zwei Reiter: links normal, rechts Claude.

## 2026-12-04 – Version 4.23: FreeTube immer aktuell, Ordner Entertainment

- FreeTube kommt jetzt als Flatpak und wird täglich aktualisiert (Flathub hat neue Versionen am selben Tag).
  So bleibt es passend zu YouTube. Notfall-Befehl: `freetube-reparieren`. FreeTube ist im Dock ganz rechts.
- Brave: leerer Lesezeichen-Ordner „Entertainment“ in der Leiste.
- Kooha steht fest oben links auf dem Hauptbildschirm und ersetzt OBS im Dock (OBS bleibt installiert).
- Zur Info: Die Konfiguration sperrt keine Seiten (kein DNS-Filter, keine Hosts-Liste, keine Brave-Richtlinien).

## 2026-12-04 – Version 4.22: Ferdium, Ironbeam mit einem Klick, Kooha oben rechts

- Filen und Strawberry entfernt.
- Dolphin (Dateimanager) und Konsole (Terminal) ganz links im Dock.
- Kooha öffnet sich immer klein oben rechts auf dem Hauptbildschirm und bleibt über anderen Fenstern.
  Videos landen im Ordner „Videos“ und heißen automatisch z. B. `4.12.26_20:41_Kooha.mp4`.

- Ferdium: WhatsApp, Telegram und Matrix in einem Fenster, im Dock bei den Messengern
  (statt ZapZap und Telegram im Dock; beide bleiben installiert).
- Ironbeam steht im Dock neben Sierra Chart. Der erste Klick lädt den offiziellen Installer
  (secure.ironbeam.com/downloads/Ironbeam.exe) und startet danach Ironbeam.

## 2026-12-04 – Version 4.21: Nur noch Bitwarden

- Proton Pass entfernt (App, Dock, Anleitungen). Bitwarden ist der einzige Passwort-Manager.

## 2026-12-04 – Version 4.20: Sierra Chart mit einem Klick

- Sierra Chart steht von Anfang an im Dock. Der erste Klick lädt den offiziellen Installer
  (SierraChartFileDownloader.exe von sierrachart.com), richtet Wine ein und startet danach Sierra Chart.
- OnlyOffice im Dock (hinter Sierra Chart).

## 2026-12-04 – Version 4.19: Dock geordnet, Kacheln aus, Loom

- Dock in fester Reihenfolge: links Bitwarden, Proton Pass, Thunderbird, Proton Mail; Mitte Brave,
  Mullvad Browser, Claude, OBS, Loom, Sierra Chart; rechts VSCodium; ganz rechts die Messenger
  (Signal, WhatsApp, Threema, Telegram, Vesktop, X). Eigene Einträge bleiben dahinter.
- Automatisches Kacheln ist standardmäßig AUS (störte beim Einrichten). Meta+Pfeiltasten legen
  Fenster an den Rand wie unter Windows. Wieder an: `fensterKacheln = true;`.
- Loom als Web-App (es gibt keine Linux-App), Loom- und DeepL-Erweiterung per Link in anleitung/08.
- Brave-Lesezeichen: Ordner, die es schon gibt, werden nie mehr überschrieben. Nur fehlende kommen dazu.

## 2026-12-04 – Version 4.18: Proton Mail als Web-App

- Die Proton-Mail-Desktop-App verlangt nach der Testzeit ein Bezahl-Abo. Ersetzt durch Proton Mail als
  Web-App: eigenes Fenster mit Brave, eigenes Symbol, an derselben Stelle im Dock. Kostenlos.
- Doppelte Programme raus: Flameshot (Alt+S macht das schon) und Timeshift (passt nicht zu NixOS).
- Proton Mail bleibt angemeldet (Brave behält Cookies). Brave speichert keine Passwörter
  (einmalig ausgeschaltet, keine Richtlinie). Dock: dazu X und Thunderbird.
- Hauptmonitor: HDR aus (KDE-Fehler mit Intel-Grafik, Panel nur 250 Nits).
- TRIM für die SSD auch durch die Verschlüsselung (hält die SSD schnell).
- Dein Benutzer ist kein „vertrauenswürdiger Nix-Benutzer“ mehr (das war fast Root ohne Passwort).
- Handy (Diktieren): Meta+H schaltet ein/aus.

## 2026-12-04 – Version 4.17: Gleiches Hintergrundbild überall

- KDE: Alle Bildschirme zeigen immer dasselbe Hintergrundbild. Es wechselt alle
  `hintergrundDiashowMinuten` Minuten auf allen gleichzeitig. Sofort wechseln: `hintergrund-wechseln`.
  (GNOME und COSMIC machen das von sich aus schon so.)

## 2026-12-04 – Version 4.16: Große Durchsicht, alles nativ, Brave als Hauptbrowser

- **Alles nativ:** Bitwarden, Proton Pass, WhatsApp (ZapZap), Threema, Discord und Spotify sind normale Apps
  statt Flatpak. Es ist dieselbe App wie in Stufe 1, also nur EINMAL anmelden.
- **Bitwarden-Tresor im Browser war schwarz:** Ursache war die Erweiterung Dark Reader. Weg.
  Bitwarden gibt es nur noch als App (keine Browser-Erweiterung).
- **Helium entfernt.** Brave ist der Hauptbrowser: behält Verlauf, Cookies und Logins, Meta+B, Dock,
  Autostart, Standard-Browser, Web-Apps.
- **Keine Brave-Richtlinien mehr.** Brave ist ganz normal und nicht „verwaltet“. Deine Lesezeichen werden
  einmal als normale Lesezeichen angelegt (Ordner „Meine Lesezeichen“ und „Start“). Erweiterungen
  installierst du selbst, die Liste mit Links steht in anleitung/08-programme.md.
- **Verschlüsseltes DNS entfernt.** DNS kommt wieder vom Router bzw. vom VPN. Alle drei VPNs bleiben.
- **Blockstream App** war eingeschaltet, wurde aber nie installiert. Jetzt dabei (offizielles Programm).
- KDE öffnet nach dem Neustart nicht mehr alle Programme der letzten Sitzung.
- Fenster-Kacheln: KRunner, Bildschirmfoto und Abmelde-Bildschirm werden nicht mehr gekachelt.
- Espanso (Textbausteine) lief unter Wayland nicht und hätte y/z vertauscht. Behoben.
- Dock: Claude, Brave, Bitwarden, Proton Pass, Proton Mail, Sierra Chart.
- Einrichtung prüft nur noch das eigene Gerät (ein Fehler bei einem anderen Gerät bricht nicht mehr ab).
- Claude Cowork: nötiges Kernel-Modul (vhost_vsock) wird geladen.

## 2026-12-04 – Version 4.15: Helium automatisch

- Helium wird jetzt wie alle anderen Programme automatisch installiert (offizielles AppImage 0.22.6.1,
  Prüfsumme fest eingetragen). Steht im Startmenü, Meta+B und Autostart funktionieren sofort. Kein Gear Lever mehr nötig.

## 2026-12-04 – Version 4.14: Aufgeräumt

- KeePassXC, Ente Auth und Ente Photos entfernt (Schalter, Pakete, Anleitungen).

## 2026-12-04 – Version 4.13: Dock, Claude-Symbol, ohne OpenSnitch

- OpenSnitch komplett entfernt. Programm-Firewall standardmäßig aus (Portmaster bleibt wählbar).
- Claude-Symbol: Der Installer sucht das Bild jetzt überall im Paket und setzt es bei jedem Lauf.
- Fest im Dock/in der Taskleiste: Claude, Proton Mail, Bitwarden, Sierra Chart (`dockProgramme`).
  KDE: wird zu den vorhandenen hinzugefügt. GNOME: Dateien, Brave, dann diese.

## 2026-12-04 – Version 4.12: Bildschirmfoto mit Alt+S

- Alt+S auf allen Geräten: Bereich mit der Maus wählen. KDE mit Spectacle, GNOME mit dem eingebauten Werkzeug
  (zuverlässiger unter Wayland als Flameshot). Keine Überschneidung mit anderen Kürzeln der Konfiguration.

## 2026-12-04 – Version 4.11: Fenster kacheln, COSMIC

- Automatisches Kacheln auf allen Geräten (`fensterKacheln`): KDE mit Krohnkite, GNOME mit Pop Shell.
  Gleiche Tasten wie COSMIC (Super + Pfeile, Super + G, Super + Y, Super + O). Wine-Programme
  wie Sierra Chart und alle Dialoge bleiben schwebend. Spickzettel: Anleitung 15.
- Neue Desktop-Wahl `desktop = "cosmic"` zum Ausprobieren (zuerst auf dem Laptop 2).
- `zip-uebernehmen.sh`: neue Version aus der ZIP übernehmen, ohne die Einrichtung zu verlieren.

## 2026-12-04 – Version 4.10: Claude-App-Download repariert

- Claude-Installer: Die signierte Liste `InRelease` gibt es bei Anthropic nicht (Fehler 404).
  Jetzt wird `Release` + `Release.gpg` versucht, sonst wie in der offiziellen Anleitung
  über HTTPS mit Prüfsumme geladen. Bei mehreren Versionen wird sicher die neueste genommen.

## 2026-12-04 – Version 4.9: Anmeldename und zwei Monitore

- USB-Pfade (externe SSD: Sierra-Chart-Sicherung, OBS) folgen automatisch dem echten Anmeldenamen,
  auch wenn er nicht „nutzer“ heißt.
- PC: zweite Monitor-Anordnung für nur Hauptmonitor + Elgato (Hauptmonitor 3440×1440 oben, Elgato darunter).
  Wird beim Anmelden und beim Ein-/Ausstecken automatisch gewählt (Einstellung `monitoreWeitere`).

## 2026-12-04 – Version 4.8: Lesezeichen

- Trading-Ordner: sechs Recherche-Seiten und das NexusFi-Risikomanagement (mit Hinweis: enthält die Mitgliedsnummer).
- Neuer Ordner „AI“ mit Perplexity, Z.ai und Lumo.

## 2026-12-04 – Version 4.7: Installation per Ventoy, mehr Tempo

- Installation ohne GitHub: ISO und `nixos-config.zip` auf den Ventoy-Stick, entpacken, `einrichten.sh`.
  Das Skript legt die Versionsgeschichte selbst an (getestet mit der entpackten ZIP).
- Firmware: UEFI bleibt Standard (alle Geräte, auch Dasharo). Neu als Zusatz: Libreboot, Canoeboot,
  Skulls (`firmware = "bios"`) und Heads (`"heads"`), Anleitung 14.
- Alle Geräte: Updates bremsen nichts mehr (Leerlauf-Priorität), btrfs mit noatime und zstd,
  schnellerer Start, KDE-Dateisuche nur nach Namen, CPU-Microcode.
- PC: Energieprofil „Leistung“ ab Start, `nowatchdog`.

## 2026-12-04 – Version 4.6: Alle CachyOS-Einstellungen

- PC: alle übrigen Einstellungen aus CachyOS-Settings, ohne x86-64-v3-Pakete: ntsync für Wine 11 und Proton,
  NVMe-Scheduler kyber, kleiner Schreibpuffer für USB-Sticks, Audio-Echtzeit, PCI-Wartezeiten,
  Watchdog aus, SATA ohne Stromsparen, Speicherwerte und Systemd-Grenzen wie CachyOS,
  Notbremse bei vollem Speicher (systemd-oomd), Befehl `game-performance`.
- Chaotic-Nyx (LTO/PGO-Pakete) ist eingestellt und darum nicht dabei. Mesa und Wine sind ohnehin aktuell.

## 2026-12-04 – Version 4.5: Einrichtung in zwei Stufen

- Stufe 1: `einrichten.sh` öffnet nach wenigen Minuten Bitwarden, dann Claude, dann Proton Pass,
  Signal, WhatsApp, Telegram, Threema, Discord, Proton Mail und Thunderbird. Dieselben Versionen
  wie im fertigen System, es wird nichts doppelt geladen.
- Stufe 2 baut im Hintergrund das ganze System und meldet sich am Ende. Nach dem Neustart kommen
  die Flatpaks (Bitwarden zuerst) und die Meldung „Alle Programme sind installiert“.
- Vorab eingestellt: Thunderbird (Deutsch, ohne Telemetrie), VSCodium/Cursor, Ghostty.
  Vorlagen werden nur angelegt, wenn sie fehlen, und nie überschrieben.
- Claude-App installiert sich beim ersten Anmelden selbst.
- Neu im Startmenü: „Erste Schritte“, die Checkliste der Anmeldungen, die sich nicht vermeiden lassen.

## 2026-12-04 – Version 4.4: Monitore und Platz

- PC: Monitore genau wie bisher (Hauptmonitor oben, Elgato darunter, Seitenmonitor hochkant rechts), erkannt am Namen.
- Platzbedarf pro Gerät berechnet (Anleitung 02), `einrichten.sh` prüft vorher, ob 60 GB frei sind.

## 2026-12-04 – Version 4.3: PC-Installation

- PC: Startmenü mit GRUB, das Windows auf seiner eigenen Startpartition findet (Einstellung `bootmenue`).
- Anleitung für genau die Festplatten-Aufteilung des PC: nur die CachyOS-Partitionen werden ersetzt.
- `einrichten.sh` warnt, wenn keine Windows-Partition mehr da ist.
- Mauszeiger schütteln (KDE) bzw. mit Strg finden (GNOME).

## 2026-12-04 – Version 4.2: Touch-PC

- Neues Gerät `surface` (Touch-PC): linux-surface-Kernel und iptsd für Touch und Stift,
  dieselben Treiber, die Nobara mitbringt. Grafik `nvidia-alt` für GTX 9xx/10xx (Treiber 580).
- PC: Hacker-Tools, Ventoy und IVPN standardmäßig aus (Einsteiger-sicher).
- GNOME: Weltuhren und Hintergrund-Diashow.

## 2026-12-04 – Version 4.1: Endkontrolle

- Fehler behoben: Änderungen werden jetzt als Benutzer gebaut und nur noch als root eingeschaltet.
  Vorher hätte root den Konfigurationsordner des Benutzers lesen müssen, was Nix ablehnen kann.
  Einrichtung und automatische Updates nutzen dafür `path:`.
- Trading-Lesezeichen (Ironbeam, Volland, NexusFi, TradingView, Bücher) liegen im Ordner „Trading“.

## 2026-12-04 – Version 4: Designs und Effekte

- Viele fertige Designs: Catppuccin, Nord, Dracula, Gruvbox, Tokyo Night, WhiteSur, Colloid, Orchis, Qogir,
  Graphite, elementary, Pop, Sweet. Icons: Papirus, Tela, Colloid, WhiteSur, Qogir, Dracula, Gruvbox. Bibata-Mauszeiger.
- Startmenü „Design wechseln“: Farbschema, Gesamt-Design, Symbole, Mauszeiger per Klick.
- Effekte: KDE mit runden Ecken, Unschärfe, Magischer Lampe, Desktop-Würfel (Wackelfenster wählbar).
  GNOME mit Blur my Shell, Rounded Window Corners, Burn My Windows, Just Perfection, Space Bar.
- Hintergrund-Diashow alle 30 Minuten (KDE), ruhiger Startbildschirm, fastfetch im Terminal.

## 2026-12-04 – Version 2.1: Trading-Alltag

- **Handelszeit** (Mo–Fr, New Yorker Zeit): kein Standby, keine Sperre, „Nicht stören“. Wecker kommen trotzdem durch.
- **News-Wecker**: Alarm 10 Min. vor jedem roten USD-Event im ForexFactory-Kalender, täglich neu geholt.
- **Autostart** Sierra Chart (startet nach Absturz neu), Claude, Helium. Sierra Chart auf festem Bildschirm.
- **Tastenkürzel** (Meta+S Sierra Chart, Meta+B Helium, Meta+Esc nur noch Sierra Chart sichtbar), 3 Arbeitsflächen.
- **Tägliche Sicherung** der Sierra-Chart-Daten auf die externe SSD, **wöchentlicher Gesundheitscheck** (`system-gesundheit`).
- **Automatische Updates** Sa/So 3 Uhr, aktiv erst nach dem nächsten Neustart.
- **OBS** fertig eingerichtet: Szene „Trading“ (Hauptbildschirm eingepasst, Ton, Mikrofon), Szene „Capture-Karte“, verlustfreie Aufnahme.
- Hell/Dunkel nach Tageszeit, Uhren Berlin/Panama/New York, Zwischenablage mit 5 Einträgen.
- **Claude Desktop** jetzt direkt im System (offizielles Anthropic-Paket, Signatur geprüft, Updates montags), ohne Distrobox.
- Bitwarden und Proton Pass als Flatpak in der Sandbox.
- Neu: Spotify, Threema, Espanso (`;trade`), Solanum, Planify, Netz-Test, Audible/OneNote als Web-App, Lesezeichen-Ordner „Trading“.

## 2026-12-04 – Version 2: drei Geräte, CachyOS, alle Programme

- **Drei Geräte** in einem Repository: PC (KDE), Laptop 1 und Laptop 2 (GNOME).
  Gemeinsame Einstellungen + je eine Gerätedatei, die alles überschreiben kann.
- **CachyOS** auf dem PC: CachyOS-Kernel (BORE, LTO, x86-64-v3) über nix-cachyos-kernel,
  wahlweise sched-ext-Scheduler (lavd/bpfland), ananicy-cpp mit CachyOS-Regeln, zram/zstd,
  Speicher-/Netzwerk-Tuning (BBR), I/O-Scheduler, schnelleres Herunterfahren.
- **Gaming wie Nobara**: Steam + Proton-GE, Gamescope, Gamemode, MangoHud, Lutris, Heroic, ProtonPlus.
- **Sprache** Deutsch/Englisch per Klick umschaltbar.
- **Datenschutz**: neutrale Namen, Brave vergisst alles beim Schließen, verschlüsseltes DNS (Quad9),
  OpenSnitch oder Portmaster, drei VPNs, Festplatten-Check und Notfallschlüssel.
- **Programme**: alle Wünsche (siehe anleitung/08-programme.md), Krypto-Wallets mit
  Hardware-Wallet-Unterstützung, Sicherheits-Werkzeuge wie Kali, Distrobox mit fertiger
  Debian-/Fedora-/Arch-Box, Claude Desktop über Debian-Box, Ironbeam über eigene Wine-Umgebung.
- **Hardware**: fast alle Drucker/Scanner, Bluetooth, Nitrokey/YubiKey, Gamepads,
  Gaming-Mäuse (Piper), Razer (optional), Stream Deck, Headset (HeadsetControl), Sensor-Werkzeuge.
- **Lesezeichen und Web-Apps** in `persoenlich.nix`: Lesezeichenleiste in Brave/Helium,
  Lichess, X und Gmail als eigene Apps im Startmenü (Helium im App-Modus).
- **Browser**: Helium-Start-Tabs (Ironbeam, X, Perplexity, Z.ai, DeepL), 17 Erweiterungen fest installiert
  (DeepL, Dark Reader, Loom, Consent-O-Matic, SponsorBlock, ...), Lesezeichen-Ordner (z.B. „Personal“).
- **Verschlüsseltes DNS** streng für das ganze System, auch ohne VPN (Mullvad, Quad9 oder dns0.eu wählbar).
- **Nachtlicht** ab 20 Uhr, **Wecker** „NY-Opening“ Mo–Fr nach New Yorker Zeit.
- **Matrix** (Element), **Kooha** (Loom-Ersatz), Web-Apps mit Logo (Lichess, Volland, Lumo, X, Gmail).
- **Plan B CachyOS**: Fehlt der CachyOS-Kernel, startet automatisch der Zen-Kernel (neue Wahl `kernel = "zen"`).
- **Aus Einsteiger-Configs übernommen** (Ideen, kein fremder Code): `system-testen`,
  Liste „was ändert sich“ im Protokoll (nvd), Fortschrittsanzeige (nix-output-monitor),
  Speicherplatz-Notbremse, nix-ld immer an, Schutz bei zu kleiner Boot-Partition.
- **Aussehen**: 30 Hintergrundbilder (ohne fremde Distro-Namen) + NixOS-Bilder, mpv mit Tsubajashi-Konfiguration.

## 2026-12-04 – Version 1

- Erste Version: NixOS 26.11, KDE, Deutsch, Hilfsbefehle, Einrichtungs-Skript,
  Sierra Chart über Wine, CI-Prüfung.
