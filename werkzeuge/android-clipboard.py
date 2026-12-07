# Zwischenablage PC → Android, damit in Android-Apps einfach Strg+V geht.
#
# Android 13 in Waydroid fragt beim Einfügen die "Zwischenablage-Stelle"
# vendor.waydroid.clipboard (im Android-Grafikdienst) ab. Dieses Skript schreibt
# jeden neuen PC-Text (z.B. ein Passwort aus Bitwarden) direkt dort hinein.
# Läuft über "wl-paste --watch" (Dienst android-zwischenablage), Text kommt
# über stdin (nie als Argument, damit Passwörter nicht in der Prozessliste stehen).
#
#   android-clipboard-push          Text von stdin nach Android
#   android-clipboard-push --test   zeigt, ob Android denselben Text hat wie der PC
#
# HIER MUSST DU NICHTS ÄNDERN.
import configparser
import os
import subprocess
import sys

import gbinder

FQ = "vendor.waydroid.clipboard@1.0::IWaydroidClipboard"
SEND, GET = 1, 2  # Reihenfolge der Methoden in IWaydroidClipboard.hal
MAX_BYTES = 1_000_000


def client():
    cfg = configparser.ConfigParser()
    cfg.read("/var/lib/waydroid/waydroid.cfg")
    node = cfg.get("waydroid", "hwbinder", fallback="hwbinder")
    sm = gbinder.ServiceManager("/dev/" + node, "hidl", "hidl")
    if not sm.is_present():
        return None
    remote, _ = sm.get_service_sync(FQ + "/default")
    if remote is None:
        return None
    return gbinder.Client(remote, FQ)


def android_text(c):
    reply, status = c.transact_sync_reply(GET, c.new_request())
    if status != 0 or reply is None:
        return None
    reader = reply.init_reader()
    ok, code = reader.read_int32()  # HIDL-Status, 0 = in Ordnung
    if not ok or code != 0:
        return None
    try:
        return reader.read_hidl_string()
    except Exception:
        return None


def push(text):
    c = client()
    if c is None:
        return 0  # Android läuft gerade nicht
    # Hat Android den Text schon? Dann nichts tun (verhindert eine Endlosschleife,
    # weil Android den Text manchmal selbst zurück auf den PC legt).
    if android_text(c) == text:
        return 0
    req = c.new_request()
    req.append_hidl_string(text)
    c.transact_sync_reply(SEND, req)
    return 0


def test():
    pc = subprocess.run(["wl-paste", "--no-newline", "--type", "text"],
                        capture_output=True).stdout.decode("utf-8", "replace")
    c = client()
    if c is None:
        print("Android läuft nicht. Erst eine Android-App öffnen, dann nochmal.")
        return 1
    an = android_text(c)
    if an is None:
        print("Android antwortet nicht auf die Zwischenablage-Frage.")
        return 1
    if an == pc:
        print("OK: Android hat denselben Text wie der PC ({} Zeichen).".format(len(pc)))
        return 0
    print("ANDERS: PC {} Zeichen, Android {} Zeichen.".format(len(pc), len(an)))
    return 1


def main():
    if "--test" in sys.argv[1:]:
        return test()
    data = sys.stdin.buffer.read(MAX_BYTES + 1)
    if not data or len(data) > MAX_BYTES:
        return 0
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        return 0  # Bilder usw. gehen nicht nach Android
    return push(text)


if __name__ == "__main__":
    sys.exit(main())
