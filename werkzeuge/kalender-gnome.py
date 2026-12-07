"""kalender-gnome: bringt den Kalender-Freigabe-Link (z. B. Proton Calendar) in GNOME.

GNOME hat keine Schreibtisch-Widgets, dafür einen eingebauten Kalender: Termine stehen
dann im Menü der Uhr oben in der Mitte und in der App „Kalender“, Erinnerungen kommen
als normale GNOME-Meldung. Dieser Helfer legt dafür je Link eine Kalender-Quelle an
(~/.config/evolution/sources/nixos-kalender-N.source). Nur lesen, wie unter KDE.

Der Link ist derselbe wie beim KDE-Kalender-Widget: ~/.config/nixos-config/kalender-link
(nur für dich lesbar, nie im Config-Repo).

  kalender-gnome           Quellen an den Link anpassen (läuft bei jeder Anmeldung)
  kalender-gnome --link    Link einmal eintragen (fragt danach) und übernehmen
  kalender-gnome --remove  Link und Quellen wieder entfernen
"""
import getpass
import glob
import os
import subprocess
import sys
import urllib.parse

LINK_DATEI = os.path.expanduser("~/.config/nixos-config/kalender-link")
QUELLEN = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "evolution", "sources")
FARBEN = ["#6D4AFF", "#2E8B57", "#D9822B", "#C2417B", "#2F7FD1"]


def links_lesen():
    try:
        with open(LINK_DATEI) as f:
            return [z.strip() for z in f if z.strip() and not z.startswith("#")]
    except OSError:
        return []


def links_schreiben(links):
    os.makedirs(os.path.dirname(LINK_DATEI), exist_ok=True)
    fd = os.open(LINK_DATEI + ".neu", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        f.write("\n".join(links) + "\n")
    os.replace(LINK_DATEI + ".neu", LINK_DATEI)


def wert(text):
    # Schlüsseldatei-Werte: Zeilenumbrüche und \\ maskieren (kommen in Links nicht vor)
    return text.replace("\\", "\\\\").replace("\n", "")


def quelle(nummer, link):
    teile = urllib.parse.urlsplit(link)
    name = "Proton Kalender" if "proton" in (teile.hostname or "") else "Kalender"
    if nummer > 0:
        name += f" {nummer + 1}"
    return f"""[Data Source]
DisplayName={name}
Enabled=true
Parent=webcal-stub

[Calendar]
BackendName=webcal
Color={FARBEN[nummer % len(FARBEN)]}
Selected=true

[Alarms]
IncludeMe=true

[Authentication]
Host={wert(teile.hostname or "")}
Method=none
Port={teile.port or 443}
User=

[Offline]
StaySynchronized=true

[Refresh]
Enabled=true
IntervalMinutes=15

[Security]
Method=tls

[WebDAV Backend]
ResourcePath={wert(teile.path or "/")}
ResourceQuery={wert(teile.query)}
"""


def abgleichen():
    os.makedirs(QUELLEN, mode=0o700, exist_ok=True)
    links = [lk for lk in links_lesen() if lk.startswith("https://")]
    soll = {}
    for i, link in enumerate(links):
        soll[os.path.join(QUELLEN, f"nixos-kalender-{i + 1}.source")] = quelle(i, link)
    geaendert = False
    for pfad in glob.glob(os.path.join(QUELLEN, "nixos-kalender-*.source")):
        if pfad not in soll:
            os.remove(pfad)
            geaendert = True
    for pfad, inhalt in soll.items():
        try:
            with open(pfad) as f:
                if f.read() == inhalt:
                    continue
        except OSError:
            pass
        fd = os.open(pfad + ".neu", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f:
            f.write(inhalt)
        os.replace(pfad + ".neu", pfad)
        geaendert = True
    if geaendert:
        # Der Kalender-Dienst liest neue Quellen beim nächsten Start; jetzt neu starten
        subprocess.run(["systemctl", "--user", "try-restart", "evolution-source-registry.service"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    return len(links)


def main():
    arg = sys.argv[1:]
    if arg[:1] == ["--link"]:
        print("Kalender-Link einfügen (Proton Calendar → Einstellungen → Kalender → Teilen →")
        print("„Mit jedem teilen“ → Link erstellen → Vollansicht → Kopieren). Er bleibt nur auf diesem PC.")
        link = (arg[1] if len(arg) > 1 else getpass.getpass("Link (unsichtbar): ")).strip()
        if link.startswith("webcal://"):
            link = "https://" + link[len("webcal://"):]
        if not link.startswith("https://"):
            print("Der Link muss mit https:// anfangen. Nichts geändert.")
            return 1
        links = links_lesen()
        if link not in links:
            links.append(link)
        links_schreiben(links)
        n = abgleichen()
        print(f"Fertig: {n} Kalender. Termine stehen gleich im Menü der Uhr (oben Mitte) und in der App Kalender.")
        return 0
    if arg[:1] == ["--remove"]:
        try:
            os.remove(LINK_DATEI)
        except OSError:
            pass
        abgleichen()
        print("Kalender-Link entfernt.")
        return 0
    abgleichen()
    return 0


if __name__ == "__main__":
    sys.exit(main())
