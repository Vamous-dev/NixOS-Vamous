# ──────────────────────────────────────────────────────────────────────
# Brave: KEINE Richtlinien (Brave ist ganz normal, nichts gesperrt).
# Die Konfiguration legt nur deine Lesezeichen als NORMALE Lesezeichen an:
#   Ordner "Meine Lesezeichen" und "Start" ganz links in der Lesezeichenleiste.
# Du kannst sie in Brave frei ändern. Neue Ordner aus persoenlich.nix kommen beim
# nächsten Anmelden dazu. Vorhandene Ordner (gleicher Name) werden NIE überschrieben.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;

  ordner = [
    { name = "Meine Lesezeichen"; children = e.lesezeichen; }
  ] ++ (e.weitereLesezeichenOrdner or [ ])
  # Ordner "CME": Liquidity Tool + CME-Doku auf Atlassian (gehört zu cmeLiquiditaet).
  # Gibt es den Ordner schon, kommen nur die fehlenden Links dazu.
  ++ lib.optional (e.cmeLiquiditaet or true) {
    name = "CME";
    children = [
      { name = "CME Liquidity Tool"; url = "https://www.cmegroup.com/tools-information/cme-liquidity-tool.html"; }
      { name = "CME Liquidity Tool – User Guide"; url = "https://www.cmegroup.com/education/demos-and-tutorials/cme-liquidity-tool-user-guide.html"; }
      { name = "CME Client Systems Wiki (Atlassian)"; url = "https://cmegroupclientsite.atlassian.net/wiki/spaces/EPICSANDBOX/overview"; }
      { name = "CME Liquidity Tool Datasets (Atlassian)"; url = "https://cmegroupclientsite.atlassian.net/wiki/spaces/EPICSANDBOX/pages/457223773/CME+Liquidity+Tool+Datasets"; }
    ];
  }
  ++ lib.optional (e.browserStartseiten != [ ]) {
    name = "Start";
    children = map (u: { name = lib.removePrefix "www." (builtins.elemAt (lib.splitString "/" u) 2); url = u; }) e.browserStartseiten;
  }
  # Einzelne Links direkt in der Lesezeichenleiste (ohne Ordner), z. B. GitHub
  ++ (e.leistenLinks or [ ])
  # YouTube für Unterhaltung, immer direkt in der Leiste (zusätzlich zu FreeTube).
  # Nur einmal eingetragen: löschst du es in Brave, kommt es nicht wieder.
  ++ [ { name = "YouTube"; url = "https://www.youtube.com/"; } ];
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

    pw_merker = os.path.expanduser("~/.local/state/nixos-config/brave-passwoerter-aus")
    startseite = ${builtins.toJSON (e.braveStartseite or "")}
    start_merker = os.path.expanduser("~/.local/state/nixos-config/brave-startseite-${builtins.substring 0 12 (builtins.hashString "sha256" (e.braveStartseite or ""))}")
    spar_merker = os.path.expanduser("~/.local/state/nixos-config/brave-speichersparen")
    if os.path.exists(merker) and os.path.exists(pw_merker) and os.path.exists(spar_merker) and (not startseite or os.path.exists(start_merker)):
        sys.exit(0)
    if subprocess.run(["${pkgs.procps}/bin/pgrep", "-x", "brave"], capture_output=True).returncode == 0:
        print("Brave läuft gerade, Lesezeichen kommen beim nächsten Anmelden.")
        sys.exit(0)
    os.makedirs(profil, exist_ok=True)
    os.makedirs(os.path.dirname(merker), exist_ok=True)

    # Einmalig: Brave soll keine Passwörter speichern (die gehören in Bitwarden).
    # Normale Einstellung, kein Zwang: unter Einstellungen → Passwörter änderbar.
    # Einmalig (und wenn du die Startseite in persoenlich.nix änderst): Brave öffnet
    # beim Start diese Seite, Haus-Knopf führt auch dorthin. In Brave änderbar.
    if startseite and not os.path.exists(start_merker):
        prefs_datei = os.path.join(profil, "Preferences")
        prefs = {}
        if os.path.exists(prefs_datei):
            with open(prefs_datei, encoding="utf-8") as f:
                prefs = json.load(f)
        sitzung = prefs.setdefault("session", {})
        sitzung["restore_on_startup"] = 4
        sitzung["startup_urls"] = [startseite]
        prefs["homepage"] = startseite
        prefs["homepage_is_newtabpage"] = False
        prefs.setdefault("browser", {})["show_home_button"] = True
        with open(prefs_datei + ".neu", "w", encoding="utf-8") as f:
            json.dump(prefs, f)
        os.replace(prefs_datei + ".neu", prefs_datei)
        open(start_merker, "w").close()
        print("Brave-Startseite gesetzt.")

    # Einmalig: Speichersparmodus an. Tabs und Web-Apps im Hintergrund schlafen,
    # bis du sie wieder anklickst. Läuft Brave nicht, braucht es nichts.
    # In Brave änderbar: Einstellungen → System → Speicher sparen.
    if not os.path.exists(spar_merker):
        lokal_datei = os.path.join(os.path.dirname(profil), "Local State")
        lokal = {}
        if os.path.exists(lokal_datei):
            with open(lokal_datei, encoding="utf-8") as f:
                lokal = json.load(f)
        tuning = lokal.setdefault("performance_tuning", {})
        tuning.setdefault("high_efficiency_mode", {})["state"] = 2
        lokal.setdefault("background_mode", {})["enabled"] = False
        with open(lokal_datei + ".neu", "w", encoding="utf-8") as f:
            json.dump(lokal, f)
        os.replace(lokal_datei + ".neu", lokal_datei)
        open(spar_merker, "w").close()
        print("Brave-Speichersparmodus eingeschaltet.")

    if not os.path.exists(pw_merker):
        prefs_datei = os.path.join(profil, "Preferences")
        prefs = {}
        if os.path.exists(prefs_datei):
            with open(prefs_datei, encoding="utf-8") as f:
                prefs = json.load(f)
        prefs["credentials_enable_service"] = False
        prefs["credentials_enable_autosignin"] = False
        prefs.setdefault("autofill", {})["credit_card_enabled"] = False
        with open(prefs_datei + ".neu", "w", encoding="utf-8") as f:
            json.dump(prefs, f)
        os.replace(prefs_datei + ".neu", prefs_datei)
        open(pw_merker, "w").close()
        print("Passwort-Speichern in Brave ausgeschaltet.")
    if os.path.exists(merker):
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
    # Nur Ordner ergänzen, die es in der Leiste noch NICHT gibt (gleicher Name).
    # Was du in Brave geändert, verschoben oder gelöscht hast, bleibt so.
    # Gibt es den Ordner schon, kommen nur neue Links dazu: solche, die noch
    # nirgends in Brave stehen und die früher noch nie eingetragen wurden.
    # So kommt nichts zurück, was du in Brave gelöscht hast.
    gemerkt_datei = os.path.join(os.path.dirname(merker), "brave-lesezeichen-links.json")
    gemerkt = set()
    if os.path.exists(gemerkt_datei):
        with open(gemerkt_datei, encoding="utf-8") as f:
            gemerkt = set(json.load(f))


    def links(knoten):
        if "url" in knoten:
            yield knoten["url"]
        for k in knoten.get("children", []):
            yield from links(k)


    in_brave = set()
    for w in wurzeln.values():
        if isinstance(w, dict):
            in_brave |= set(links(w))


    def ergaenze(ziel, eintraege):
        for e in eintraege:
            if "children" in e:
                gleich = [k for k in ziel["children"] if k.get("type") == "folder" and k.get("name") == e["name"]]
                if gleich:
                    ergaenze(gleich[0], e["children"])
                    continue
                if all(u in gemerkt or u in in_brave for u in links(e)) and list(links(e)):
                    continue
                ziel["children"].append(baue(e))
            elif e["url"] not in gemerkt and e["url"] not in in_brave:
                ziel["children"].append(baue(e))


    vorhanden = {k.get("name"): k for k in leiste.get("children", []) if k.get("type") == "folder"}
    with open("${daten}", encoding="utf-8") as f:
        daten = json.load(f)
    neu = []
    in_leiste = {k.get("url") for k in leiste.get("children", []) if "url" in k}
    for o in daten:
        if "url" in o:
            # Link direkt in der Leiste: nur einmal eintragen (gelöscht bleibt gelöscht)
            if o["url"] not in in_leiste and ("leiste:" + o["url"]) not in gemerkt:
                neu.append(baue(o))
            continue
        if o["name"] in vorhanden:
            ergaenze(vorhanden[o["name"]], o["children"])
        else:
            neu.append(baue(o))
    leiste["children"] = neu + leiste.get("children", [])
    with open(gemerkt_datei, "w", encoding="utf-8") as f:
        ordner_links = {u for o in daten if "url" not in o for u in links(o)}
        leisten_links = {"leiste:" + o["url"] for o in daten if "url" in o}
        json.dump(sorted(gemerkt | ordner_links | leisten_links), f, indent=1)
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
