# ──────────────────────────────────────────────────────────────────────
# Brave: KEINE Richtlinien (Brave ist ganz normal, nichts gesperrt).
# Die Konfiguration legt nur deine Lesezeichen als NORMALE Lesezeichen an:
#   Ordner "Meine Lesezeichen" und "Start" ganz links in der Lesezeichenleiste.
# Du kannst sie in Brave frei ändern. Änderst du die Liste in persoenlich.nix,
# werden diese zwei Ordner beim nächsten Anmelden neu geschrieben
# (alles andere in Brave bleibt unangetastet).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;

  ordner = [
    { name = "Meine Lesezeichen"; children = e.lesezeichen; }
  ] ++ lib.optional (e.browserStartseiten != [ ]) {
    name = "Start";
    children = map (u: { name = lib.removePrefix "www." (builtins.elemAt (lib.splitString "/" u) 2); url = u; }) e.browserStartseiten;
  };
  daten = pkgs.writeText "brave-lesezeichen.json" (builtins.toJSON ordner);
  kennung = builtins.substring 0 12 (builtins.hashString "sha256" (builtins.toJSON ordner));

  eintragen = pkgs.writers.writePython3Bin "brave-lesezeichen" { flakeIgnore = [ "E501" ]; } ''
    import json
    import os
    import subprocess
    import sys
    import time
    import uuid

    profil = os.path.expanduser("~/.config/BraveSoftware/Brave-Browser/Default")
    datei = os.path.join(profil, "Bookmarks")
    merker = os.path.expanduser("~/.local/state/nixos-config/brave-lesezeichen-${kennung}")

    if os.path.exists(merker):
        sys.exit(0)
    if subprocess.run(["${pkgs.procps}/bin/pgrep", "-x", "brave"], capture_output=True).returncode == 0:
        print("Brave läuft gerade, Lesezeichen kommen beim nächsten Anmelden.")
        sys.exit(0)

    jetzt = str(int((time.time() + 11644473600) * 1000000))
    naechste_id = [1]


    def ids(knoten):
        try:
            naechste_id[0] = max(naechste_id[0], int(knoten.get("id", "0")) + 1)
        except ValueError:
            pass
        for k in knoten.get("children", []):
            ids(k)


    def ordner(name):
        return {"type": "folder", "name": name, "children": [], "date_added": jetzt, "date_modified": jetzt}


    def baue(eintrag):
        knoten = {"name": eintrag.get("name", ""), "date_added": jetzt, "guid": str(uuid.uuid4())}
        knoten["id"] = str(naechste_id[0])
        naechste_id[0] += 1
        if "children" in eintrag:
            knoten.update(type="folder", date_modified=jetzt, children=[baue(k) for k in eintrag["children"]])
        else:
            knoten.update(type="url", url=eintrag["url"])
        return knoten


    if os.path.exists(datei):
        with open(datei, encoding="utf-8") as f:
            inhalt = json.load(f)
    else:
        inhalt = {"version": 1, "roots": {}}
    wurzeln = inhalt.setdefault("roots", {})
    for schluessel, name in (("bookmark_bar", "Lesezeichenleiste"), ("other", "Weitere Lesezeichen"), ("synced", "Mobile Lesezeichen")):
        if schluessel not in wurzeln:
            wurzeln[schluessel] = ordner(name)
    for w in wurzeln.values():
        if isinstance(w, dict):
            ids(w)
    for nr, w in enumerate(("bookmark_bar", "other", "synced")):
        wurzeln[w].setdefault("id", str(naechste_id[0] + nr))
    naechste_id[0] += 3

    leiste = wurzeln["bookmark_bar"]
    # Unsere alten Ordner entfernen (erkennbar an meta_info), eigene Lesezeichen bleiben
    leiste["children"] = [k for k in leiste.get("children", []) if k.get("meta_info", {}).get("nixos-config") != "1"]
    with open("${daten}", encoding="utf-8") as f:
        neu = [baue(o) for o in json.load(f)]
    for o in neu:
        o["meta_info"] = {"nixos-config": "1"}
    leiste["children"] = neu + leiste["children"]
    inhalt.pop("checksum", None)  # Brave rechnet die Prüfsumme selbst neu

    os.makedirs(profil, exist_ok=True)
    with open(datei + ".neu", "w", encoding="utf-8") as f:
        json.dump(inhalt, f, ensure_ascii=False, indent=3)
    os.replace(datei + ".neu", datei)
    os.makedirs(os.path.dirname(merker), exist_ok=True)
    open(merker, "w").close()
    print("Lesezeichen in Brave eingetragen.")
  '';
in
lib.mkIf e.brave {
  # Standard-Browser für Links aus anderen Programmen (z. B. Claude-Anmeldung): Brave
  xdg.mime.defaultApplications = lib.genAttrs [
    "text/html" "x-scheme-handler/http" "x-scheme-handler/https" "application/xhtml+xml"
  ] (_: "brave-browser.desktop");

  environment.systemPackages = [ eintragen ];

  # Beim Anmelden, bevor Brave automatisch startet
  systemd.user.services.brave-lesezeichen = {
    description = "Lesezeichen in Brave eintragen";
    wantedBy = [ "graphical-session-pre.target" ];
    before = [ "graphical-session.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${eintragen}/bin/brave-lesezeichen"; };
  };
}
