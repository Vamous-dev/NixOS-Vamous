# ──────────────────────────────────────────────────────────────────────
# Monitore fest einstellen (Liste "monitore" in geraete/<gerät>.nix, nur KDE).
# Jeder Monitor wird an seinem Namen (EDID) erkannt, egal an welchem Anschluss.
# Wird bei jeder Anmeldung angewendet. Fehlt ein Monitor, wird er übersprungen.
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

    MONITORE = json.loads(r"""${builtins.toJSON e.monitore}""")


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


    def main():
        time.sleep(5)
        da = anschluesse()
        befehle = []
        for m in MONITORE:
            treffer = [a for a, n in da.items() if m["name"].lower() in n.lower()]
            if not treffer:
                print(f"Monitor {m['name']} nicht gefunden, übersprungen.")
                continue
            o = "output." + treffer[0]
            befehle += [
                f"{o}.enable",
                f"{o}.mode.{m['aufloesung']}@{m['hz']}",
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
