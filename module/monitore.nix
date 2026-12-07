# ──────────────────────────────────────────────────────────────────────
# Monitore fest einstellen (Liste "monitore" in geraete/<gerät>.nix, nur KDE).
# Jeder Monitor wird an seinem Namen (EDID) erkannt, egal an welchem Anschluss.
# Wird bei jeder Anmeldung und beim Ein-/Ausstecken angewendet.
# Weitere Anordnungen (z.B. nur 2 Monitore): "monitoreWeitere" in geraete/<gerät>.nix.
# Genommen wird die erste Anordnung, bei der ALLE ihre Monitore angeschlossen sind.
# hz = 0 heißt: die Bildrate, die der Monitor selbst empfiehlt.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  aktiv = e.desktop == "kde" && e.monitore != [ ];

  skript = pkgs.writers.writePython3Bin "monitore-einstellen" { flakeIgnore = [ "E501" ]; } ''
    import glob
    import json
    import os
    import subprocess
    import time

    ANORDNUNGEN = json.loads(r"""${builtins.toJSON ([ e.monitore ] ++ e.monitoreWeitere)}""")


    def edid_name(pfad):
        try:
            daten = open(pfad, "rb").read()
        except OSError:
            return ""
        for i in range(54, 126, 18):
            block = daten[i:i + 18]
            if len(block) == 18 and block[:3] == b"\x00\x00\x00" and block[3] == 0xFC:
                return block[5:].split(b"\n")[0].decode("ascii", "ignore").strip()
        return ""


    def anschluesse():
        gefunden = {}
        for pfad in glob.glob("/sys/class/drm/card*-*/edid"):
            ordner = os.path.dirname(pfad)
            try:
                if open(os.path.join(ordner, "status")).read().strip() != "connected":
                    continue
            except OSError:
                continue
            anschluss = os.path.basename(ordner).split("-", 1)[1]
            gefunden[anschluss] = edid_name(pfad)
        return gefunden


    def finde(m, da):
        treffer = [a for a, n in da.items() if m["name"].lower() in n.lower()]
        return treffer[0] if treffer else None


    def lies_info():
        """Aktueller Zustand aller Monitore. Wartet, bis KDE die Bildschirme kennt
        (direkt nach der Anmeldung ist der Dienst dafür oft noch nicht bereit)."""
        for _ in range(30):
            try:
                r = subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True, timeout=10)
                info = json.loads(r.stdout)
                if info.get("outputs"):
                    return info
            except (ValueError, OSError, subprocess.TimeoutExpired):
                pass
            time.sleep(2)
        return None


    def empfohlen(info, anschluss, aufloesung):
        """Modus mit der vom Monitor empfohlenen (sonst höchsten) Bildrate."""
        breite, hoehe = (int(x) for x in aufloesung.split("x"))
        for o in info.get("outputs", []):
            if o.get("name") != anschluss:
                continue
            passend = [m for m in o.get("modes", []) if m["size"]["width"] == breite and m["size"]["height"] == hoehe]
            if not passend:
                return aufloesung
            bevorzugt = [m for m in passend if m["id"] in o.get("preferredModes", [])]
            wahl = (bevorzugt or sorted(passend, key=lambda m: m["refreshRate"]))[-1]
            return wahl["id"]
        return aufloesung


    DREHUNG = {"normal": 1, "left": 2, "inverted": 4, "right": 8}
    VRR = {"never": 0, "always": 1, "automatic": 2}


    def noetig(aktuell, m, modus):
        """Nur Einstellungen schicken, die sich wirklich ändern. Was der Monitor
        nicht kennt (z.B. HDR), wird gar nicht erst versucht."""
        if aktuell is None:
            return ["enable", "mode", "position", "scale", "rotation", "priority"]
        weg = []
        if not aktuell.get("enabled", True):
            weg.append("enable")
        modi = {x.get("id"): x for x in aktuell.get("modes", [])}
        jetzt = modi.get(aktuell.get("currentModeId"), {})
        groesse = jetzt.get("size", {})
        if "@" in modus:
            ziel_groesse, ziel_hz = modus.split("@")
        else:
            ziel = modi.get(modus, {})
            ziel_groesse = f"{ziel.get('size', {}).get('width')}x{ziel.get('size', {}).get('height')}"
            ziel_hz = ziel.get("refreshRate")
        if f"{groesse.get('width')}x{groesse.get('height')}" != ziel_groesse or abs(float(jetzt.get("refreshRate") or 0) - float(ziel_hz or 0)) > 1:
            weg.append("mode")
        pos = aktuell.get("pos", {})
        if (pos.get("x"), pos.get("y")) != (m["x"], m["y"]):
            weg.append("position")
        if abs(float(aktuell.get("scale", 1)) - 1) > 0.01:
            weg.append("scale")
        if aktuell.get("rotation") != DREHUNG.get(m["drehung"], 1):
            weg.append("rotation")
        if aktuell.get("priority") != m["prioritaet"]:
            weg.append("priority")
        if "hdr" in aktuell and bool(aktuell.get("hdr")) != bool(m["hdr"]):
            weg.append("hdr")
        if "vrr" in m and "vrrPolicy" in aktuell and aktuell.get("vrrPolicy") != VRR.get(m["vrr"]):
            weg.append("vrr")
        return weg


    def main():
        time.sleep(5)
        info = lies_info()
        if info is None:
            print("KDE kennt die Bildschirme noch nicht, nichts geändert (nächste Anmeldung).")
            return
        aktuelle = {o.get("name"): o for o in info.get("outputs", [])}
        da = anschluesse()
        # Erste Anordnung, bei der alle Monitore da sind. Sonst die erste (so viel wie möglich).
        monitore = next((a for a in ANORDNUNGEN if all(finde(m, da) for m in a)), ANORDNUNGEN[0])
        print(f"Anordnung mit {len(monitore)} Monitoren.")
        befehle = []
        for m in monitore:
            anschluss = finde(m, da)
            if not anschluss:
                print(f"Monitor {m['name']} nicht gefunden, übersprungen.")
                continue
            o = "output." + anschluss
            modus = f"{m['aufloesung']}@{m['hz']}" if m["hz"] else empfohlen(info, anschluss, m["aufloesung"])
            alle = {
                "enable": f"{o}.enable",
                "mode": f"{o}.mode.{modus}",
                "position": f"{o}.position.{m['x']},{m['y']}",
                "scale": f"{o}.scale.1",
                "rotation": f"{o}.rotation.{m['drehung']}",
                "priority": f"{o}.priority.{m['prioritaet']}",
                "hdr": f"{o}.hdr.{'enable' if m['hdr'] else 'disable'}",
                "vrr": f"{o}.vrrpolicy.{m.get('vrr', 'automatic')}",
            }
            befehle += [alle[k] for k in noetig(aktuelle.get(anschluss), m, modus)]
        if not befehle:
            print("Monitore stehen schon richtig.")
            return
        # Einzeln anwenden: geht eine Einstellung nicht, klappen die anderen trotzdem
        for b in befehle:
            try:
                subprocess.run(["kscreen-doctor", b], check=False, capture_output=True, timeout=15)
            except (OSError, subprocess.TimeoutExpired):
                print(f"Nicht geklappt: {b}")
            time.sleep(0.3)
        print(f"{len(befehle)} Monitor-Einstellungen angewendet: {' '.join(befehle)}")


    main()
  '';
in
lib.mkIf aktiv {
  environment.systemPackages = [ skript ];
  # Monitor ein- oder ausgesteckt: Anordnung neu wählen
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="drm", RUN+="${pkgs.systemd}/bin/systemctl --no-block --machine=${e.benutzername}@.host --user start monitore-einstellen.service"
  '';
  systemd.user.services.monitore-einstellen = {
    description = "Monitore fest einstellen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "plasma-kwin_wayland.service" ];
    path = [ pkgs.kdePackages.libkscreen ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${skript}/bin/monitore-einstellen";
      # Stürzt kscreen-doctor einmal ab (z.B. kurz nach der Anmeldung), keine
      # "Dienstabsturz"-Meldung: ohne Speicherabbild meldet das Absturz-System nichts.
      LimitCORE = 0;
    };
  };
  # Screen Tearing im Vollbild erlauben (für Spiele, wie bisher)
  environment.etc."xdg/kwinrc".text = ''
    [Compositing]
    AllowTearing=true
  '';
}
