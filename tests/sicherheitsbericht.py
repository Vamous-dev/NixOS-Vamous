"""Macht aus den Prüf-Ergebnissen einen Bericht in einfacher Sprache (Markdown).

Aufruf: python3 sicherheitsbericht.py regeln.json [vulnix.json]
       python3 sicherheitsbericht.py --nur-programme vulnix.json
Schreibt den Bericht nach stdout. Rückgabe 1, wenn eine wichtige Regel verletzt ist.
Schwachstellen in Programmen (vulnix) sind nur ein Hinweis: sie verschwinden mit
dem nächsten  system-update, sobald NixOS die Programme repariert hat.
"""
import json
import sys


def regeln(pfad):
    with open(pfad) as f:
        daten = json.load(f)
    fehler = 0
    zeilen = ["## Sicherheitsregeln", "", "| Variante | Regel | Ergebnis | Details |", "|---|---|---|---|"]
    for variante, liste in sorted(daten.items()):
        for r in liste:
            if r["ok"]:
                if variante in ("pc", "laptop"):
                    zeilen.append(f"| {variante} | {r['name']} | ✅ | {r['detail']} |")
                continue
            if not r["wichtig"] and variante not in ("pc", "laptop"):
                continue
            zeichen = "❌" if r["wichtig"] else "ℹ️"
            if r["wichtig"]:
                fehler += 1
            zeilen.append(f"| {variante} | {r['name']} | {zeichen} | {r['detail']} |")
    kopf = "✅ Alle wichtigen Regeln eingehalten" if not fehler else f"❌ {fehler} wichtige Regel(n) verletzt"
    return [f"### {kopf}", ""] + zeilen, fehler


def schwachstellen(pfad):
    try:
        with open(pfad) as f:
            daten = json.load(f)
    except (OSError, ValueError):
        return ["## Schwachstellen in Programmen", "", "Nicht geprüft (Datenbank nicht erreichbar)."]
    reihen = []
    for p in daten:
        werte = p.get("cvssv3_basescore") or {}
        hoechster = max(werte.values()) if werte else 0.0
        reihen.append((hoechster, p.get("pname", "?"), p.get("version", "?"), len(p.get("affected_by", []))))
    reihen.sort(reverse=True)
    kritisch = [r for r in reihen if r[0] >= 9.0]
    hoch = [r for r in reihen if 7.0 <= r[0] < 9.0]
    zeilen = ["## Bekannte Schwachstellen in installierten Programmen (Vorlage pc)", "",
              f"{len(reihen)} Programme mit bekannten Meldungen, davon {len(kritisch)} kritisch (ab 9.0) "
              f"und {len(hoch)} hoch (7.0 bis 8.9).",
              "Das ist bei jedem Linux normal: die Liste enthält viele Meldungen, die schon repariert sind "
              "oder nur unter Bedingungen gelten, die bei dir nicht vorkommen. Mit `system-update` "
              "kommen die Reparaturen von NixOS.", "",
              "| Programm | Version | Meldungen | Höchste Stufe (0-10) |", "|---|---|---|---|"]
    for wert, name, version, anzahl in reihen[:25]:
        zeilen.append(f"| {name} | {version} | {anzahl} | {wert} |")
    return zeilen


def main():
    if sys.argv[1] == "--nur-programme":
        print("\n".join(schwachstellen(sys.argv[2])))
        return
    teile, fehler = regeln(sys.argv[1])
    if len(sys.argv) > 2:
        teile += [""] + schwachstellen(sys.argv[2])
    print("\n".join(teile))
    sys.exit(1 if fehler else 0)


if __name__ == "__main__":
    main()
