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

  ordner = lib.optional (e.lesezeichen != [ ]) { name = "Meine Lesezeichen"; children = e.lesezeichen; }
  ++ (e.weitereLesezeichenOrdner or [ ])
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
  # Ordner "Start" mit den Startseiten (aus: braveStartOrdner = false;)
  ++ lib.optional (e.browserStartseiten != [ ] && (e.braveStartOrdner or true)) {
    name = "Start";
    children = map (u: { name = lib.removePrefix "www." (builtins.elemAt (lib.splitString "/" u) 2); url = u; }) e.browserStartseiten;
  }
  # Einzelne Links direkt in der Lesezeichenleiste (ohne Ordner), z. B. GitHub
  ++ (e.leistenLinks or [ ])
  # YouTube für Unterhaltung, immer direkt in der Leiste (zusätzlich zu FreeTube).
  # Nur einmal eingetragen: löschst du es in Brave, kommt es nicht wieder.
  ++ lib.optional (e.youtubeInLeiste or true) { name = "YouTube"; url = "https://www.youtube.com/"; };
  # Einmal umsortieren (persoenlich.nix: lesezeichenUmsortieren = { aufloesen = { ... }; reihenfolge = [ ... ]; loseLinks = "Ordner"; leiste = [ { name; url; } ]; };)
  umsortieren = e.lesezeichenUmsortieren or { };
  umsortierenKennung = builtins.substring 0 12 (builtins.hashString "sha256" (builtins.toJSON umsortieren));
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
    # Einmal aufräumen: doppelte Links und doppelte gleichnamige Ordner (Version 1)
    putz_merker = os.path.expanduser("~/.local/state/nixos-config/brave-aufraeumen-v1")
    plan = json.loads(${builtins.toJSON (builtins.toJSON umsortieren)})
    plan_merker = os.path.expanduser("~/.local/state/nixos-config/brave-umsortieren-${umsortierenKennung}")
    if not plan:
        plan_merker = putz_merker
    if os.path.exists(merker) and os.path.exists(putz_merker) and os.path.exists(plan_merker) and os.path.exists(pw_merker) and os.path.exists(spar_merker) and (not startseite or os.path.exists(start_merker)):
        sys.exit(0)
    if "--nur-pruefen" in sys.argv:
        sys.exit(1)  # es gibt noch etwas einzutragen
    # Brave schreibt seine Lesezeichen beim Beenden selbst zurück. Darum nur eintragen,
    # wenn Brave zu ist. Beim Anmelden: sonst beim nächsten Mal. Nach system-apply
    # (--warten): im Hintergrund warten, bis du Brave das nächste Mal schließt.


    def brave_laeuft():
        return subprocess.run(["${pkgs.procps}/bin/pgrep", "-x", "brave"], capture_output=True).returncode == 0


    if brave_laeuft():
        if "--warten" not in sys.argv:
            print("Brave läuft gerade, Lesezeichen kommen beim nächsten Anmelden.")
            sys.exit(0)
        print("Brave läuft gerade: neue Lesezeichen kommen, sobald du Brave schließt.")
        while brave_laeuft():
            time.sleep(15)
        time.sleep(3)  # Brave ist fertig mit Speichern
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
    if os.path.exists(merker) and os.path.exists(putz_merker) and os.path.exists(plan_merker):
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


    # Gleiche Seite = gleicher Link, egal ob mit/ohne https://, www. oder / am Ende
    def norm(u):
        u = (u or "").strip().lower()
        for vorn in ("https://", "http://"):
            if u.startswith(vorn):
                u = u[len(vorn):]
        if u.startswith("www."):
            u = u[4:]
        return u.rstrip("/")


    # ── Einmal aufräumen (vorher Sicherung Bookmarks.vor-aufraeumen) ──
    # 1. Gleichnamige Ordner in der Leiste zusammenlegen (nichts geht verloren)
    # 2. In jedem Ordner doppelte Links entfernen (der erste bleibt)
    # 3. Im Ordner "Start" Links entfernen, die schon in einem Themen-Ordner stehen
    #    (z. B. KI-Seiten gehören nur nach "AI"; "Meine Lesezeichen" zählt nicht)
    if not os.path.exists(putz_merker):
        if os.path.exists(datei):
            with open(datei, encoding="utf-8") as f, open(datei + ".vor-aufraeumen", "w", encoding="utf-8") as g:
                g.write(f.read())
        weg = 0
        bar = wurzeln["bookmark_bar"].setdefault("children", [])
        erste = {}
        for k in list(bar):
            if k.get("type") != "folder":
                continue
            if k.get("name") in erste:
                erste[k["name"]].setdefault("children", []).extend(k.get("children", []))
                bar.remove(k)
                weg += 1
            else:
                erste[k.get("name")] = k

        def doppelte_weg(knoten):
            global weg
            gesehen = set()
            rest = []
            for k in knoten.get("children", []):
                if "url" in k:
                    n = norm(k["url"])
                    if n in gesehen:
                        weg += 1
                        continue
                    gesehen.add(n)
                else:
                    doppelte_weg(k)
                rest.append(k)
            knoten["children"] = rest

        doppelte_weg(wurzeln["bookmark_bar"])
        if "Start" in erste:
            themen = [k for k in bar if k is not erste["Start"] and k.get("type") == "folder" and k.get("name") != "Meine Lesezeichen"]
            sonst = {norm(u) for k in themen for u in links(k)}
            vorher = len(erste["Start"].get("children", []))
            erste["Start"]["children"] = [k for k in erste["Start"].get("children", []) if "url" not in k or norm(k["url"]) not in sonst]
            weg += vorher - len(erste["Start"]["children"])
        print(f"Brave aufgeräumt: {weg} doppelte Einträge entfernt (Sicherung: Bookmarks.vor-aufraeumen).")

    # ── Einmal umsortieren (nur wenn persoenlich.nix einen Plan hat) ──
    # Verschiebt, löscht nie einen Link: aufgelöste Ordner wandern in ihren Zielordner,
    # jeder Link aus der Config wandert in seinen Config-Ordner (doppelte fallen weg),
    # dann die Ordner in die gewünschte Reihenfolge. Sicherung: Bookmarks.vor-umsortieren
    if plan and not os.path.exists(plan_merker):
        if os.path.exists(datei):
            with open(datei, encoding="utf-8") as f, open(datei + ".vor-umsortieren", "w", encoding="utf-8") as g:
                g.write(f.read())
        bar = wurzeln["bookmark_bar"].setdefault("children", [])
        reihe = plan.get("reihenfolge", [])

        def oben(name, anlegen=True):
            for k in bar:
                if k.get("type") == "folder" and k.get("name") == name:
                    return k
            if not anlegen:
                return None
            neu_o = ordner(name)
            neu_o["id"] = str(naechste_id[0])
            neu_o["guid"] = str(uuid.uuid4())
            naechste_id[0] += 1
            bar.append(neu_o)
            return neu_o

        def unterordner(ziel, name):
            for k in ziel.setdefault("children", []):
                if k.get("type") == "folder" and k.get("name") == name:
                    return k
            neu_o = ordner(name)
            neu_o["id"] = str(naechste_id[0])
            neu_o["guid"] = str(uuid.uuid4())
            naechste_id[0] += 1
            ziel["children"].append(neu_o)
            return neu_o

        def verschmelzen(ziel, kinder, ebene0=False):
            da = {norm(k["url"]) for k in ziel.setdefault("children", []) if "url" in k}
            for k in kinder:
                if "url" in k:
                    if norm(k["url"]) not in da:
                        ziel["children"].append(k)
                        da.add(norm(k["url"]))
                elif k.get("type") == "folder":
                    # Unterordner wie "Trading" in "Meine Lesezeichen" → zum gleichnamigen Ordner oben
                    if ebene0 and (k.get("name") in reihe or oben(k.get("name"), False)):
                        verschmelzen(oben(k["name"]), k.get("children", []))
                    else:
                        verschmelzen(unterordner(ziel, k.get("name", "")), k.get("children", []))

        for muster, zielname in plan.get("aufloesen", {}).items():
            z = oben(zielname)
            for k in list(bar):
                n = k.get("name", "")
                if k is z or k.get("type") != "folder":
                    continue
                if n == muster or (muster.endswith("*") and n.startswith(muster[:-1])):
                    bar.remove(k)
                    verschmelzen(z, k.get("children", []), ebene0=True)

        # Wohin gehört welcher Link laut Config?
        with open("${daten}", encoding="utf-8") as f:
            plan_daten = json.load(f)
        ziel_von = {}
        rang = {}

        def ziele(eintraege, ordner_knoten):
            for e in eintraege:
                if "children" in e:
                    ziele(e["children"], unterordner(ordner_knoten, e["name"]))
                elif norm(e["url"]) not in ziel_von:
                    ziel_von[norm(e["url"])] = ordner_knoten
                    rang[norm(e["url"])] = len(rang)

        for o in plan_daten:
            if "children" in o:
                ziele(o["children"], oben(o["name"]))

        # Alle Link-Knoten in der Leiste einsammeln (mit Eltern) und an ihren Platz bringen
        funde = []

        def sammeln(knoten):
            for k in knoten.get("children", []):
                if "url" in k:
                    funde.append((knoten, k))
                else:
                    sammeln(k)

        sammeln(wurzeln["bookmark_bar"])
        bewegt = 0
        for eltern, k in funde:
            z = ziel_von.get(norm(k["url"]))
            if z is None and eltern is wurzeln["bookmark_bar"] and plan.get("loseLinks"):
                z = oben(plan["loseLinks"])  # einzelne Links direkt in der Leiste
            if z is None or eltern is z:
                continue
            eltern["children"].remove(k)
            if not any(norm(x.get("url", "")) == norm(k["url"]) for x in z["children"] if "url" in x):
                z["children"].append(k)
                bewegt += 1

        # Leer gewordene Unterordner (nicht oben) entfernen
        def leere_weg(knoten):
            knoten["children"] = [k for k in knoten.get("children", []) if "url" in k or (leere_weg(k) or k.get("children"))]
            return False

        for k in bar:
            if k.get("type") == "folder":
                leere_weg(k)
        # In jedem Config-Ordner: Links in der Reihenfolge der Config, eigene dahinter
        for z in {id(z): z for z in ziel_von.values()}.values():
            z["children"].sort(key=lambda k: (0, rang[norm(k["url"])]) if "url" in k and norm(k["url"]) in rang else (1, 0))
        bar.sort(key=lambda k: reihe.index(k.get("name")) if k.get("type") == "folder" and k.get("name") in reihe else len(reihe))

        # Einzelne Links direkt in der Leiste (plan "leiste"): rechts hinter den Ordnern,
        # aus jedem Ordner dorthin verschoben, nie doppelt; fehlt einer, kommt er dazu.
        def raus(knoten, url):
            gefunden = None
            for k in list(knoten.get("children", [])):
                if "url" in k and norm(k["url"]) == url:
                    knoten["children"].remove(k)
                    gefunden = gefunden or k
                elif k.get("type") == "folder":
                    gefunden = raus(k, url) or gefunden
            return gefunden

        for lk in plan.get("leiste", []):
            k = raus(wurzeln["bookmark_bar"], norm(lk["url"]))
            if k is None:
                k = {"type": "url", "name": lk["name"], "url": lk["url"], "id": str(naechste_id[0]),
                     "guid": str(uuid.uuid4()), "date_added": jetzt}
                naechste_id[0] += 1
            bar.append(k)
        print(f"Brave umsortiert: {bewegt} Links verschoben (Sicherung: Bookmarks.vor-umsortieren).")

    in_brave = set()
    for w in wurzeln.values():
        if isinstance(w, dict):
            in_brave |= {norm(u) for u in links(w)}
    gemerkt_n = {norm(u) for u in gemerkt}


    def ergaenze(ziel, eintraege):
        for e in eintraege:
            if "children" in e:
                gleich = [k for k in ziel["children"] if k.get("type") == "folder" and k.get("name") == e["name"]]
                if gleich:
                    ergaenze(gleich[0], e["children"])
                    continue
                if all(norm(u) in gemerkt_n or norm(u) in in_brave for u in links(e)) and list(links(e)):
                    continue
                ziel["children"].append(baue(e))
                in_brave.update(norm(u) for u in links(e))
            elif norm(e["url"]) not in gemerkt_n and norm(e["url"]) not in in_brave:
                ziel["children"].append(baue(e))
                in_brave.add(norm(e["url"]))


    vorhanden = {k.get("name"): k for k in leiste.get("children", []) if k.get("type") == "folder"}
    with open("${daten}", encoding="utf-8") as f:
        daten = json.load(f)
    # "Start" (Startseiten) bekommt keine Links, die schon in einem Themen-Ordner stehen
    anderswo = {norm(u) for o in daten if "url" not in o and o["name"] not in ("Start", "Meine Lesezeichen") for u in links(o)}
    for o in daten:
        if "url" not in o and o["name"] == "Start":
            o["children"] = [k for k in o["children"] if "url" not in k or norm(k["url"]) not in anderswo]
    neu = []
    in_leiste = {norm(k.get("url")) for k in leiste.get("children", []) if "url" in k}
    for o in daten:
        if "url" in o:
            # Link direkt in der Leiste: nur einmal eintragen (gelöscht bleibt gelöscht)
            if norm(o["url"]) not in in_leiste and ("leiste:" + o["url"]) not in gemerkt:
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
    open(putz_merker, "w").close()
    open(plan_merker, "w").close()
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
  # Nach system-apply: neue Lesezeichen sofort, oder sobald Brave geschlossen wird
  systemd.user.services.brave-lesezeichen-warten = {
    description = "Neue Lesezeichen in Brave eintragen, sobald Brave zu ist";
    serviceConfig = { Type = "simple"; ExecStart = "${eintragen}/bin/brave-lesezeichen --warten"; };
  };
}
