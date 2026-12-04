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


    def empfohlen(anschluss, aufloesung):
        """Modus mit der vom Monitor empfohlenen (sonst höchsten) Bildrate."""
        try:
            info = json.loads(subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True).stdout)
        except (ValueError, OSError):
            return aufloesung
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


    def main():
        time.sleep(5)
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
            modus = f"{m['aufloesung']}@{m['hz']}" if m["hz"] else empfohlen(anschluss, m["aufloesung"])
            befehle += [
                f"{o}.enable",
                f"{o}.mode.{modus}",
                f"{o}.position.{m['x']},{m['y']}",
                f"{o}.scale.1",
                f"{o}.rotation.{m['drehung']}",
                f"{o}.priority.{m['prioritaet']}",
                f"{o}.hdr.{'enable' if m['hdr'] else 'disable'}",
                f"{o}.rgbrange.automatic",
            ]
            if "vrr" in m:
                befehle.append(f"{o}.vrrpolicy.{m['vrr']}")
        # Einzeln anwenden: geht eine Einstellung nicht, klappen die anderen trotzdem
        for b in befehle:
            subprocess.run(["kscreen-doctor", b], check=False, capture_output=True)
        print(f"{len(befehle)} Monitor-Einstellungen angewendet.")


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
    };
  };
  # Screen Tearing im Vollbild erlauben (für Spiele, wie bisher)
  environment.etc."xdg/kwinrc".text = ''
    [Compositing]
    AllowTearing=true
  '';
}
