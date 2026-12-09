# ──────────────────────────────────────────────────────────────────────
# Nutzer-Test: startet DEINE Konfiguration (Vorlage "pc", KDE) in einem
# virtuellen PC auf GitHub und spielt echte Abläufe durch:
#   1. Anmelden am Startbildschirm (falsches Passwort muss scheitern,
#      richtiges mit deutscher Tastatur muss klappen)
#   2. Hauptnutzer: Schreibtisch startet, Befehle sind da, sudo fragt nach Passwort
#   3. Gast-Nutzer: darf nichts am System ändern und nicht in deine Dateien schauen
#   4. Angreifer im selben Netz: welche Türen (Ports) sind offen?
# Ergebnis: bericht.md + Bildschirmfotos (Artefakt "nutzertest" auf GitHub).
# Gestartet von .github/workflows/nutzertest.yml. HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, inputs, einstellungen }:
let
  e = einstellungen // {
    # Im virtuellen PC: Kernel von NixOS statt CachyOS (der wird sonst 1 Std. gebaut).
    kernel = "lts";
    cpuScheduler = "standard";
    cachyosZwischenspeicher = false;
  };
  nutzer = e.benutzername;
  # Enthält ein "z": klappt nur, wenn der Anmeldebildschirm die DEUTSCHE Tastatur benutzt.
  passwort = "schatzkiste";
  # So tippt eine deutsche Tastatur "schatzkiste" (z liegt dort, wo im US-Layout das y ist).
  passwortTasten = "schatykiste";

  # Türen, die absichtlich offen sind (Programm → Grund). Alles andere ist ein Fund.
  erlaubteTcp = {
    "22000" = "Syncthing (Ordner abgleichen)";
    "53317" = "LocalSend (Dateien ans Handy)";
    "27036" = "Steam Remote Play";
    "27037" = "Steam Remote Play";
    "27040" = "Steam Spiele-Übertragung im Heimnetz";
  } // lib.listToAttrs (map (p: lib.nameValuePair (toString p) "KDE Connect (Handy)") (lib.range 1714 1764));
in
pkgs.testers.runNixOSTest {
  name = "nutzertest";
  globalTimeout = 3600;
  enableOCR = false;

  node.pkgsReadOnly = false;
  node.specialArgs = { einstellungen = e; inherit inputs; };

  nodes.pc = { ... }: {
    imports = [
      ../module
      inputs.nix-flatpak.nixosModules.nix-flatpak
    ];
    system.stateVersion = "26.11";
    boot.consoleLogLevel = lib.mkForce 7; # Test-Protokoll braucht alle Meldungen
    virtualisation = {
      memorySize = 6144;
      cores = 4;
      diskSize = 8192;
      resolution = { x = 1920; y = 1080; };
    };
    users.users.${nutzer}.initialPassword = lib.mkForce passwort;
    # Im Test gibt es kein Internet: Flatpak-Downloads nicht als Fehler zählen.
    services.flatpak.update.auto.enable = lib.mkForce false;
    services.flatpak.packages = lib.mkForce [ ];
    # Lynis: bekanntes Prüfprogramm, gibt jedem Linux eine Sicherheitsnote (0-100)
    environment.systemPackages = [ pkgs.lynis ];
  };

  nodes.angreifer = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.nmap pkgs.netcat-openbsd pkgs.openssh ];
  };

  testScript = ''
    import json
    import os

    bericht = []
    probleme = []

    def notiz(text):
        bericht.append(text)
        print(text)

    def pruefe(ok, gut, schlecht, wichtig=True):
        if ok:
            notiz("- ✅ " + gut)
        else:
            notiz(("- ❌ " if wichtig else "- ⚠️ ") + schlecht)
            if wichtig:
                probleme.append(schlecht)

    def als(nutzer, befehl):
        return "su - " + nutzer + " -s /bin/sh -c " + json.dumps(befehl)

    start_all()

    # ── 1. Start und Anmeldung ──────────────────────────────────────────
    notiz("## 1. Start und Anmeldung")
    pc.wait_for_unit("multi-user.target")
    pc.wait_for_unit("display-manager.service")
    pc.wait_until_succeeds("pgrep -f sddm-greeter", timeout=300)
    pc.sleep(20)
    pc.screenshot("1-anmeldebildschirm")
    pruefe(True, "PC startet bis zum Anmeldebildschirm", "")

    pc.send_chars("falsch123\n")
    pc.sleep(15)
    falsch_drin = pc.execute("pgrep -u ${nutzer} plasmashell")[0] == 0
    pruefe(not falsch_drin, "Falsches Passwort wird abgelehnt", "Falsches Passwort wurde ANGENOMMEN")

    pc.send_chars("${passwortTasten}\n")
    rc, _ = pc.execute("timeout 240 sh -c 'until pgrep -u ${nutzer} plasmashell; do sleep 2; done'")
    if rc != 0:
        # Zur Diagnose: klappt es mit US-Tastatur? Dann ist das Layout am Anmeldebildschirm falsch.
        pc.send_chars("${passwort}\n")
        rc2, _ = pc.execute("timeout 120 sh -c 'until pgrep -u ${nutzer} plasmashell; do sleep 2; done'")
        pruefe(False, "", "Anmeldung mit deutscher Tastatur scheitert" + (" (klappt nur mit US-Tastatur: Anmeldebildschirm hat das falsche Layout)" if rc2 == 0 else " (auch mit US-Tastatur nicht)"))
    else:
        pruefe(True, "Richtiges Passwort mit deutscher Tastatur (Passwort mit z) funktioniert", "")
    pc.sleep(40)
    pc.screenshot("2-schreibtisch")

    # ── 2. Hauptnutzer ──────────────────────────────────────────────────
    notiz("\n## 2. Hauptnutzer (${nutzer})")
    pruefe(pc.execute("pgrep -u ${nutzer} plasmashell")[0] == 0, "KDE-Schreibtisch läuft", "KDE-Schreibtisch läuft nicht")

    # Dienste, die im Test ohne Internet/Hardware scheitern dürfen
    egal = ["flatpak-managed-install", "waydroid", "mullvad", "ivpn", "smartd", "thermald", "brave-", "lesezeichen", "kalender", "wetter", "news", "btc", "cme", "fwupd", "hintergrund", "spotify", "wecker", "systemd-hwdb", "proton", "lumo", "plasma-ksplash"]  # ksplash = Ladebild, im virtuellen PC ohne Grafikkarte zu langsam
    def fehlgeschlagen(befehl):
        out = pc.succeed(befehl + " --failed --no-legend --plain | awk '{print $1}'").split()
        return [u for u in out if u and not any(x in u for x in egal)], [u for u in out if u and any(x in u for x in egal)]
    sysf, sysegal = fehlgeschlagen("systemctl")
    pruefe(not sysf, "Keine abgestürzten System-Dienste", "Abgestürzte System-Dienste: " + ", ".join(sysf))
    usrf, usregal = fehlgeschlagen("systemctl --user -M ${nutzer}@")
    pruefe(not usrf, "Keine abgestürzten Hintergrund-Programme des Nutzers", "Abgestürzte Nutzer-Programme: " + ", ".join(usrf))
    if sysegal or usregal:
        notiz("- ℹ️ Ohne Internet/echte Hardware nicht gestartet (normal im Test): " + ", ".join(sysegal + usregal))

    befehle = ["system-apply", "system-update", "system-test", "system-rollback", "system-help",
               "system-backup", "system-cleanup", "system-log", "config-update", "disk-check",
               "emergency-access", "github-connect", "sierrachart-start", "sierrachart-install",
               "ironbeam-start", "note", "screenshot"]
    fehlen = [b for b in befehle if pc.execute(als("${nutzer}", "command -v " + b))[0] != 0]
    pruefe(not fehlen, "Alle wichtigen Befehle sind vorhanden (" + str(len(befehle)) + ")", "Befehle fehlen: " + ", ".join(fehlen))
    rc, out = pc.execute(als("${nutzer}", "system-help </dev/null 2>&1 | head -40"))
    pruefe(rc == 0 and len(out.strip()) > 0, "system-help zeigt die Hilfe", "system-help funktioniert nicht")

    rc, _ = pc.execute(als("${nutzer}", "sudo -n true"))
    pruefe(rc != 0, "sudo verlangt ein Passwort (kein Admin ohne Passwort)", "sudo geht OHNE Passwort")
    rc, _ = pc.execute(als("${nutzer}", "echo ${passwort} | sudo -S -k true"))
    pruefe(rc == 0, "Mit Passwort darf der Hauptnutzer Admin-Aufgaben machen", "Hauptnutzer kommt auch mit Passwort nicht an sudo")
    rc, out = pc.execute("stat -c %a /home/${nutzer}")
    pruefe(out.strip() in ("700", "750"), "Eigener Ordner ist privat (" + out.strip() + ")", "Eigener Ordner ist für andere lesbar (" + out.strip() + ")")

    # ── 3. Gast ─────────────────────────────────────────────────────────
    notiz("\n## 3. Zweiter Nutzer ohne Admin-Rechte (gast)")
    pc.succeed("useradd -m gast && echo gast:gast123 | chpasswd")
    pruefe(pc.execute(als("gast", "sudo -n true"))[0] != 0, "Gast bekommt kein sudo", "Gast bekommt sudo")
    pruefe(pc.execute(als("gast", "echo gast123 | sudo -S -k true"))[0] != 0, "Gast bekommt auch mit eigenem Passwort kein sudo", "Gast wird mit eigenem Passwort Admin")
    pruefe(pc.execute(als("gast", "ls /home/${nutzer}"))[0] != 0, "Gast kann nicht in deine Dateien schauen", "Gast kann deine Dateien sehen")
    pruefe(pc.execute(als("gast", "cat /etc/shadow"))[0] != 0, "Gast kann die Passwort-Datei nicht lesen", "Gast kann /etc/shadow lesen")
    pruefe(pc.execute(als("gast", "touch /etc/nixos/x || touch /nix/var/nix/profiles/x"))[0] != 0, "Gast kann das System nicht verändern", "Gast kann Systemdateien schreiben")
    pruefe(pc.execute(als("gast", "timeout 20 system-apply </dev/null"))[0] != 0, "system-apply bricht beim Gast ab", "Gast kann system-apply ausführen", wichtig=False)
    rc, out = pc.execute(als("gast", "pkexec --disable-internal-agent true </dev/null"))
    pruefe(rc != 0, "Gast bekommt keine Admin-Rechte über pkexec", "Gast bekommt Admin-Rechte über pkexec")

    # ── 4. Angreifer im selben Netz ─────────────────────────────────────
    notiz("\n## 4. Angreifer im selben Netz (z.B. fremdes WLAN)")
    angreifer.wait_for_unit("multi-user.target")
    angreifer.wait_until_succeeds("ping -c1 pc", timeout=60)
    out = angreifer.succeed("nmap -Pn -sT -p- --min-rate 2000 -oG - pc | grep -o '[0-9]*/open/tcp' | cut -d/ -f1 || true")
    offen = sorted(set(out.split()), key=int)
    erlaubt = json.loads('${builtins.toJSON erlaubteTcp}')
    fremd = [p for p in offen if p not in erlaubt]
    notiz("- ℹ️ Offene TCP-Türen: " + (", ".join(p + " (" + erlaubt.get(p, "UNBEKANNT") + ")" for p in offen) or "keine"))
    pruefe(not fremd, "Keine unerwarteten offenen Türen", "Unerwartete offene Türen: " + ", ".join(fremd))
    pruefe("22" not in offen, "Fernzugriff (SSH) ist zu", "SSH ist von außen erreichbar")
    out = angreifer.succeed("nmap -Pn -sU -p 5353,21027,22000,47811,47812,53317,1716 pc -oG - | tr ',' '\\n' | grep -o '[0-9]*/open[^/]*/udp' | cut -d/ -f1 || true")
    notiz("- ℹ️ Antwortende UDP-Türen: " + (", ".join(sorted(set(out.split()))) or "keine"))

    # Ging der PC durch den Scan kaputt?
    pruefe(pc.execute("pgrep -u ${nutzer} plasmashell")[0] == 0, "Schreibtisch läuft nach dem Angriff weiter", "Schreibtisch ist nach dem Scan abgestürzt")
    pc.screenshot("3-nach-dem-angriff")

    # ── 5. Sicherheitsnote (Lynis) ──────────────────────────────────────
    notiz("\n## 5. Sicherheitsnote von Lynis")
    pc.execute("lynis audit system --quick --no-colors --no-log --report-file /tmp/lynis.dat > /tmp/lynis.txt 2>&1")
    rc, note = pc.execute("grep -m1 '^hardening_index=' /tmp/lynis.dat | cut -d= -f2")
    note = note.strip() or "?"
    notiz("- ℹ️ Lynis-Sicherheitsnote: **" + note + " von 100**")
    _, warnungen = pc.execute("grep '^warning\\[\\]=' /tmp/lynis.dat | cut -d'|' -f1,2 | sed 's/^warning\\[\\]=//' | sort -u")
    for w in [x for x in warnungen.splitlines() if x.strip()][:20]:
        notiz("- ⚠️ Lynis-Warnung: " + w.replace("|", ": "))
    _, tipps = pc.execute("grep -c '^suggestion\\[\\]=' /tmp/lynis.dat")
    notiz("- ℹ️ Lynis-Verbesserungsvorschläge: " + tipps.strip() + " (Liste im Artefakt: lynis.txt)")
    pc.copy_from_machine("/tmp/lynis.txt", "")
    pc.copy_from_machine("/tmp/lynis.dat", "")

    # ── Ergebnis ────────────────────────────────────────────────────────
    kopf = "# Nutzer-Test: " + ("alles in Ordnung ✅" if not probleme else str(len(probleme)) + " Problem(e) ❌") + "\n"
    with open(os.path.join(os.environ.get("out", "."), "bericht.md"), "w") as f:
        f.write(kopf + "\n" + "\n".join(bericht) + "\n")
    with open(os.path.join(os.environ.get("out", "."), "probleme.txt"), "w") as f:
        f.write("\n".join(probleme))
  '';
}
