"""Wecker, die auf PC UND Handy klingeln und auf beiden zusammen verstummen.

Technik: ntfy (https://ntfy.sh). Jeder Wecker geht als Nachricht mit höchster
Wichtigkeit in einen geheimen Kanal, den nur dein Handy abonniert hat. Der PC
klingelt selbst (eigener Zeitgeber). Aus am PC löscht die Meldung am Handy.
Der Knopf „Aus“ in der Handy-Meldung schickt „aus <id>“ in einen zweiten
Kanal (<kanal>-aus), den der PC während des Klingelns mithört.

Der Kanalname wird beim ersten Aufruf zufällig erzeugt und liegt nur auf
diesem PC (~/.config/nixos-config/wecker-sync.json), nie auf GitHub.

Befehle (auch für andere Programme, z. B. den News-Wecker):
  wecker-sync set --id ID --at ISO-ZEIT --title TITEL [--text TEXT]
  wecker-sync remove --id ID
  wecker-sync list [--prefix PRÄFIX]        → JSON
  wecker-sync status [--json]              → Exit 0 = eingerichtet
  wecker-sync neu "14:30" "Text"           → Wecker aus dem Menü (auch "+20", "8.12. 9:00")
  wecker-sync jetzt "Titel" [Text]          → sofort auf beiden klingeln
  wecker-sync aus [--id ID]                → Klingeln beenden (PC + Handy)
  wecker-sync handy                        → Link + QR-Code für die ntfy-App
  wecker-sync neuer-kanal                  → neuer geheimer Kanal (alter ist danach tot)
  wecker-sync test                         → Test-Wecker in 15 Sekunden
  wecker-sync nachplanen                   → nach Neustart Zeitgeber neu setzen (läuft automatisch)
  wecker-sync klingeln --id ID             → intern (vom Zeitgeber)
"""
import argparse
import json
import os
import re
import secrets
import signal
import string
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone

HOME = os.path.expanduser("~")
KONFIG = os.environ.get("WECKER_KONFIG", HOME + "/.config/nixos-config/wecker-sync.json")
STAND_ORDNER = os.environ.get("WECKER_STAND", HOME + "/.local/state/nixos-config")
STAND = STAND_ORDNER + "/wecker-sync.json"
KLINGELT = STAND_ORDNER + "/wecker-sync-klingelt.json"
SERVER = os.environ.get("WECKER_SERVER", "https://ntfy.sh").rstrip("/")
TON = os.environ.get("WECKER_TON", "")
MAX_KLINGELN = int(os.environ.get("WECKER_MAX_SEKUNDEN", "300"))
SELBST = os.environ.get("WECKER_BEFEHL", "/run/current-system/sw/bin/wecker-sync")
NTFY_MAX = timedelta(days=3) - timedelta(minutes=10)  # ntfy.sh plant höchstens 3 Tage voraus
NTFY_MIN = timedelta(seconds=15)
ID_MUSTER = re.compile(r"^[A-Za-z0-9_-]{1,60}$")


# ── Dateien ──────────────────────────────────────────────────────────
def lesen(pfad, standard):
    try:
        with open(pfad) as f:
            return json.load(f)
    except Exception:
        return standard


def schreiben(pfad, daten):
    os.makedirs(os.path.dirname(pfad), exist_ok=True)
    tmp = pfad + ".tmp"
    with open(tmp, "w") as f:
        json.dump(daten, f, ensure_ascii=False, indent=1)
    os.replace(tmp, pfad)


def konfig(neu=False):
    k = lesen(KONFIG, {})
    if neu or not k.get("kanal"):
        zeichen = string.ascii_letters + string.digits
        k = {"server": SERVER, "kanal": "wecker-" + "".join(secrets.choice(zeichen) for _ in range(24))}
        schreiben(KONFIG, k)
        os.chmod(KONFIG, 0o600)
    k.setdefault("server", SERVER)
    return k


def wecker_laden():
    return lesen(STAND, {}).get("wecker", {})


def wecker_speichern(w):
    schreiben(STAND, {"wecker": w})


# ── ntfy ─────────────────────────────────────────────────────────────
def ntfy(methode, pfad, daten=None, kopf=None, zeit=15):
    k = konfig()
    url = k["server"] + "/" + pfad
    req = urllib.request.Request(url, data=daten, method=methode, headers={"User-Agent": "wecker-sync", **(kopf or {})})
    with urllib.request.urlopen(req, timeout=zeit) as r:
        return r.read()


def kopf_text(s):
    # HTTP-Kopfzeilen sind nur Latin-1: Umlaute/Emojis per RFC 2047 kodieren (ntfy versteht das)
    try:
        s.encode("latin-1")
        return s
    except UnicodeEncodeError:
        import base64
        return "=?UTF-8?B?" + base64.b64encode(s.encode()).decode() + "?="


def handy_senden(wid, w, sofort=False):
    """Plant (oder schickt sofort) die Handy-Meldung. True = angekommen beim Server."""
    k = konfig()
    aus_url = k["server"] + "/" + k["kanal"] + "-aus"
    kopf = {
        "Title": kopf_text(w.get("title") or "Wecker"),
        "Priority": "5",
        "Tags": "alarm_clock",
        "Actions": f"http, Aus (Handy + PC), {aus_url}, body=aus {wid}, clear=true",
    }
    if not sofort:
        kopf["At"] = str(int(datetime.fromisoformat(w["at"]).timestamp()))
    text = (w.get("text") or w.get("title") or "Wecker").encode()
    try:
        ntfy("POST", k["kanal"] + "/" + wid, text, kopf)
        return True
    except Exception as fehler:
        print(f"Handy nicht erreichbar ({fehler})", file=sys.stderr)
        return False


def handy_loeschen(wid):
    k = konfig()
    try:
        ntfy("DELETE", k["kanal"] + "/" + wid)
    except Exception:
        pass


def aus_melden(wid):
    k = konfig()
    try:
        ntfy("POST", k["kanal"] + "-aus", f"aus {wid}".encode())
    except Exception:
        pass


# ── Zeitgeber (systemd) ──────────────────────────────────────────────
def einheit(wid):
    return "wecker-sync-" + wid


def zeitgeber_weg(wid):
    for endung in (".timer", ".service"):
        subprocess.run(["systemctl", "--user", "stop", einheit(wid) + endung], capture_output=True, check=False)
    subprocess.run(["systemctl", "--user", "reset-failed", einheit(wid) + ".service"], capture_output=True, check=False)


def zeitgeber_setzen(wid, w):
    zeitgeber_weg(wid)
    wann = datetime.fromisoformat(w["at"]).astimezone(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")
    r = subprocess.run(
        ["systemd-run", "--user", "--collect", f"--unit={einheit(wid)}", f"--on-calendar={wann}",
         "--timer-property=AccuracySec=1s", SELBST, "klingeln", "--id", wid],
        capture_output=True, text=True, check=False)
    if r.returncode != 0:
        print(r.stderr.strip(), file=sys.stderr)
    return r.returncode == 0


# ── Wecker anlegen/löschen ───────────────────────────────────────────
def jetzt():
    return datetime.now(timezone.utc)


def zeit_lesen(text):
    try:
        z = datetime.fromisoformat(text.strip().replace("Z", "+00:00"))
    except ValueError:
        raise SystemExit(f"Zeit nicht verstanden: {text} (Beispiel 2026-12-08T14:30:00+01:00)")
    if z.tzinfo is None:
        z = z.astimezone()  # ohne Zone = Ortszeit dieses PCs
    return z


def setzen(wid, at, title, text="", quelle=""):
    if not ID_MUSTER.match(wid):
        print("ID nur aus Buchstaben, Zahlen, - und _ (max. 60 Zeichen).", file=sys.stderr)
        return 3
    if at <= jetzt():
        print("Diese Zeit ist schon vorbei.", file=sys.stderr)
        return 2
    alle = wecker_laden()
    alt = alle.get(wid)
    w = {"at": at.isoformat(), "title": title, "text": text, "quelle": quelle, "gesendet": False}
    if alt and alt.get("at") == w["at"] and alt.get("title") == title and alt.get("text") == text and alt.get("gesendet"):
        w["gesendet"] = True  # nichts geändert, Handy-Meldung steht schon
    elif at - jetzt() <= NTFY_MAX and at - jetzt() >= NTFY_MIN:
        # gleiche ID ersetzt eine schon geplante Handy-Meldung
        w["gesendet"] = handy_senden(wid, w)
    elif alt and alt.get("gesendet"):
        handy_loeschen(wid)
    alle[wid] = w
    wecker_speichern(alle)
    zeitgeber_setzen(wid, w)
    return 0


def entfernen(wid):
    alle = wecker_laden()
    w = alle.pop(wid, None)
    if w is None:
        return 0
    wecker_speichern(alle)
    zeitgeber_weg(wid)
    if w.get("gesendet"):
        handy_loeschen(wid)
    return 0


def nachplanen():
    """Nach Neustart/Anmeldung: Zeitgeber neu setzen, fällige Handy-Meldungen planen, Altes wegräumen."""
    alle = wecker_laden()
    geaendert = False
    for wid, w in list(alle.items()):
        at = datetime.fromisoformat(w["at"])
        rest = at - jetzt()
        if rest < timedelta(minutes=-10):
            alle.pop(wid)
            geaendert = True
            continue
        if rest <= timedelta(0):
            continue
        if not w.get("gesendet") and NTFY_MIN <= rest <= NTFY_MAX:
            w["gesendet"] = handy_senden(wid, w)
            geaendert = True
        laeuft = subprocess.run(["systemctl", "--user", "is-active", "--quiet", einheit(wid) + ".timer"], check=False).returncode == 0
        if not laeuft:
            zeitgeber_setzen(wid, w)
    if geaendert:
        wecker_speichern(alle)
    return 0


# ── Freie Eingabe aus dem Menü ───────────────────────────────────────
def eingabe_lesen(s):
    s = s.strip().lower().replace("uhr", "").strip()
    hier = datetime.now().astimezone()
    m = re.fullmatch(r"(?:in\s*)?\+?\s*(\d+)\s*(m|min|minuten|h|std|stunden)?", s)
    if m and (s.startswith("+") or s.startswith("in") or m.group(2)):
        n = int(m.group(1))
        return hier + (timedelta(hours=n) if (m.group(2) or "m").startswith(("h", "s")) else timedelta(minutes=n))
    m = re.fullmatch(r"(?:(\d{1,2})\.(\d{1,2})\.(\d{2,4})?\s+)?(\d{1,2})[:.](\d{2})", s) or re.fullmatch(r"()()()(\d{1,2})()", s)
    if not m:
        raise ValueError(s)
    tag, monat, jahr, std, minute = m.groups()
    z = hier.replace(hour=int(std), minute=int(minute or 0), second=0, microsecond=0)
    if tag:
        j = int(jahr) if jahr else hier.year
        j = j + 2000 if j < 100 else j
        z = z.replace(year=j, month=int(monat), day=int(tag))
        if not jahr and z < hier:
            z = z.replace(year=j + 1)
    elif z <= hier:
        z += timedelta(days=1)
    return z


# ── Klingeln ─────────────────────────────────────────────────────────
class Klingeln:
    def __init__(self, wid, w):
        self.wid = wid
        self.w = w
        self.stopp = threading.Event()
        self.grund = ""
        self.meldung_id = None

    def ende(self, grund):
        if not self.stopp.is_set():
            self.grund = grund
            self.stopp.set()

    def mithoeren(self):
        """Hört den Aus-Kanal mit (Knopf am Handy oder Aus im Menü)."""
        k = konfig()
        seit = int(time.time()) - 5
        while not self.stopp.is_set():
            try:
                url = f"{k['server']}/{k['kanal']}-aus/json?since={seit}"
                with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "wecker-sync"}), timeout=60) as r:
                    for zeile in r:
                        if self.stopp.is_set():
                            return
                        try:
                            ev = json.loads(zeile)
                        except ValueError:
                            continue
                        if ev.get("event") != "message":
                            continue
                        seit = max(seit, int(ev.get("time", seit)))
                        if (ev.get("message") or "").strip() in (f"aus {self.wid}", "aus alle"):
                            self.ende("handy")
                            return
            except Exception:
                self.stopp.wait(3)

    def meldung(self):
        titel = "⏰ " + (self.w.get("title") or "Wecker")
        r = subprocess.Popen(
            ["notify-send", "-u", "critical", "-a", "Wecker", "-i", "alarm-symbolic", "-p", "--wait",
             "-A", "aus=Aus (PC + Handy)", titel, self.w.get("text") or ""],
            stdout=subprocess.PIPE, text=True)
        erste = r.stdout.readline().strip()
        if erste.isdigit():
            self.meldung_id = erste
        r.wait()
        # Knopf oder Wegklicken = aus
        self.ende("pc")

    def meldung_zu(self):
        if self.meldung_id:
            subprocess.run(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
                            "--object-path", "/org/freedesktop/Notifications",
                            "--method", "org.freedesktop.Notifications.CloseNotification", self.meldung_id],
                           capture_output=True, check=False)

    def los(self):
        schreiben(KLINGELT, {"id": self.wid, "pid": os.getpid(), "title": self.w.get("title", "")})
        signal.signal(signal.SIGTERM, lambda *_: self.ende("pc"))
        signal.signal(signal.SIGUSR1, lambda *_: self.ende("pc"))
        threading.Thread(target=self.mithoeren, daemon=True).start()
        threading.Thread(target=self.meldung, daemon=True).start()
        beginn = time.time()
        while not self.stopp.is_set() and time.time() - beginn < MAX_KLINGELN:
            if TON:
                p = subprocess.Popen(["pw-play", "--volume", "1.0", TON])
                while p.poll() is None and not self.stopp.is_set():
                    time.sleep(0.2)
                if p.poll() is None:
                    p.terminate()
            self.stopp.wait(0.6)
        self.ende("zeit")  # nach MAX_KLINGELN von selbst aus (wirkt nur, wenn noch keiner Aus gedrückt hat)
        self.meldung_zu()
        if self.grund != "handy":
            handy_loeschen(self.wid)  # Handy verstummt
            aus_melden(self.wid)
        if self.grund == "zeit":
            subprocess.run(["notify-send", "-a", "Wecker", "-i", "alarm-symbolic",
                            "Verpasster Wecker", self.w.get("title") or "Wecker"], check=False)
        try:
            if lesen(KLINGELT, {}).get("pid") == os.getpid():
                os.remove(KLINGELT)
        except OSError:
            pass


def klingeln(wid):
    alle = wecker_laden()
    w = alle.pop(wid, None)
    if w is None:
        return 0
    wecker_speichern(alle)
    if not w.get("gesendet"):
        handy_senden(wid, w, sofort=True)
    Klingeln(wid, w).los()
    return 0


def aus(wid=None):
    k = lesen(KLINGELT, {})
    wid = wid or k.get("id") or "alle"
    aus_melden(wid)
    if wid != "alle":
        handy_loeschen(wid)
    if k.get("pid") and (wid == "alle" or k.get("id") == wid):
        try:
            os.kill(int(k["pid"]), signal.SIGUSR1)
        except (OSError, ValueError):
            pass
    return 0


def neuer_kanal():
    """Neuer geheimer Kanal (z. B. wenn fremde Meldungen auftauchen). Alter Kanal ist danach tot."""
    alle = wecker_laden()
    for wid, w in alle.items():
        if w.get("gesendet"):
            handy_loeschen(wid)  # im alten Kanal absagen
    konfig(neu=True)
    for wid, w in alle.items():
        w["gesendet"] = False
    wecker_speichern(alle)
    nachplanen()  # im neuen Kanal neu planen
    return 0


# ── Handy verbinden ──────────────────────────────────────────────────
def handy_info():
    k = konfig()
    host = urllib.parse.urlparse(k["server"]).netloc
    link = f"ntfy://{host}/{k['kanal']}?display=Wecker"
    qr = os.path.expanduser("~/.cache/wecker-sync-qr.png")
    try:
        os.makedirs(os.path.dirname(qr), exist_ok=True)
        subprocess.run(["qrencode", "-s", "6", "-m", "2", "-o", qr, link], check=True, capture_output=True)
    except Exception:
        qr = ""
    return {"server": k["server"], "kanal": k["kanal"], "link": link, "qr": qr}


# ── Ausgabe für das Menü ─────────────────────────────────────────────
def liste(prefix=""):
    alle = wecker_laden()
    aus_liste = [{"id": i, "at": w["at"], "title": w.get("title", ""), "text": w.get("text", ""),
                  "handy": bool(w.get("gesendet")), "quelle": w.get("quelle", "")}
                 for i, w in alle.items() if i.startswith(prefix)]
    return sorted(aus_liste, key=lambda x: x["at"])


def menue():
    kl = lesen(KLINGELT, {})
    if kl.get("pid"):
        try:
            os.kill(int(kl["pid"]), 0)
        except (OSError, ValueError):
            kl = {}
    eintraege = []
    for x in liste():
        z = datetime.fromisoformat(x["at"]).astimezone()
        heute = datetime.now().astimezone().date()
        tag = "heute" if z.date() == heute else ("morgen" if z.date() == heute + timedelta(days=1) else z.strftime("%a %d.%m."))
        eintraege.append({**x, "zeit": z.strftime("%H:%M"), "tag": tag})
    return {"klingelt": kl.get("title", "") if kl else "", "klingelt_id": kl.get("id", "") if kl else "",
            "wecker": eintraege, **handy_info()}


def main():
    p = argparse.ArgumentParser(prog="wecker-sync", description="Wecker auf PC und Handy (ntfy)")
    u = p.add_subparsers(dest="befehl")
    s = u.add_parser("set")
    s.add_argument("--id", required=True)
    s.add_argument("--at", required=True)
    s.add_argument("--title", required=True)
    s.add_argument("--text", default="")
    r = u.add_parser("remove")
    r.add_argument("--id", required=True)
    li = u.add_parser("list")
    li.add_argument("--prefix", default="")
    st = u.add_parser("status")
    st.add_argument("--json", action="store_true")
    n = u.add_parser("neu")
    n.add_argument("zeit")
    n.add_argument("text", nargs="*")
    j = u.add_parser("jetzt")
    j.add_argument("title")
    j.add_argument("text", nargs="*")
    a = u.add_parser("aus")
    a.add_argument("--id")
    k = u.add_parser("klingeln")
    k.add_argument("--id", required=True)
    u.add_parser("handy")
    u.add_parser("neuer-kanal")
    u.add_parser("test")
    u.add_parser("nachplanen")
    u.add_parser("menue")
    arg = p.parse_args()

    if arg.befehl == "set":
        return setzen(arg.id, zeit_lesen(arg.at), arg.title, arg.text, quelle=arg.id.split("-")[0])
    if arg.befehl == "remove":
        return entfernen(arg.id)
    if arg.befehl == "list":
        print(json.dumps(liste(arg.prefix), ensure_ascii=False))
        return 0
    if arg.befehl == "status":
        k = konfig()
        if arg.json:
            print(json.dumps({"eingerichtet": True, "server": k["server"]}))
        return 0
    if arg.befehl == "neu":
        try:
            z = eingabe_lesen(arg.zeit)
        except ValueError:
            print(json.dumps({"ok": False, "fehler": "Uhrzeit nicht verstanden. Beispiele: 14:30, +20, 8.12. 9:00"}, ensure_ascii=False))
            return 1
        text = " ".join(arg.text).strip() or "Erinnerung"
        wid = "pc-" + z.strftime("%Y%m%d%H%M") + "-" + secrets.token_hex(2)
        code = setzen(wid, z, text, z.strftime("%H:%M Uhr"), quelle="pc")
        print(json.dumps({"ok": code == 0, "id": wid, "zeit": z.strftime("%d.%m. %H:%M"),
                          "fehler": "" if code == 0 else "Diese Zeit ist schon vorbei."}, ensure_ascii=False))
        return code
    if arg.befehl == "jetzt":
        wid = "sofort-" + str(int(time.time()))
        return klingeln_direkt(wid, arg.title, " ".join(arg.text))
    if arg.befehl == "aus":
        return aus(arg.id)
    if arg.befehl == "klingeln":
        return klingeln(arg.id)
    if arg.befehl == "handy":
        h = handy_info()
        print("1. ntfy-App aufs Handy (Play Store, F-Droid oder App Store).")
        print("2. Diesen Link öffnen oder den QR-Code scannen:")
        print("   " + h["link"])
        print(f"   (oder in der App „+“ → Kanal: {h['kanal']}  Server: {h['server']})")
        if h["qr"]:
            print("   QR-Code: " + h["qr"])
        print("3. Android: ntfy → Einstellungen → „Bei höchster Priorität dauerhaft alarmieren“ einschalten.")
        return 0
    if arg.befehl == "neuer-kanal":
        neuer_kanal()
        print("Neuer Kanal angelegt. Am Handy in ntfy den alten Kanal löschen und den neuen QR-Code scannen:")
        print("   " + handy_info()["link"])
        return 0
    if arg.befehl == "test":
        return setzen("test-" + str(int(time.time())), jetzt() + timedelta(seconds=20), "Test-Wecker", "Klingelt auf PC und Handy", quelle="test")
    if arg.befehl == "nachplanen":
        return nachplanen()
    if arg.befehl == "menue":
        print(json.dumps(menue(), ensure_ascii=False))
        return 0
    p.print_help()
    return 1


def klingeln_direkt(wid, title, text):
    w = {"at": jetzt().isoformat(), "title": title, "text": text, "gesendet": False}
    handy_senden(wid, w, sofort=True)
    Klingeln(wid, w).los()
    return 0


if __name__ == "__main__":
    sys.exit(main())
