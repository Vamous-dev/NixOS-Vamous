"""system-waechter: meldet sich, wenn der PC zu heiß wird oder Sierra Chart Probleme hat.

Läuft als kleiner Hintergrund-Dienst, sieht alle 20 Sekunden nach und schläft sonst.
Nur lesen, nichts wird verändert. Nur Python-Standardbibliothek.

  Hitze:   CPU-Temperatur ab HITZE_AB Grad (zweimal hintereinander) → Meldung mit den
           Programmen, die in den letzten 40 s am meisten gerechnet haben (aus /proc gemessen,
           nicht mit ps, das sich sonst selbst als Verursacher meldet). Höchstens alle 10 Minuten.
           Läuft gerade ein NixOS-Update, kommt nur eine ruhige Meldung pro Update.
  Sierra:  - beendet/abgestürzt (dringend, wenn dabei eine Position offen war)
           - reagiert nicht mehr (keine Antwort an die Trade-Aufnahme)
           - keine neuen Kursdaten mehr, obwohl sie vorher liefen und der Markt offen ist

  Bericht: "system-waechter --bericht" (Befehl heat-report / hitze-bericht) oder Klick auf
           die Hitze-Meldung → kurzer Bericht ohne Persönliches, in die Zwischenablage und
           nach Dokumente/Berichte/<Datum>_hitze-bericht.txt.

Einstellungen über Umgebungsvariablen: HITZE=1/0, HITZE_AB=92, SIERRA=1/0.
"""
import glob
import json
import re
import os
import shutil
import subprocess
import sys
import threading
import time

HITZE = os.environ.get("HITZE", "1") == "1"
HITZE_AB = float(os.environ.get("HITZE_AB", "92"))
SIERRA = os.environ.get("SIERRA", "1") == "1"
TEMPERATUR = os.environ.get("TEMPERATUR", "1") == "1"
AUFZEICHNUNG = os.environ.get("AUFZEICHNUNG", "1") == "1"  # Hitze-Woche: je Minute eine Zeile  # Temperatur-Verlauf für Widget und Wave
# Für Tests umstellbar
PROC = os.environ.get("WAECHTER_PROC", "/proc")
SYS = os.environ.get("WAECHTER_SYS", "/sys")
LAUF = os.environ.get("WAECHTER_LAUF", os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
DATEN = os.path.expanduser(os.environ.get(
    "WAECHTER_DATEN", "~/.local/share/wine-sierrachart/drive_c/SierraChart/Data"))
FAKTOR = float(os.environ.get("WAECHTER_FAKTOR", "1"))  # Zeiten teilen (Tests)
TAKT = 20 / FAKTOR
KURZ = 5 / FAKTOR  # Temperatur für Widget/Wave alle 5 Sekunden (nur eine Datei lesen)


def log(text):
    print(time.strftime("%H:%M:%S"), text, flush=True)


def melden(titel, text, dringend=False, symbol="dialog-warning"):
    log(f"{titel}: {text}")
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "PC-Wächter", "-i", symbol,
                        "-u", "critical" if dringend else "normal", titel, text], check=False)


# ── Hitze ────────────────────────────────────────────────────────────────────
TICK = os.sysconf("SC_CLK_TCK") if hasattr(os, "sysconf") else 100
KERNE = os.cpu_count() or 1
EIGENE_PID = os.getpid()
STAND = LAUF + "/system-waechter.json"   # Verlauf für hitze-bericht / heat-report
VERLAUF = 30                              # 30 × 20 s = 10 Minuten

# Lesbare Namen statt Prozess-Kürzel (Prozessnamen sind höchstens 15 Zeichen lang)
NAMEN = {
    "nix-daemon": "NixOS-Update: Download und Entpacken",
    "nix": "NixOS-Update: Download und Entpacken",
    "nixos-rebuild": "NixOS-Update: Download und Entpacken",
    "nixos-rebuild-n": "NixOS-Update: Download und Entpacken",
    "nix-build": "NixOS-Update: Download und Entpacken",
    "nix-store": "NixOS-Update: Download und Entpacken",
    "brave": "Brave", "chrome": "Brave/Chromium", "chromium": "Brave/Chromium",
    "firefox": "Firefox", "Web Content": "Firefox", "Isolated Web Co": "Firefox",
    "kwin_wayland": "KDE: Fenster-Darstellung (KWin)", "kwin_x11": "KDE: Fenster-Darstellung (KWin)",
    "plasmashell": "KDE: Oberfläche/Widgets (Plasma)",
    "baloo_file": "KDE: Dateisuche (Baloo)", "baloo_file_extr": "KDE: Dateisuche (Baloo)",
    "kded6": "KDE: Hintergrunddienste", "kded5": "KDE: Hintergrunddienste",
    "Xwayland": "Xwayland (ältere Programme)",
    "waveterm": "Wave", "wavesrv": "Wave", "wavesrv.x64": "Wave",
    "wineserver": "Wine (Windows-Programme)", "wine": "Wine (Windows-Programme)",
    "wine64": "Wine (Windows-Programme)", "wine-preloader": "Wine (Windows-Programme)",
    "wine64-preloade": "Wine (Windows-Programme)",
    "SierraChart_64.": "Sierra Chart", "SierraChart_64.e": "Sierra Chart", "SierraChart.exe": "Sierra Chart",
    "pipewire": "Ton (PipeWire)", "wireplumber": "Ton (PipeWire)", "pipewire-pulse": "Ton (PipeWire)",
    "obs": "OBS (Trade-Aufnahme)", "kooha": "Kooha", "spectacle": "Spectacle",
    "ferdium": "Ferdium", "Ferdium": "Ferdium", "thunderbird": "Thunderbird",
    "bitwarden": "Bitwarden", "Bitwarden": "Bitwarden", "obsidian": "Obsidian",
    "claude": "Claude", "freetube": "FreeTube", "FreeTube": "FreeTube", "spotify": "Spotify",
    "packagekitd": "Software-Aktualisierung (PackageKit)", "fwupd": "Firmware-Prüfung (fwupd)",
    "fwupdmgr": "Firmware-Prüfung (fwupd)", "flatpak": "Flatpak-Update", "flatpak-system-": "Flatpak-Update",
    "mpv": "mpv (Video)", "haruna": "Haruna (Video)", "crow": "Crow Translate",
    "systemd-journal": "System-Protokoll (journald)",
    "claude-desktop": "Claude", "terminal-wave": "Wave", "crow": "Crow Translate",
    "QtWebEngineProc": "Web-Widgets (BTC-Chart, CME)", "dockerd": "Docker", "containerd": "Docker",
}
WEB_WIDGETS = "Web-Widgets (BTC-Chart, CME)"
UPDATE_BEFEHLE = (b"nixos-rebuild", b"config-update", b"system-apply", b"system-update",
                  b"nixos-config-update", b"switch-to-configuration")


def _bauer_uids():
    """Benutzer, unter denen Nix Programme baut (nixbld1 … nixbld32)."""
    uids = set()
    try:
        import grp
        import pwd
        for name in grp.getgrnam("nixbld").gr_mem:
            try:
                uids.add(pwd.getpwnam(name).pw_uid)
            except KeyError:
                pass
    except (KeyError, ImportError):
        pass
    return uids


BAUER = _bauer_uids()
_cgruppe = {}  # (pid, Startzeit) → Container-Name oder ""


def lesbarer_name(comm, uid, container):
    if container:
        return container
    if uid in BAUER or uid >= 872415232:  # auto-allocate-uids
        return "NixOS-Update: Programme werden gebaut (Compiler)"
    name = comm
    if name.startswith("."):  # .brave-wrapped / .plasmashell-wr (auf 15 Zeichen gekürzt) → brave / plasmashell
        name = re.sub(r"-w(r(a(p(p(ed?)?)?)?)?)?$", "", name[1:])
    if name in NAMEN:
        return NAMEN[name]
    for anfang, lesbar in (("brave", "Brave"), ("chrome", "Brave/Chromium"), ("wine", "Wine (Windows-Programme)"),
                           ("kworker", "Linux-Kernel (Hintergrundarbeit)"), ("irq/", "Linux-Kernel (Hintergrundarbeit)"),
                           ("ksoftirq", "Linux-Kernel (Hintergrundarbeit)"), ("python", "Python-Skript"),
                           ("baloo", "KDE: Dateisuche (Baloo)"), ("Sierra", "Sierra Chart")):
        if name.startswith(anfang):
            return lesbar
    return name


# Sammelnamen, hinter denen ein anderes Programm steckt (Electron-Apps, Chromium-
# Hüllen, Skripte): der echte Name kommt aus der Befehlszeile oder vom Elternprozess.
SAMMELNAMEN = {"electron", "electron-wrapp", ".electron-wrapp", "chrome", "chromium", "chrome_crashpad",
               "node", "nodejs", "java", "bwrap", "AppRun", "AppRun.wrapped", "python", "python3", "bash", "sh",
               "Python-Skript", "Brave/Chromium", "zygote", "exe", ".exe-wrapped"}
# Paket-/Ordnernamen, die selbst nur Hülle sind (nicht die App)
HUELLEN = ("electron", "chromium", "python3", "python", "nodejs", "node", "glibc", "bash", "coreutils",
           "openjdk", "jdk", "jre", "wine", "steam-run", "appimage", "bubblewrap", "gcc", "systemd", "dbus",
           "xdg-utils", "shared-mime", "hicolor", "gsettings", "gtk", "glib", "mesa", "libglvnd")
APP_NAMEN = {"bitwarden-desktop": "Bitwarden", "bitwarden": "Bitwarden", "ferdium": "Ferdium", "obsidian": "Obsidian",
             "signal-desktop": "Signal", "proton-mail": "Proton Mail", "protonmail-desktop": "Proton Mail",
             "proton-pass": "Proton Pass", "spotify": "Spotify", "standardnotes": "Standard Notes",
             "standardnotes-desktop": "Standard Notes", "vesktop": "Discord (Vesktop)", "discord": "Discord",
             "waveterm": "Wave", "claude-desktop": "Claude", "freetube": "FreeTube", "element-desktop": "Element",
             "telegram-desktop": "Telegram", "vscode": "VS Code", "code": "VS Code", "cursor": "Cursor",
             "slack": "Slack", "zoom": "Zoom", "teams-for-linux": "Teams", "whatsapp-for-linux": "WhatsApp",
             "ledger-live-desktop": "Ledger Live", "trezor-suite": "Trezor Suite", "bitbox": "BitBox",
             "sparrow": "Sparrow", "electrum": "Electrum", "lumo": "Lumo", "kindle": "Kindle",
             "ironbeam": "Ironbeam", "tradingview": "TradingView", "mullvad-vpn": "Mullvad VPN", "protonvpn": "Proton VPN",
             "proton-vpn": "Proton VPN", "notesnook": "Notesnook", "anytype": "Anytype", "joplin": "Joplin"}
_STORE = re.compile(r"/nix/store/[a-z0-9]{32}-([^/\x00 ]+)")
_ASAR = re.compile(r"/([^/\x00]+)/(?:lib/[^/\x00]+/)?resources/app(?:\.asar)?")
_aufgeloest = {}  # (pid, Startzeit) → echter Name oder ""


def _schoen(roh):
    """Paketname → lesbarer App-Name (ohne Version)."""
    name = re.sub(r"-(\d[\w.+-]*|unwrapped|wrapped|bin)$", "", roh)
    name = re.sub(r"-(\d[\w.+-]*|unwrapped|wrapped|bin)$", "", name)
    if name.lower() in APP_NAMEN:
        return APP_NAMEN[name.lower()]
    if name.lower() in NAMEN:
        return NAMEN[name.lower()]
    return name[:1].upper() + name[1:]


def echter_name(pfad):
    """Welche App steckt hinter electron/chromium/python …? Aus der Befehlszeile:
    --app-path=…, …/resources/app.asar, ein Nix-Paketpfad oder das Python-Skript."""
    try:
        with open(pfad + "/cmdline", "rb") as f:
            teile = f.read(4000).decode("utf-8", "replace").split("\x00")
    except OSError:
        return ""
    if not teile or not teile[0]:
        return ""
    if os.path.basename(teile[0]).startswith("python"):
        for t in teile[1:]:
            if t and not t.startswith("-"):
                skript = os.path.basename(t)
                return _schoen(skript[:-3] if skript.endswith(".py") else skript)
    zeile = "\x00".join(teile)
    for treffer in _ASAR.finditer(zeile):
        ordner = treffer.group(1)
        if ordner not in ("share", "lib", "opt", "usr") and not ordner.startswith("."):
            gefunden = _STORE.search(treffer.group(0))
            roh = gefunden.group(1) if gefunden else ordner
            if not roh.lower().startswith(HUELLEN):
                return _schoen(roh)
    for treffer in _STORE.finditer(zeile):
        roh = treffer.group(1)
        if not roh.lower().startswith(HUELLEN) and not roh.endswith((".so", ".js", ".json")):
            return _schoen(roh)
    return ""


def _container(pfad, schluessel):
    if schluessel in _cgruppe:
        return _cgruppe[schluessel]
    name = ""
    try:
        with open(pfad + "/cgroup") as f:
            cg = f.read()
        if "lxc" in cg or "waydroid" in cg:
            name = "Android (Waydroid)"
        elif "docker" in cg:
            name = "Docker"
    except OSError:
        pass
    _cgruppe[schluessel] = name
    return name


def prozesse():
    """Momentaufnahme aller Prozesse: pid → (CPU-Ticks gesamt, lesbarer Name, Speicher in MB, Update-Befehl?)."""
    werte = {}
    eltern = {}
    seite = os.sysconf("SC_PAGE_SIZE") if hasattr(os, "sysconf") else 4096
    for eintrag in os.listdir(PROC):
        if not eintrag.isdigit() or int(eintrag) == EIGENE_PID:
            continue
        pfad = f"{PROC}/{eintrag}"
        try:
            with open(pfad + "/stat") as f:
                stat = f.read()
            comm = stat[stat.index("(") + 1:stat.rindex(")")]
            felder = stat[stat.rindex(")") + 2:].split()
            ticks = int(felder[11]) + int(felder[12])
            start = felder[19]
            eltern[int(eintrag)] = int(felder[1])
            rss = int(felder[21]) * seite / 1048576
            uid = os.stat(pfad).st_uid
        except (OSError, ValueError, IndexError):
            continue
        update = False
        if comm.startswith(("nix", ".nix", "config-update", "system-", "switch-to-config", "python", "bash")):
            try:
                with open(pfad + "/cmdline", "rb") as f:
                    zeile = f.read(600)
                update = any(b in zeile for b in UPDATE_BEFEHLE) or comm.startswith("nix-build")
            except OSError:
                pass
        if uid in BAUER or uid >= 872415232:
            update = True
        name = lesbarer_name(comm, uid, _container(pfad, (eintrag, start)))
        if name in SAMMELNAMEN or comm in SAMMELNAMEN:
            schluessel = (eintrag, start)
            if schluessel not in _aufgeloest:
                _aufgeloest[schluessel] = echter_name(pfad)
            name = _aufgeloest[schluessel] or name
        if update and not name.startswith("NixOS-Update"):
            name = "NixOS-Update: Steuerung"
        werte[int(eintrag)] = (ticks, name, rss, update)
    # immer noch Sammelname (z. B. Electron-GPU-Prozess ohne App-Pfad): Namen vom Elternprozess
    for pid, (ticks, name, rss, update) in list(werte.items()):
        if name not in SAMMELNAMEN:
            continue
        vater = eltern.get(pid)
        for _ in range(6):
            if vater not in werte:
                break
            if werte[vater][1] not in SAMMELNAMEN:
                werte[pid] = (ticks, werte[vater][1], rss, update)
                break
            vater = eltern.get(vater)
    if len(_cgruppe) > 5000:
        _cgruppe.clear()
    if len(_aufgeloest) > 5000:
        _aufgeloest.clear()
    return werte


def verbrauch(vorher, nachher, sekunden):
    """CPU-Anteil je Programm in % der GANZEN CPU (alle Kerne = 100 %), zwischen zwei Momentaufnahmen."""
    summe = {}
    for pid, (ticks, name, _rss, _u) in nachher.items():
        alt = vorher.get(pid)
        delta = ticks - alt[0] if alt and alt[1] == name else 0
        if delta > 0:
            summe[name] = summe.get(name, 0) + delta
    teiler = TICK * max(sekunden, 0.1) * KERNE / 100
    return {n: round(v / teiler, 1) for n, v in summe.items()}


def cpu_gesamt():
    """(beschäftigt, gesamt) in Ticks aus /proc/stat."""
    try:
        with open(PROC + "/stat") as f:
            z = [int(x) for x in f.readline().split()[1:]]
        leer = z[3] + (z[4] if len(z) > 4 else 0)
        return sum(z) - leer, sum(z)
    except (OSError, ValueError):
        return 0, 0


def _cpu_liste(datei):
    """"0-3,8-11" → {0,1,2,3,8,9,10,11}"""
    try:
        with open(datei) as f:
            text = f.read().strip()
    except OSError:
        return set()
    ergebnis = set()
    for teil in filter(None, text.split(",")):
        a, _, b = teil.partition("-")
        try:
            ergebnis.update(range(int(a), int(b or a) + 1))
        except ValueError:
            pass
    return ergebnis


# Intel-Hybrid (z. B. 13. Generation): Leistungskerne (P) und Effizienzkerne (E)
P_KERNE = _cpu_liste(SYS + "/devices/cpu_core/cpus")
E_KERNE = _cpu_liste(SYS + "/devices/cpu_atom/cpus")


def cpu_je_kern():
    """{Kern-Nummer: (beschäftigt, gesamt)} aus /proc/stat."""
    werte = {}
    try:
        with open(PROC + "/stat") as f:
            for zeile in f:
                if not zeile.startswith("cpu") or zeile.startswith("cpu "):
                    if werte:
                        break
                    continue
                teile = zeile.split()
                z = [int(x) for x in teile[1:]]
                leer = z[3] + (z[4] if len(z) > 4 else 0)
                werte[int(teile[0][3:])] = (sum(z) - leer, sum(z))
    except (OSError, ValueError):
        pass
    return werte


def last_gruppe(vorher, nachher, kerne):
    """Mittlere Last (%) einer Kern-Gruppe zwischen zwei Messungen, und der am stärksten belastete Kern."""
    lasten = []
    for k in kerne:
        if k in vorher and k in nachher:
            d_ges = nachher[k][1] - vorher[k][1]
            if d_ges > 0:
                lasten.append(100 * (nachher[k][0] - vorher[k][0]) / d_ges)
    if not lasten:
        return None, None
    return round(sum(lasten) / len(lasten)), round(max(lasten))


def _zahl(datei):
    try:
        with open(datei) as f:
            return int(f.read().strip())
    except (OSError, ValueError):
        return None


def drosselungen():
    """Wie oft die CPU seit dem Start wegen Hitze gebremst hat (Intel)."""
    paket = _zahl(SYS + "/devices/system/cpu/cpu0/thermal_throttle/package_throttle_count") or 0
    kerne = sum(_zahl(d) or 0 for d in glob.glob(SYS + "/devices/system/cpu/cpu*/thermal_throttle/core_throttle_count"))
    return paket + kerne


def takt_mhz():
    werte = [w for w in (_zahl(d) for d in glob.glob(SYS + "/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq")) if w]
    return (round(sum(werte) / len(werte) / 1000), round(max(werte) / 1000)) if werte else (None, None)


def update_laeuft(momentaufnahme):
    return any(u for (_t, _n, _r, u) in momentaufnahme.values())


def oben(werte, anzahl):
    return sorted(((n, v) for n, v in werte.items() if v >= 0.5), key=lambda x: -x[1])[:anzahl]


class Hitze:
    def __init__(self):
        self.treffer = 0
        self.gemeldet = 0.0
        self.heiss = False
        self.update_gemeldet = False
        self.vorher = prozesse()
        self.vorher_zeit = time.time()
        self.vorher_cpu = cpu_gesamt()
        self.vorher_kerne = cpu_je_kern()
        self.verlauf = []  # je Takt: Zeit, Temperatur, CPU %, Top-Programme, Update?, Drosselungen, Takt
        self.klick = None  # laufende klickbare Meldung

    def messen(self, jetzt):
        nun = prozesse()
        sek = max(jetzt - self.vorher_zeit, 0.1)
        je_programm = verbrauch(self.vorher, nun, sek)
        cpu = cpu_gesamt()
        d_besch, d_ges = cpu[0] - self.vorher_cpu[0], cpu[1] - self.vorher_cpu[1]
        kerne = cpu_je_kern()
        if P_KERNE and E_KERNE:
            p_last, p_max = last_gruppe(self.vorher_kerne, kerne, P_KERNE)
            e_last, _ = last_gruppe(self.vorher_kerne, kerne, E_KERNE)
        else:  # kein Hybrid-Prozessor: alle Kerne als "P"
            p_last, p_max = last_gruppe(self.vorher_kerne, kerne, kerne.keys())
            e_last = None
        self.vorher, self.vorher_zeit, self.vorher_cpu, self.vorher_kerne = nun, jetzt, cpu, kerne
        schnitt = takt_mhz()[0]
        namen = set()
        speicher = {}
        for (_t, n, rss, _u) in nun.values():
            namen.add(n)
            speicher[n] = speicher.get(n, 0) + rss
        eintrag = {"zeit": jetzt, "temp": temperatur(), "cpu": round(100 * d_besch / d_ges, 1) if d_ges > 0 else None,
                   "top": oben(je_programm, 8), "update": update_laeuft(nun), "drossel": drosselungen(),
                   "takt": schnitt, "p": p_last, "pmax": p_max, "e": e_last,
                   "sierra": "Sierra Chart" in namen, "android": "Android (Waydroid)" in namen,
                   "web": je_programm.get(WEB_WIDGETS, 0) >= 0.5,
                   "ramTop": [[n, round(mb / 1024, 1)] for n, mb in sorted(speicher.items(), key=lambda x: -x[1])[:4]],
                   "cpuFein": [[n, round(v, 1)] for n, v in sorted(je_programm.items(), key=lambda x: -x[1])[:4] if v >= 0.1]}
        self.verlauf = (self.verlauf + [eintrag])[-VERLAUF:]
        try:
            with open(STAND + ".neu", "w") as f:
                json.dump({"verlauf": self.verlauf, "gemeldet": self.gemeldet}, f)
            os.replace(STAND + ".neu", STAND)
        except OSError:
            pass
        return eintrag

    def verursacher(self, takte=2):
        summe = {}
        for e in self.verlauf[-takte:]:
            for name, wert in e["top"]:
                summe[name] = summe.get(name, 0) + wert / takte
        return oben(summe, 3)

    def pruefen(self, jetzt):
        e = self.messen(jetzt)
        if not HITZE:
            return e
        t = e["temp"]
        if t is None:
            return
        update = e["update"] or any(x["update"] for x in self.verlauf[-3:])
        if not update:
            self.update_gemeldet = False
        if t >= HITZE_AB:
            self.treffer += 1
            if self.treffer < 2:
                return
            wer = ", ".join(f"{n} ({v:.0f} %)" for n, v in self.verursacher())
            if update:
                if self.update_gemeldet:
                    return  # während eines Updates nur einmal melden
                self.klickbar_melden(
                    f"PC wird heiß: {t:.0f} °C – das NixOS-Update arbeitet",
                    "Das Update baut und entpackt gerade Programme und nutzt dafür alle Kerne. "
                    "Das ist normal und hört nach dem Update auf. Klick hier für einen Bericht.",
                    dringend=False)
                self.update_gemeldet = True
            elif jetzt - self.gemeldet >= 600 / FAKTOR:
                self.klickbar_melden(
                    f"PC wird heiß: {t:.0f} °C",
                    "Ab etwa 97 °C bremst der PC."
                    + (f" Am meisten rechnet (letzte 40 s): {wer}." if wer else " Kein Programm rechnet auffällig viel.")
                    + " Klick hier für einen Bericht zum Kopieren.",
                    dringend=True)
            self.gemeldet, self.heiss = jetzt, True
        else:
            self.treffer = 0
            if self.heiss and t <= HITZE_AB - 10:
                melden("PC ist wieder kühl", f"{t:.0f} °C", symbol="temperature-normal")
                self.heiss = False

    def klickbar_melden(self, titel, text, dringend):
        """Meldung, die stehen bleibt; Klick darauf (oder Knopf) erstellt den Bericht."""
        log(f"{titel}: {text}")
        if not shutil.which("notify-send"):
            return
        if self.klick and self.klick.poll() is None:
            self.klick.terminate()  # alte Meldung durch die neue ersetzen
        try:
            self.klick = subprocess.Popen(
                ["notify-send", "-a", "PC-Wächter", "-i", "temperature-warm", "-t", "0",
                 "-u", "critical" if dringend else "normal", "--wait",
                 "--action=default=Bericht erstellen", "--action=bericht=Bericht kopieren", titel, text],
                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        except OSError:
            self.klick = None
            return
        threading.Thread(target=auf_klick_warten, args=(self.klick,), daemon=True).start()


def auf_klick_warten(meldung):
    """Wartet im Hintergrund auf den Klick, damit der Bericht sofort kommt."""
    try:
        antwort, _ = meldung.communicate()
    except (OSError, ValueError):
        return
    if (antwort or "").strip() in ("default", "bericht"):
        try:
            bericht_ausgeben(still=True)
        except Exception as fehler:  # noqa: BLE001
            log(f"Bericht-Fehler: {fehler!r}")


def temperatur():
    """Höchste CPU-Temperatur in Grad, oder None."""
    werte = []
    for ordner in glob.glob(SYS + "/class/hwmon/hwmon*"):
        try:
            with open(ordner + "/name") as f:
                name = f.read().strip()
        except OSError:
            continue
        if name not in ("coretemp", "k10temp", "zenpower"):
            continue
        for datei in glob.glob(ordner + "/temp*_input"):
            try:
                with open(datei) as f:
                    werte.append(int(f.read().strip()) / 1000)
            except (OSError, ValueError):
                pass
    if not werte:
        for datei in glob.glob(SYS + "/class/thermal/thermal_zone*/temp"):
            try:
                with open(datei.replace("/temp", "/type")) as f:
                    if "pkg" not in f.read():
                        continue
                with open(datei) as f:
                    werte.append(int(f.read().strip()) / 1000)
            except (OSError, ValueError):
                pass
    return max(werte) if werte else None


# ── Hitze-Bericht ────────────────────────────────────────────────────────────
def _datei_lesen(datei):
    try:
        with open(datei) as f:
            return f.read().strip()
    except OSError:
        return ""


def energieprofil():
    if shutil.which("powerprofilesctl"):
        try:
            aus = subprocess.run(["powerprofilesctl", "get"], capture_output=True, text=True, timeout=3).stdout.strip()
            if aus:
                return {"performance": "Leistung", "balanced": "Ausgewogen",
                        "power-saver": "Energiesparen"}.get(aus, aus)
        except (OSError, subprocess.SubprocessError):
            pass
    return _datei_lesen(SYS + "/firmware/acpi/platform_profile") or "unbekannt"


def luefter():
    werte = []
    for d in sorted(glob.glob(SYS + "/class/hwmon/hwmon*/fan*_input")):
        w = _zahl(d)
        if w is not None:
            werte.append(f"{w} U/min")
    return ", ".join(werte) if werte else "zeigt dieser PC nicht an"


def _speicher():
    info = {}
    for zeile in _datei_lesen(PROC + "/meminfo").splitlines():
        teile = zeile.split()
        if len(teile) >= 2:
            info[teile[0].rstrip(":")] = int(teile[1])
    ges, frei = info.get("MemTotal", 0), info.get("MemAvailable", 0)
    return f"{(ges - frei) / 1048576:.1f} von {ges / 1048576:.0f} GB belegt" if ges else "unbekannt"


def _cpu_name():
    for zeile in _datei_lesen(PROC + "/cpuinfo").splitlines():
        if zeile.startswith("model name"):
            return zeile.split(":", 1)[1].strip()
    return "unbekannt"


def bericht_text(messdauer=3.0):
    """Kurzer Bericht ohne persönliche Daten: keine Fenstertitel, keine Namen, keine Pfade."""
    try:
        with open(STAND) as f:
            verlauf = json.load(f).get("verlauf", [])
    except (OSError, ValueError):
        verlauf = []
    a, a_cpu, a_zeit = prozesse(), cpu_gesamt(), time.time()
    time.sleep(messdauer)
    b, b_cpu, b_zeit = prozesse(), cpu_gesamt(), time.time()
    jetzt_prog = verbrauch(a, b, b_zeit - a_zeit)
    d_ges = b_cpu[1] - a_cpu[1]
    cpu_jetzt = 100 * (b_cpu[0] - a_cpu[0]) / d_ges if d_ges > 0 else 0
    temp = temperatur()
    schnitt, spitze = takt_mhz()
    update_jetzt = update_laeuft(b)
    z = []
    z.append(f"PC-Wächter – Hitze-Bericht vom {time.strftime('%d.%m.%Y %H:%M')}")
    z.append("=" * 52)
    z.append(f"Temperatur jetzt: {temp:.0f} °C" if temp is not None else "Temperatur jetzt: nicht lesbar")
    z.append(f"CPU-Last jetzt:   {cpu_jetzt:.0f} % (alle {KERNE} Kerne zusammen = 100 %)")
    if schnitt:
        z.append(f"CPU-Takt:         Schnitt {schnitt} MHz, höchster Kern {spitze} MHz")
    z.append(f"NixOS-Update:     {'LÄUFT GERADE' if update_jetzt else 'läuft nicht'}")
    z.append(f"Energieprofil:    {energieprofil()}")
    z.append(f"Lüfter:           {luefter()}")
    z.append(f"Arbeitsspeicher:  {_speicher()}")
    last = _datei_lesen(PROC + "/loadavg").split()[:3]
    if last:
        z.append(f"Auslastung (1/5/15 min): {' / '.join(last)}")
    lauf = _datei_lesen(PROC + "/uptime").split()
    if lauf:
        s = int(float(lauf[0]))
        z.append(f"PC läuft seit:    {s // 3600} h {s % 3600 // 60} min")
    z.append(f"Prozessor:        {_cpu_name()}")
    z.append(f"NixOS:            {_datei_lesen('/run/current-system/nixos-version') or 'unbekannt'}, Kernel {os.uname().release}")
    z.append("")
    z.append(f"Größte CPU-Verbraucher GERADE (über {messdauer:.0f} s gemessen):")
    z += [f"  {v:5.1f} %  {n}" for n, v in oben(jetzt_prog, 8)] or ["  (nichts Auffälliges)"]
    if verlauf:
        minuten = (verlauf[-1]["zeit"] - verlauf[0]["zeit"]) / 60
        summe = {}
        for e in verlauf:
            for n, v in e["top"]:
                summe[n] = summe.get(n, 0) + v / len(verlauf)
        z.append("")
        z.append(f"Größte CPU-Verbraucher im Schnitt der letzten {max(minuten, 1):.0f} Minuten:")
        z += [f"  {v:5.1f} %  {n}" for n, v in oben(summe, 8)] or ["  (nichts Auffälliges)"]
        z.append("")
        z.append("Verlauf (je Minute: höchste Temperatur, CPU-Last, Update):")
        minute = {}
        for e in verlauf:
            schl = time.strftime("%H:%M", time.localtime(e["zeit"]))
            m = minute.setdefault(schl, {"temp": None, "cpu": 0, "update": False})
            if e["temp"] is not None:
                m["temp"] = max(m["temp"] or 0, e["temp"])
            m["cpu"] = max(m["cpu"], e["cpu"] or 0)
            m["update"] = m["update"] or e["update"]
        for schl, m in minute.items():
            balken = "#" * int(max((m["temp"] or 40) - 40, 0) / 4)
            tt = f"{m['temp']:3.0f} °C" if m["temp"] is not None else "  ? °C"
            z.append(f"  {schl}  {tt}  CPU {m['cpu']:3.0f} %  {'Update ' if m['update'] else '       '}{balken}")
        neu = verlauf[-1]["drossel"] - verlauf[0]["drossel"]
        z.append("")
        z.append(f"Hitze-Bremse (Drosselung) in diesen {max(minuten, 1):.0f} Minuten: {neu}-mal")
    else:
        z.append("")
        z.append("(Kein Verlauf: der Wächter-Dienst läuft nicht oder gerade erst. Nur die Momentaufnahme oben.)")
    z.append(f"Hitze-Bremse seit dem Einschalten: {drosselungen()}-mal")
    speicher = {}
    for (_t, n, rss, _u) in b.values():
        speicher[n] = speicher.get(n, 0) + rss
    z.append("")
    z.append("Offene Programme mit dem meisten Arbeitsspeicher:")
    z += [f"  {mb / 1024:5.1f} GB  {n}" if mb >= 1024 else f"  {mb:5.0f} MB  {n}"
          for n, mb in sorted(speicher.items(), key=lambda x: -x[1])[:10] if mb >= 50]
    z.append("")
    z.append("Einschätzung:")
    z.append("  " + einschaetzung(temp, cpu_jetzt, update_jetzt or any(e["update"] for e in verlauf[-6:]),
                                  oben(jetzt_prog, 1)))
    z.append("")
    z.append("(Ohne Fenstertitel, Namen oder Dateien – kann so weitergeschickt werden.)")
    return "\n".join(z) + "\n"


def einschaetzung(temp, cpu, update, top):
    if update:
        return ("Ein NixOS-Update lief (Download, Entpacken, Programme bauen). Das nutzt alle Kerne, "
                "deshalb wird der PC heiß. Das ist normal und hört nach dem Update auf.")
    if top and top[0][1] >= 15:
        return f"Am meisten rechnet „{top[0][0]}“ ({top[0][1]:.0f} % der ganzen CPU)."
    if temp is not None and temp >= HITZE_AB and cpu < 20:
        return ("Kaum Last, trotzdem heiß: eher Lüfter/Staub, warme Umgebung oder ein Energieprofil "
                "auf Leistung. Der Verlauf oben zeigt, ob es vorher eine Lastspitze gab.")
    return "Gerade nichts Auffälliges. Falls es wieder heiß wird: direkt dann den Bericht machen."


def dokumente():
    try:
        with open(os.path.expanduser("~/.config/user-dirs.dirs")) as f:
            for zeile in f:
                if zeile.startswith("XDG_DOCUMENTS_DIR="):
                    pfad = os.path.expandvars(zeile.split("=", 1)[1].strip().strip('"'))
                    if pfad and pfad.rstrip("/") != os.path.expanduser("~"):
                        return pfad
    except OSError:
        pass
    return os.path.expanduser("~/Dokumente")


def berichte_ordner():
    """Eigener schmaler Ordner nur für Berichte: Dokumente/Berichte. Alte Berichte bleiben."""
    return os.environ.get("WAECHTER_BERICHTE") or os.path.join(dokumente(), "Berichte")


def bericht_speichern(text, name):
    """Speichert nach Dokumente/Berichte/<name>; gibt den Pfad für die Anzeige zurück (oder "")."""
    ordner = berichte_ordner()
    try:
        os.makedirs(ordner, exist_ok=True)
        with open(os.path.join(ordner, name), "w") as f:
            f.write(text)
        return f"Dokumente/Berichte/{name}"
    except OSError:
        return ""


def bericht_ausgeben(still=False):
    text = bericht_text()
    ziel = bericht_speichern(text, time.strftime("%Y-%m-%d_%H-%M") + "_hitze-bericht.txt")
    kopiert = False
    if shutil.which("wl-copy") and os.environ.get("WAYLAND_DISPLAY"):
        try:
            kopiert = subprocess.run(["wl-copy"], input=text, text=True, timeout=5).returncode == 0
        except (OSError, subprocess.SubprocessError):
            pass
    if not still:
        print(text)
    hinweis = ("In der Zwischenablage – einfach bei Claude einfügen (Strg+V)." if kopiert else "")
    if ziel:
        hinweis += f" Gespeichert: {ziel}"
    if still and shutil.which("notify-send"):
        subprocess.run(["notify-send", "-a", "PC-Wächter", "-i", "edit-copy", "Hitze-Bericht fertig",
                        hinweis.strip()], check=False)
    else:
        print(hinweis.strip())


# ── Sierra Chart ─────────────────────────────────────────────────────────────
def sierra_laeuft():
    for eintrag in os.listdir(PROC):
        if not eintrag.isdigit():
            continue
        try:
            with open(f"{PROC}/{eintrag}/cmdline", "rb") as f:
                zeile = f.read(400).lower()
        except OSError:
            continue
        if b"sierrachart_64.exe" in zeile or b"sierrachart.exe" in zeile:
            return True
    return False


def dtc_stand():
    """Was die Trade-Aufnahme zuletzt gesehen hat: (Zeit der letzten Antwort, offene Positionen)."""
    try:
        with open(LAUF + "/sierra-dtc.json") as f:
            d = json.load(f)
        return float(d.get("antwort", 0)), int(d.get("offen", 0))
    except (OSError, ValueError):
        return 0.0, 0


def gewollt_beendet(jetzt):
    try:
        return jetzt - os.path.getmtime(LAUF + "/sierra-gewollt-beendet") < 120 / FAKTOR
    except OSError:
        return False


def neueste_kursdaten():
    neu = 0.0
    try:
        with os.scandir(DATEN) as it:
            for e in it:
                if e.name.endswith(".scid"):
                    neu = max(neu, e.stat().st_mtime)
    except OSError:
        pass
    return neu


def markt_offen(jetzt):
    """Futures (CME): zu von Freitag 17 Uhr bis Sonntag 18 Uhr New York, täglich Pause 17–18 Uhr."""
    try:
        from zoneinfo import ZoneInfo
        from datetime import datetime
        ny = datetime.fromtimestamp(jetzt, ZoneInfo("America/New_York"))
    except Exception:  # noqa: BLE001 – ohne Zeitzonen-Daten lieber nicht warnen
        return False
    minute = ny.hour * 60 + ny.minute
    tag = ny.weekday()  # Montag = 0
    if tag == 5 or (tag == 4 and minute >= 16 * 60 + 50) or (tag == 6 and minute < 18 * 60 + 10):
        return False
    return not (16 * 60 + 50 <= minute < 18 * 60 + 10)


class Sierra:
    def __init__(self):
        self.lief = False
        self.seit = 0.0          # läuft seit
        self.antwortete = False  # hat seit dem Start schon einmal geantwortet
        self.haengt = False
        self.fluss_seit = 0.0    # Kursdaten kommen ununterbrochen seit
        self.fluss_dauer = 0.0
        self.stockt = False

    def pruefen(self, jetzt):
        laeuft = sierra_laeuft()
        antwort, offen = dtc_stand()
        if not laeuft:
            if self.lief and not gewollt_beendet(jetzt):
                if offen > 0 and jetzt - antwort < 300 / FAKTOR:
                    melden("Sierra Chart ist weg, Position war offen!",
                           "Sierra Chart läuft nicht mehr. Bitte sofort neu starten und die Position prüfen.",
                           dringend=True)
                else:
                    melden("Sierra Chart wurde beendet", "Falls das ein Absturz war: im Dock neu starten.")
            self.__init__()
            return
        if not self.lief:
            self.lief, self.seit = True, jetzt
        # reagiert nicht: die Trade-Aufnahme bekam schon Antworten, jetzt keine mehr
        if antwort >= self.seit:
            self.antwortete = True
        if self.antwortete:
            stumm = jetzt - antwort > 45 / FAKTOR
            if stumm and not self.haengt:
                melden("Sierra Chart reagiert nicht",
                       "Seit 45 Sekunden keine Antwort." + (" Eine Position ist offen!" if offen > 0 else ""),
                       dringend=True)
                self.haengt = True
            elif not stumm and self.haengt:
                melden("Sierra Chart reagiert wieder", "", symbol="dialog-information")
                self.haengt = False
        # keine Kursdaten: nur wenn sie vorher mindestens 10 Minuten am Stück liefen
        alter = jetzt - neueste_kursdaten()
        if alter < 60 / FAKTOR:
            if not self.fluss_seit:
                self.fluss_seit = jetzt
            self.fluss_dauer = jetzt - self.fluss_seit
            if self.stockt:
                melden("Kursdaten laufen wieder", "", symbol="dialog-information")
                self.stockt = False
        else:
            self.fluss_seit = 0.0
            if (alter > 180 / FAKTOR and self.fluss_dauer >= 600 / FAKTOR and not self.stockt
                    and markt_offen(jetzt)):
                melden("Sierra Chart: keine neuen Kursdaten",
                       "Seit 3 Minuten kam nichts mehr an. Datenverbindung prüfen (File → Reconnect).",
                       dringend=True)
                self.stockt = True
                self.fluss_dauer = 0.0


# ── Hitze-Woche: Langzeit-Aufzeichnung ───────────────────────────────────────
# Nutzt die Messung, die der Wächter ohnehin alle 20 s macht. Fasst je Minute
# zusammen und hängt EINE Zeile (~300 Byte) an eine Tagesdatei an:
#   ~/.local/state/nixos-config/hitze-woche/JJJJ-MM-TT.jsonl
# Nach 14 Tagen werden alte Tage gelöscht. Keine Fenstertitel, keine Namen.
WOCHE_ORDNER = os.path.expanduser(os.environ.get("WAECHTER_WOCHE", "~/.local/state/nixos-config/hitze-woche"))
AUFHEBEN_TAGE = 14


class Aufzeichnung:
    def __init__(self):
        self.minute = None
        self.takte = []
        self.drossel_vorher = None
        os.makedirs(WOCHE_ORDNER, exist_ok=True)
        self.aufraeumen()

    def aufraeumen(self):
        grenze = time.strftime("%Y-%m-%d", time.localtime(time.time() - AUFHEBEN_TAGE * 86400))
        for name in os.listdir(WOCHE_ORDNER):
            if name.endswith(".jsonl") and name[:10] < grenze:
                try:
                    os.remove(os.path.join(WOCHE_ORDNER, name))
                except OSError:
                    pass

    def merken(self, e):
        minute = int(e["zeit"] // 60)
        if self.minute is not None and minute != self.minute and self.takte:
            self.schreiben()
        self.minute = minute
        self.takte.append(e)

    def schreiben(self):
        t = self.takte
        self.takte = []
        temps = [x["temp"] for x in t if x["temp"] is not None]
        mittel = lambda feld: round(sum(x[feld] for x in t if x.get(feld) is not None) / max(sum(1 for x in t if x.get(feld) is not None), 1))  # noqa: E731
        drossel = t[-1]["drossel"]
        neu_gedrosselt = max(drossel - self.drossel_vorher, 0) if self.drossel_vorher is not None else 0
        self.drossel_vorher = drossel
        summe = {}
        for x in t:
            for name, wert in x["top"][:5]:
                summe[name] = summe.get(name, 0) + wert / len(t)
        zeile = {
            "z": self.minute * 60,
            "t": round(max(temps)) if temps else None, "tm": round(sum(temps) / len(temps)) if temps else None,
            "cpu": mittel("cpu"), "p": mittel("p") if any(x.get("p") is not None for x in t) else None,
            "pmax": max((x["pmax"] for x in t if x.get("pmax") is not None), default=None),
            "e": mittel("e") if any(x.get("e") is not None for x in t) else None,
            "mhz": mittel("takt") if any(x.get("takt") for x in t) else None,
            "dr": neu_gedrosselt,
            "top": [[n, round(v, 1)] for n, v in oben(summe, 3)],
            "u": any(x["update"] for x in t), "s": any(x.get("sierra") for x in t),
            "a": any(x.get("android") for x in t), "w": any(x.get("web") for x in t),
        }
        datei = os.path.join(WOCHE_ORDNER, time.strftime("%Y-%m-%d", time.localtime(self.minute * 60)) + ".jsonl")
        try:
            neu_datei = not os.path.exists(datei)
            with open(datei, "a") as f:
                f.write(json.dumps(zeile, separators=(",", ":")) + "\n")
            if neu_datei:
                self.aufraeumen()
            if self.minute % 60 == 0:
                self.wochenbericht_automatisch()
        except OSError:
            pass

    def wochenbericht_automatisch(self, jetzt=None):
        """Jede Woche von selbst: Sonntag ab 18 Uhr, oder beim nächsten Einschalten danach
        (z. B. Montag). Legt Dokumente/Berichte/JJJJ-MM-TT_hitze-woche.txt an (Datum = der
        Sonntag), einmal pro Woche, und meldet sich kurz. Erst ab einem Tag Aufzeichnung."""
        jetzt = jetzt or time.time()
        lt = time.localtime(jetzt)
        zurueck = (lt.tm_wday + 1) % 7  # Tage seit dem letzten Sonntag (Sonntag = 0)
        if zurueck == 0 and lt.tm_hour < 18:
            zurueck = 7
        sonntag = time.strftime("%Y-%m-%d", time.localtime(jetzt - zurueck * 86400))
        merker = os.path.join(WOCHE_ORDNER, ".wochenbericht")
        try:
            with open(merker) as f:
                if f.read().strip() >= sonntag:
                    return
        except OSError:
            pass
        if len(woche_lesen()) < 600:  # weniger als 10 Stunden aufgezeichnet: nächste Woche
            return
        name = f"{sonntag}_hitze-woche.txt"
        ziel = bericht_speichern(woche_text(), name)
        if not ziel:
            return
        with open(merker, "w") as f:
            f.write(sonntag)
        melden("Hitze-Woche: Bericht ist fertig", f"Gespeichert in {ziel}. Wenn du magst, einfach bei Claude einfügen.",
               symbol="temperature-normal")


def woche_lesen(tage=7):
    grenze = time.time() - tage * 86400
    zeilen = []
    try:
        namen = sorted(n for n in os.listdir(WOCHE_ORDNER) if n.endswith(".jsonl"))
    except OSError:
        namen = []
    for name in namen:
        try:
            with open(os.path.join(WOCHE_ORDNER, name)) as f:
                for z in f:
                    try:
                        d = json.loads(z)
                    except ValueError:
                        continue
                    if d.get("z", 0) >= grenze:
                        zeilen.append(d)
        except OSError:
            pass
    return zeilen


def _tag(zeit, uhr=False):
    lt = time.localtime(zeit)
    return ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"][lt.tm_wday] + time.strftime(" %d.%m." + (" %H:%M" if uhr else ""), lt)


def _schnitt(werte):
    werte = [w for w in werte if w is not None]
    return round(sum(werte) / len(werte)) if werte else None


def _txt(w, einheit=""):
    return "–" if w is None else f"{w}{einheit}"


def woche_text(tage=7):
    z = woche_lesen(tage)
    ab = HITZE_AB
    a = []
    a.append(f"PC-Wächter – Hitze-Woche, Bericht vom {time.strftime('%d.%m.%Y %H:%M')}")
    a.append("=" * 60)
    if not z:
        a.append("Noch keine Aufzeichnung. Sie läuft im Hintergrund mit, sobald der PC-Wächter läuft.")
        return "\n".join(a) + "\n"
    von, bis = z[0]["z"], z[-1]["z"]
    a.append(f"Zeitraum: {time.strftime('%d.%m. %H:%M', time.localtime(von))} bis {time.strftime('%d.%m. %H:%M', time.localtime(bis))}, "
             f"PC lief {len(z) / 60:.0f} Stunden (je Minute ein Messpunkt)")
    a.append(f"Prozessor: {_cpu_name()}, P-Kerne {len(P_KERNE) or '?'}, E-Kerne {len(E_KERNE) or '?'}")
    temps = [d["t"] for d in z if d.get("t") is not None]
    heiss = [d for d in z if (d.get("t") or 0) >= ab]
    a.append("")
    a.append("GESAMT")
    a.append(f"  Temperatur: Schnitt {_txt(_schnitt([d.get('tm') for d in z]), ' °C')}, höchste {max(temps) if temps else '–'} °C")
    a.append(f"  Minuten ab 85 °C: {sum(1 for t in temps if t >= 85)}, ab {ab:.0f} °C: {len(heiss)}, ab 97 °C: {sum(1 for t in temps if t >= 97)}")
    a.append(f"  Hitze-Bremse (Drosselung): {sum(d.get('dr', 0) for d in z)}-mal, in {sum(1 for d in z if d.get('dr'))} verschiedenen Minuten")
    a.append(f"  CPU-Last Schnitt {_txt(_schnitt([d.get('cpu') for d in z]), ' %')}; "
             f"P-Kerne {_txt(_schnitt([d.get('p') for d in z]), ' %')}, E-Kerne {_txt(_schnitt([d.get('e') for d in z]), ' %')}")
    if heiss:
        a.append(f"  Wenn heiß (ab {ab:.0f} °C): P-Kerne {_txt(_schnitt([d.get('p') for d in heiss]), ' %')}, "
                 f"E-Kerne {_txt(_schnitt([d.get('e') for d in heiss]), ' %')}, stärkster Kern im Schnitt {_txt(_schnitt([d.get('pmax') for d in heiss]), ' %')}, "
                 f"Takt {_txt(_schnitt([d.get('mhz') for d in heiss]), ' MHz')}")
    a.append("")
    a.append("JE TAG          Std.  Schnitt  Max   ab85  ab" + f"{ab:.0f}" + "  Bremse  P-Last  E-Last")
    tage_d = {}
    for d in z:
        tage_d.setdefault(_tag(d["z"]), []).append(d)
    for tag, liste in tage_d.items():
        tt = [d["t"] for d in liste if d.get("t") is not None]
        a.append(f"  {tag:12} {len(liste) / 60:5.1f}  {_txt(_schnitt([d.get('tm') for d in liste])):>5} °C {max(tt) if tt else '–':>4}  "
                 f"{sum(1 for t in tt if t >= 85):5}  {sum(1 for t in tt if t >= ab):4}  {sum(d.get('dr', 0) for d in liste):6}  "
                 f"{_txt(_schnitt([d.get('p') for d in liste]), ' %'):>6}  {_txt(_schnitt([d.get('e') for d in liste]), ' %'):>6}")
    a.append("")
    a.append("NACH TAGESZEIT  Std.  Schnitt  Max   ab" + f"{ab:.0f}" + " (Minuten)")
    for start in range(0, 24, 3):
        liste = [d for d in z if start <= time.localtime(d["z"]).tm_hour < start + 3]
        if not liste:
            continue
        tt = [d["t"] for d in liste if d.get("t") is not None]
        a.append(f"  {start:02}–{start + 3:02} Uhr    {len(liste) / 60:5.1f}  {_txt(_schnitt([d.get('tm') for d in liste])):>5} °C {max(tt) if tt else '–':>4}  "
                 f"{sum(1 for t in tt if t >= ab):5}")
    a.append("")
    a.append(f"WAS LIEF, WENN ES HEISS WAR (Minuten ab {ab:.0f} °C: {len(heiss)})")
    if heiss:
        for zeichen, name in (("u", "NixOS-Update"), ("s", "Sierra Chart offen"), ("a", "Android (Waydroid) an"),
                              ("w", "Web-Widgets (BTC-Chart/CME) aktiv")):
            n = sum(1 for d in heiss if d.get(zeichen))
            a.append(f"  {n * 100 // len(heiss):3} %  {name}  (zum Vergleich insgesamt: {sum(1 for d in z if d.get(zeichen)) * 100 // len(z)} % der Zeit)")
        nichts = sum(1 for d in heiss if not any(d.get(k) for k in "usaw"))
        a.append(f"  {nichts * 100 // len(heiss):3} %  nichts davon")
    else:
        a.append("  (keine)")

    def verursacher(liste, titel):
        summe = {}
        for d in liste:
            for n, v in d.get("top", []):
                summe[n] = summe.get(n, 0) + v / len(liste)
        a.append("")
        a.append(titel)
        a.extend(f"  {v:5.1f} %  {n}" for n, v in oben(summe, 8)) if summe else a.append("  (nichts Auffälliges)")
    if heiss:
        verursacher(heiss, f"GRÖSSTE VERURSACHER, WENN HEISS (Anteil der ganzen CPU, Schnitt über {len(heiss)} Minuten)")
    verursacher(z, "GRÖSSTE VERURSACHER INSGESAMT (Schnitt über die ganze Zeit)")
    spitzen = sorted((d for d in z if d.get("t") is not None), key=lambda d: -d["t"])[:5]
    a.append("")
    a.append("DIE 5 HEISSESTEN MINUTEN")
    for d in spitzen:
        top = d.get("top", [])
        flags = ", ".join(n for k, n in (("u", "Update"), ("s", "Sierra"), ("a", "Android"), ("w", "Web-Widgets")) if d.get(k))
        a.append(f"  {_tag(d['z'], True)}  {d['t']} °C  CPU {_txt(d.get('cpu'), ' %')}, "
                 f"P {_txt(d.get('p'), ' %')}, E {_txt(d.get('e'), ' %')}"
                 + (f"  – {top[0][0]} {top[0][1]:.0f} %" if top else "") + (f"  [{flags}]" if flags else ""))
    a.append("")
    a.append(f"Lüfter: {luefter()}. Energieprofil jetzt: {energieprofil()}.")
    a.append("(Ohne Fenstertitel, Namen oder Dateien – kann so weitergeschickt werden.)")
    return "\n".join(a) + "\n"


def woche_ausgeben():
    text = woche_text()
    ziel = bericht_speichern(text, time.strftime("%Y-%m-%d_%H-%M") + "_hitze-woche.txt")
    print(text)
    if shutil.which("wl-copy") and os.environ.get("WAYLAND_DISPLAY"):
        try:
            if subprocess.run(["wl-copy"], input=text, text=True, timeout=5).returncode == 0:
                print("In der Zwischenablage – einfach bei Claude einfügen (Strg+V).")
        except (OSError, subprocess.SubprocessError):
            pass
    if ziel:
        print(f"Gespeichert: {ziel}")


# ── Temperatur-Verlauf (für das Schreibtisch-Widget, GNOME und Wave) ──────────
KURVE = LAUF + "/pc-temperatur.json"
PUNKTE = 120  # 120 × 5 s = 10 Minuten


def _gpu_dateien():
    """Intel-Grafik (i915 oder xe): Datei mit der Ruhezeit (ms) und Dateien für den Takt."""
    for karte in sorted(glob.glob(SYS + "/class/drm/card[0-9]")):
        for ruhe, takt, maximal in (
                (karte + "/gt/gt0/rc6_residency_ms", karte + "/gt/gt0/rps_act_freq_mhz", karte + "/gt/gt0/rps_max_freq_mhz"),
                (karte + "/power/rc6_residency_ms", karte + "/gt_act_freq_mhz", karte + "/gt_max_freq_mhz"),
                (karte + "/device/tile0/gt0/gtidle/idle_residency_ms", karte + "/device/tile0/gt0/freq0/act_freq",
                 karte + "/device/tile0/gt0/freq0/max_freq")):
            if os.path.exists(ruhe):
                return ruhe, takt, maximal
    return None, None, None


def speicher_belegt():
    """(belegt GB, gesamt GB, Auslagerung belegt GB) aus /proc/meminfo."""
    info = {}
    for zeile in _datei_lesen(PROC + "/meminfo").splitlines():
        teile = zeile.split()
        if len(teile) >= 2:
            info[teile[0].rstrip(":")] = int(teile[1])
    ges = info.get("MemTotal", 0)
    belegt = ges - info.get("MemAvailable", 0)
    swap = info.get("SwapTotal", 0) - info.get("SwapFree", 0)
    return round(belegt / 1048576, 1), round(ges / 1048576), round(swap / 1048576, 1)


def datentraeger():
    """(gelesen, geschrieben) in Bytes seit dem Start, nur echte Laufwerke (nvme, sd, mmc)."""
    lesen = schreiben = 0
    for zeile in _datei_lesen(PROC + "/diskstats").splitlines():
        t = zeile.split()
        if len(t) < 10:
            continue
        name = t[2]
        ganz = (name.startswith("nvme") and "p" not in name[4:]) or (name[:2] in ("sd", "vd") and not name[-1].isdigit()) \
            or (name.startswith("mmcblk") and "p" not in name[6:])
        if ganz:
            lesen += int(t[5]) * 512
            schreiben += int(t[9]) * 512
    return lesen, schreiben


def netz():
    """(empfangen, gesendet) in Bytes, ohne lo/Docker/Waydroid/VPN-Brücken."""
    rein = raus = 0
    for zeile in _datei_lesen(PROC + "/net/dev").splitlines()[2:]:
        name, _, rest = zeile.partition(":")
        name = name.strip()
        if name == "lo" or name.startswith(("veth", "docker", "br-", "virbr", "waydroid", "lxc")):
            continue
        t = rest.split()
        if len(t) >= 9:
            rein += int(t[0])
            raus += int(t[8])
    return rein, raus


WATT_DATEI = os.environ.get("WAECHTER_WATT", "/run/pc-watt")


def energie_uj():
    """CPU-Paket-Energie (Mikrojoule) aus RAPL – nur für root lesbar (Schutz vor Messangriffen)."""
    return _zahl(SYS + "/class/powercap/intel-rapl:0/energy_uj")


def watt_dienst():
    """Läuft als root (Dienst pc-watt): schreibt alle 5 s die mittlere CPU-Leistung in Watt
    nach /run/pc-watt. Nur ein 5-Sekunden-Mittel, daher kein Einfallstor für Messangriffe."""
    alt, alt_zeit = energie_uj(), time.monotonic()
    while True:
        time.sleep(5)
        neu, zeit = energie_uj(), time.monotonic()
        if neu is not None and alt is not None:
            if neu < alt:  # Zähler übergelaufen
                alt = neu
            watt = (neu - alt) / max(zeit - alt_zeit, 0.1) / 1e6
            try:
                with open(WATT_DATEI + ".neu", "w") as f:
                    f.write(f"{watt:.1f}\n")
                os.chmod(WATT_DATEI + ".neu", 0o644)
                os.replace(WATT_DATEI + ".neu", WATT_DATEI)
            except OSError:
                pass
        alt, alt_zeit = neu, zeit


def watt_lesen():
    try:
        if time.time() - os.path.getmtime(WATT_DATEI) > 20:
            return None
        return float(_datei_lesen(WATT_DATEI))
    except (OSError, ValueError):
        return None


def luefter_upm():
    for d in sorted(glob.glob(SYS + "/class/hwmon/hwmon*/fan*_input")):
        w = _zahl(d)
        if w is not None:
            return w
    return None


OFFEN_MERKER = LAUF + "/pc-performance-offen"  # das Dock-Fenster berührt die Datei, solange es offen ist


def performance_offen():
    try:
        return time.time() - os.path.getmtime(OFFEN_MERKER) < 15
    except OSError:
        return False


def io_bytes(pid):
    """(gelesen, geschrieben) eines Prozesses – nur bei eigenen Programmen lesbar."""
    lesen = schreiben = 0
    try:
        with open(f"{PROC}/{pid}/io") as f:
            for zeile in f:
                if zeile.startswith("read_bytes:"):
                    lesen = int(zeile.split()[1])
                elif zeile.startswith("write_bytes:"):
                    schreiben = int(zeile.split()[1])
    except (OSError, ValueError, IndexError):
        return None
    return lesen, schreiben


def platten():
    """Belegung der echten Laufwerke: [[Name, belegt GB, gesamt GB], …] (ohne /boot, ohne Doppelte)."""
    gesehen, liste = set(), []
    for zeile in _datei_lesen(PROC + "/mounts").splitlines():
        t = zeile.split()
        if len(t) < 3 or not t[0].startswith("/dev/") or t[1].startswith(("/boot", "/efi", "/nix/store", "/run", "/var/lib/waydroid")):
            continue
        if t[2] in ("squashfs", "iso9660", "tmpfs"):
            continue
        ort = t[1].replace("\\040", " ")
        try:
            st = os.statvfs(ort)
            dev = os.stat(ort).st_dev
        except OSError:
            continue
        if dev in gesehen or st.f_blocks * st.f_frsize < 2e9:
            continue
        gesehen.add(dev)
        ges = st.f_blocks * st.f_frsize / 1e9
        frei = st.f_bavail * st.f_frsize / 1e9
        name = {"/": "System", "/home": "Persönlich"}.get(ort, os.path.basename(ort) or ort)
        liste.append([name, round(ges - frei), round(ges)])
    return liste[:4]


class Kurve:
    """Alle 5 s: Temperatur, CPU (gesamt, P- und E-Kerne), Arbeitsspeicher und Grafik
    in eine kleine Datei im Arbeitsspeicher (tmpfs). Nur ein paar Dateien lesen,
    kein Programmstart. Daraus zeichnen Temperatur- und Leistungs-Widget."""

    def __init__(self):
        self.punkte = []
        self.cpu_vorher = cpu_gesamt()
        self.kerne_vorher = cpu_je_kern()
        self.gpu_ruhe, self.gpu_takt, self.gpu_max = _gpu_dateien()
        self.gpu_vorher = (_zahl(self.gpu_ruhe), time.monotonic()) if self.gpu_ruhe else None
        self.zaehler_vorher = (time.monotonic(), datentraeger(), netz())
        self.prog_vorher = None  # nur solange das Dock-Fenster offen ist

    def programme(self):
        """Programm-Tabelle wie im Systemmonitor: Name, CPU %, RAM MB, Lesen/Schreiben MB/s.
        Läuft NUR, solange das PC-Performance-Fenster offen ist."""
        jetzt = time.monotonic()
        nun = prozesse()
        io = {pid: io_bytes(pid) for pid in nun}
        alt = self.prog_vorher
        self.prog_vorher = (jetzt, nun, io)
        if not alt:
            return []
        dt = max(jetzt - alt[0], 0.1)
        cpu = verbrauch(alt[1], nun, dt)
        tabelle = {}
        for pid, (_t, name, rss, _u) in nun.items():
            z = tabelle.setdefault(name, [name, 0.0, 0.0, 0.0, 0.0])
            z[2] += rss
            a, b = alt[2].get(pid), io.get(pid)
            if a and b and alt[1].get(pid, (0, name))[1] == name:
                z[3] += max(b[0] - a[0], 0) / dt / 1048576
                z[4] += max(b[1] - a[1], 0) / dt / 1048576
        for name, wert in cpu.items():
            if name in tabelle:
                tabelle[name][1] = wert
        zeilen = sorted(tabelle.values(), key=lambda z: -z[2])[:16]
        return [[n, round(c, 1), round(r), round(le, 2), round(sc, 2)] for n, c, r, le, sc in zeilen]

    def raten(self):
        """Datenträger MB/s, Netz MB/s und Watt seit dem letzten Takt."""
        jetzt, disk, net = time.monotonic(), datentraeger(), netz()
        alt_zeit, alt_disk, alt_net = self.zaehler_vorher
        self.zaehler_vorher = (jetzt, disk, net)
        dt = max(jetzt - alt_zeit, 0.1)
        mb = lambda neu, alt: round(max(neu - alt, 0) / dt / 1048576, 1)  # noqa: E731
        watt = watt_lesen()
        return {"leseMB": mb(disk[0], alt_disk[0]), "schreibMB": mb(disk[1], alt_disk[1]),
                "netzRein": mb(net[0], alt_net[0]), "netzRaus": mb(net[1], alt_net[1]), "watt": watt}

    def gpu(self):
        """(Auslastung %, Takt MHz, höchster Takt MHz). Auslastung = Zeit, in der die Grafik nicht ruht."""
        if not self.gpu_ruhe:
            return None, None, None
        ruhe, zeit = _zahl(self.gpu_ruhe), time.monotonic()
        last = None
        if ruhe is not None and self.gpu_vorher and self.gpu_vorher[0] is not None:
            dt = (zeit - self.gpu_vorher[1]) * 1000
            if dt > 0:
                last = max(0, min(100, round(100 * (1 - (ruhe - self.gpu_vorher[0]) / dt))))
        self.gpu_vorher = (ruhe, zeit)
        return last, _zahl(self.gpu_takt) if self.gpu_takt else None, _zahl(self.gpu_max) if self.gpu_max else None

    def schreiben(self, jetzt, hitze):
        t = temperatur()
        cpu = cpu_gesamt()
        d_ges = cpu[1] - self.cpu_vorher[1]
        last = round(100 * (cpu[0] - self.cpu_vorher[0]) / d_ges) if d_ges > 0 else 0
        self.cpu_vorher = cpu
        kerne = cpu_je_kern()
        if P_KERNE and E_KERNE:
            p_last = last_gruppe(self.kerne_vorher, kerne, P_KERNE)[0]
            e_last = last_gruppe(self.kerne_vorher, kerne, E_KERNE)[0]
        else:
            p_last, e_last = None, None
        je_kern = []
        for k in sorted(kerne):
            alt = self.kerne_vorher.get(k)
            if alt and kerne[k][1] > alt[1]:
                je_kern.append([k, round(100 * (kerne[k][0] - alt[0]) / (kerne[k][1] - alt[1])),
                                "P" if k in P_KERNE else "E" if k in E_KERNE else ""])
        self.kerne_vorher = kerne
        ram, ram_ges, swap = speicher_belegt()
        ram_pz = round(100 * ram / ram_ges) if ram_ges else None
        g_last, g_takt, g_max = self.gpu()
        mhz = takt_mhz()
        raten = self.raten()
        # Punkt: Zeit, Temperatur, CPU %, P %, E %, RAM %, GPU %, Netz MB/s, Platte MB/s
        self.punkte = (self.punkte + [[round(jetzt), round(t) if t is not None else None, last,
                                       p_last, e_last, ram_pz, g_last,
                                       round(raten["netzRein"] + raten["netzRaus"], 2),
                                       round(raten["leseMB"] + raten["schreibMB"], 2)]])[-PUNKTE:]
        leistung = {"p": p_last, "e": e_last, "pAnzahl": len(P_KERNE), "eAnzahl": len(E_KERNE),
                    "kerne": KERNE, "mhz": mhz[0], "mhzMax": mhz[1],
                    "ram": ram, "ramGesamt": ram_ges, "swap": swap,
                    "gpu": g_last, "gpuMhz": g_takt, "gpuMhzMax": g_max,
                    "jeKern": je_kern, "luefter": luefter_upm(), "temp": t, **raten}
        if performance_offen():
            leistung["programme"] = self.programme()
            leistung["platten"] = platten()
        else:
            self.prog_vorher = None
        if hitze and hitze.verlauf:
            letzte = hitze.verlauf[-1]
            leistung["cpuTop"] = letzte.get("cpuFein", [])
            leistung["ramTop"] = letzte.get("ramTop", [])
        top, update = "", False
        if hitze and hitze.verlauf:
            letzte = hitze.verlauf[-1]
            update = letzte["update"]
            if letzte["top"] and letzte["top"][0][1] >= 3:
                top = f"{letzte['top'][0][0]} ({letzte['top'][0][1]:.0f} %)"
        try:
            with open(KURVE + ".neu", "w") as f:
                json.dump({"jetzt": t, "cpu": last, "ab": HITZE_AB, "top": top, "update": update,
                           "leistung": leistung, "punkte": self.punkte}, f)
            os.replace(KURVE + ".neu", KURVE)
        except OSError:
            pass


def farbe(t):
    if t is None:
        return ""
    return "\033[32m" if t < 70 else "\033[33m" if t < 85 else "\033[38;5;208m" if t < HITZE_AB else "\033[31m"


def live_anzeige():
    """heat-watch: Temperatur als Kurve im Terminal (Wave-Knopf „Hitze“). Strg+C beendet."""
    stufen = " ▁▂▃▄▅▆▇█"
    eigene = None
    print("\033[?25l", end="")
    try:
        while True:
            try:
                with open(KURVE) as f:
                    d = json.load(f)
                if time.time() - d["punkte"][-1][0] > 30:
                    raise ValueError("alt")
            except (OSError, ValueError, KeyError, IndexError):
                # Wächter-Dienst läuft nicht: selbst messen (nur solange dieses Fenster offen ist)
                t = temperatur()
                eigene = ((eigene or []) + [[round(time.time()), round(t) if t is not None else None, 0]])[-PUNKTE:]
                d = {"jetzt": t, "cpu": None, "top": "", "update": False, "ab": HITZE_AB, "punkte": eigene}
            breite, hoehe = shutil.get_terminal_size((80, 24))
            breite = max(breite - 8, 20)
            zeilen = max(min(hoehe - 8, 16), 4)
            werte = [p[1] for p in d["punkte"]][-breite:]
            unten, oben_ = 30, 105
            aus = ["\033[H\033[2J"]
            t = d.get("jetzt")
            kopf = f"  CPU-Temperatur: {farbe(t)}\033[1m{t:.0f} °C\033[0m" if t is not None else "  CPU-Temperatur: nicht lesbar"
            if d.get("cpu") is not None:
                kopf += f"    CPU-Last: {d['cpu']} %"
            aus.append(kopf)
            aus.append(f"  Am meisten rechnet: {d['top']}" if d.get("top") else "  Kein Programm rechnet auffällig viel.")
            if d.get("update"):
                aus.append("  \033[36mGerade läuft ein NixOS-Update – Hitze ist dabei normal.\033[0m")
            aus.append("")
            for z in range(zeilen, 0, -1):
                grenze = unten + (oben_ - unten) * z / zeilen
                schritt = (oben_ - unten) / zeilen
                beschr = f"{grenze:4.0f}°" if z in (zeilen, (zeilen + 1) // 2, 1) else "     "
                reihe = []
                for w in werte:
                    if w is None:
                        reihe.append(" ")
                        continue
                    fuell = (w - (grenze - schritt)) / schritt
                    zeichen = "█" if fuell >= 1 else stufen[max(int(fuell * 8), 0)] if fuell > 0 else " "
                    reihe.append(farbe(w) + zeichen + "\033[0m" if zeichen != " " else " ")
                aus.append(f"{beschr} ┤" + "".join(reihe))
            aus.append("      └" + "─" * len(werte))
            aus.append(f"       letzte {max(len(werte) * 5 // 60, 1)} min, alle 5 s neu.   Rot ab {d.get('ab', HITZE_AB):.0f} °C, ab etwa 97 °C bremst der PC.")
            aus.append("       Bericht für Claude: heat-report     Beenden: Strg+C")
            print("\n".join(aus), flush=True)
            time.sleep(5)
    except KeyboardInterrupt:
        pass
    finally:
        print("\033[?25h", end="")


def main():
    if "--bericht" in sys.argv or os.path.basename(sys.argv[0]) in ("heat-report", "hitze-bericht"):
        bericht_ausgeben()
        return
    if "--woche" in sys.argv or os.path.basename(sys.argv[0]) in ("heat-week", "hitze-woche"):
        woche_ausgeben()
        return
    if "--watt-dienst" in sys.argv:
        watt_dienst()
        return
    if "--live" in sys.argv or os.path.basename(sys.argv[0]) in ("heat-watch", "hitze-kurve"):
        live_anzeige()
        return
    hitze, sierra = (Hitze() if HITZE or AUFZEICHNUNG else None), Sierra()
    woche = Aufzeichnung() if AUFZEICHNUNG else None
    kurve = Kurve() if TEMPERATUR else None
    log(f"Wächter läuft (Hitze {'ab %.0f °C' % HITZE_AB if HITZE else 'aus'}, Sierra {'an' if SIERRA else 'aus'}, "
        f"Temperatur-Kurve {'an' if kurve else 'aus'}, Hitze-Woche {'an' if AUFZEICHNUNG else 'aus'})")
    naechste = 0.0
    while True:
        jetzt = time.time()
        try:
            if jetzt >= naechste:
                naechste = jetzt + TAKT - 0.5
                if hitze:
                    hitze.pruefen(jetzt)
                    if woche and hitze.verlauf:
                        woche.merken(hitze.verlauf[-1])
                if SIERRA:
                    sierra.pruefen(jetzt)
            if kurve:
                kurve.schreiben(jetzt, hitze)
        except Exception as fehler:  # noqa: BLE001 – der Wächter soll nie abstürzen
            log(f"Fehler: {fehler!r}")
        time.sleep(KURZ if kurve else TAKT)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
