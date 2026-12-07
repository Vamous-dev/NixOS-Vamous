# Meta+Strg+V in Android-Apps: tippt die PC-Zwischenablage (z.B. ein Passwort
# aus Bitwarden) Taste für Taste ins angeklickte Feld, wie deine echte Tastatur.
# Geht auch dort, wo Android das Einfügen mit Strg+V nicht annimmt.
#
# Android benutzt das deutsche Tastatur-Layout (android-fix). Darum wird jedes
# Zeichen in die Taste übersetzt, die du auf deiner deutschen Tastatur drücken
# würdest (z.B. "z" → Taste rechts neben T, "@" → AltGr+Q).
# Der Text steht nie im Klartext in der Prozessliste (nur Tastencodes).
#
# HIER MUSST DU NICHTS ÄNDERN.
import os
import subprocess
import sys
import time

SHIFT, ALTGR, SPACE = 42, 100, 57

# Zeichen → (Modifier, Taste) nach Linux-Tastencodes, deutsches Layout
TASTEN = {}


def setze(zeichen, taste, mod=None):
    TASTEN[zeichen] = (mod, taste, False)


def tot(zeichen, taste, mod=None):
    # "Tote" Tasten (^ ´ `): Taste und danach Leertaste ergibt das Zeichen
    TASTEN[zeichen] = (mod, taste, True)


for buchstabe, taste in zip("qwertzuiop", [16, 17, 18, 19, 20, 21, 22, 23, 24, 25]):
    setze(buchstabe, taste)
    setze(buchstabe.upper(), taste, SHIFT)
for buchstabe, taste in zip("asdfghjkl", [30, 31, 32, 33, 34, 35, 36, 37, 38]):
    setze(buchstabe, taste)
    setze(buchstabe.upper(), taste, SHIFT)
for buchstabe, taste in zip("yxcvbnm", [44, 45, 46, 47, 48, 49, 50]):
    setze(buchstabe, taste)
    setze(buchstabe.upper(), taste, SHIFT)
for umlaut, taste in (("ü", 26), ("ö", 39), ("ä", 40)):
    setze(umlaut, taste)
    setze(umlaut.upper(), taste, SHIFT)

for ziffer, taste in zip("1234567890", range(2, 12)):
    setze(ziffer, taste)
for zeichen, taste in zip('!"§$%&/()=', range(2, 12)):
    setze(zeichen, taste, SHIFT)
for zeichen, taste in (("²", 3), ("³", 4), ("{", 8), ("[", 9), ("]", 10), ("}", 11)):
    setze(zeichen, taste, ALTGR)

setze("ß", 12)
setze("?", 12, SHIFT)
setze("\\", 12, ALTGR)
setze("+", 27)
setze("*", 27, SHIFT)
setze("~", 27, ALTGR)
setze("#", 43)
setze("'", 43, SHIFT)
setze("<", 86)
setze(">", 86, SHIFT)
setze("|", 86, ALTGR)
setze(",", 51)
setze(";", 51, SHIFT)
setze(".", 52)
setze(":", 52, SHIFT)
setze("-", 53)
setze("_", 53, SHIFT)
setze("@", 16, ALTGR)
setze("€", 18, ALTGR)
setze("µ", 50, ALTGR)
setze(" ", SPACE)
setze("°", 41, SHIFT)
tot("^", 41)
tot("´", 13)
tot("`", 13, SHIFT)

# Tasten, die du für Meta+Strg+V gerade noch hältst: erst loslassen,
# sonst wird aus "a" ein Strg+A (alles markieren).
LOSLASSEN = [125, 126, 29, 97, 42, 54, 56, 100]


def melde(titel, text, dringend=False):
    befehl = ["notify-send", "-a", "Android"]
    if dringend:
        befehl += ["-u", "critical"]
    subprocess.run(befehl + [titel, text], check=False)


def folge(text):
    ereignisse = []
    for zeichen in text:
        mod, taste, tote_taste = TASTEN[zeichen]
        if mod:
            ereignisse.append("{}:1".format(mod))
        ereignisse += ["{}:1".format(taste), "{}:0".format(taste)]
        if mod:
            ereignisse.append("{}:0".format(mod))
        if tote_taste:
            ereignisse += ["{}:1".format(SPACE), "{}:0".format(SPACE)]
    return ereignisse


def main():
    text = subprocess.run(["wl-paste", "--no-newline", "--type", "text"],
                          capture_output=True).stdout.decode("utf-8", "replace")
    text = text.rstrip("\r\n")
    if not text:
        melde("Zwischenablage ist leer",
              "Erst in Bitwarden kopieren, dann ins Android-Feld klicken, dann Meta+Strg+V.")
        return 0
    if len(text) > 500:
        melde("Zu lang zum Eintippen", "Meta+Strg+V ist für Passwörter und kurze Texte gedacht.")
        return 0
    fehlt = sum(1 for z in text if z not in TASTEN)
    if fehlt:
        melde("Nicht eintippbar",
              "{} Zeichen gibt es auf der deutschen Tastatur nicht. Bitte von Hand tippen.".format(fehlt),
              dringend=True)
        return 1

    os.environ.setdefault("YDOTOOL_SOCKET", "/run/ydotoold/socket")
    time.sleep(0.25)  # du lässt die Tasten gerade los
    subprocess.run(["ydotool", "key"] + ["{}:0".format(t) for t in LOSLASSEN],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    ergebnis = subprocess.run(["ydotool", "key", "--key-delay", "8"] + folge(text),
                              stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    if ergebnis.returncode != 0:
        melde("Eintippen ging nicht", "Bitte einmal ab- und wieder anmelden, dann nochmal.", dringend=True)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
