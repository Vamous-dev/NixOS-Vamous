"""Claude-Export in den Obsidian-Tresor übernehmen.

Nimmt eine ZIP-Datei:
  - claude.ai-Datenexport (conversations.json, projects.json): eine Notiz pro Chat
    und pro Projekt, in "Claude-Chats" und "Claude-Projekte".
  - ZIP mit .md-Dateien (z. B. das Projekt-Gedächtnis): landen in "Claude-Gedächtnis".
Vorhandene Notizen werden aktualisiert, nichts anderes wird gelöscht.
"""
import json
import os
import re
import sys
import zipfile


def dateiname(text, ersatz):
    text = re.sub(r'[\\/:*?"<>|#^\[\]]', " ", text or "").strip()
    text = re.sub(r"\s+", " ", text)[:80].strip()
    return text or ersatz


def schreiben(pfad, inhalt):
    os.makedirs(os.path.dirname(pfad), exist_ok=True)
    with open(pfad + ".neu", "w", encoding="utf-8") as f:
        f.write(inhalt)
    os.replace(pfad + ".neu", pfad)


def nachricht_text(m):
    teile = []
    for c in m.get("content") or []:
        if c.get("type") == "text" and c.get("text"):
            teile.append(c["text"])
    if not teile and m.get("text"):
        teile.append(m["text"])
    return "\n\n".join(teile).strip()


def chats(daten, ziel):
    anzahl = 0
    for chat in daten:
        datum = (chat.get("created_at") or "")[:10]
        name = dateiname(chat.get("name"), "Ohne Titel")
        kennung = (chat.get("uuid") or "")[:8]
        zeilen = ["---", f"datum: {datum}", f"claude-id: {chat.get('uuid', '')}", "tags: [claude-chat]", "---", "",
                  f"# {chat.get('name') or 'Ohne Titel'}", ""]
        for m in chat.get("chat_messages") or []:
            text = nachricht_text(m)
            if not text:
                continue
            wer = "Ich" if m.get("sender") == "human" else "Claude"
            zeit = (m.get("created_at") or "")[:16].replace("T", " ")
            zeilen += [f"## {wer} ({zeit})", "", text, ""]
        schreiben(os.path.join(ziel, "Claude-Chats", f"{datum} {name} {kennung}".strip() + ".md"), "\n".join(zeilen))
        anzahl += 1
    return anzahl


def projekte(daten, ziel):
    anzahl = 0
    for p in daten:
        name = dateiname(p.get("name"), "Projekt")
        zeilen = ["---", "tags: [claude-projekt]", "---", "", f"# {p.get('name') or name}", ""]
        if p.get("description"):
            zeilen += [p["description"], ""]
        if p.get("prompt_template"):
            zeilen += ["## Anweisungen", "", p["prompt_template"], ""]
        for d in p.get("docs") or []:
            zeilen += [f"## Datei: {d.get('filename', '')}", "", d.get("content", ""), ""]
        schreiben(os.path.join(ziel, "Claude-Projekte", name + ".md"), "\n".join(zeilen))
        anzahl += 1
    return anzahl


def main():
    if len(sys.argv) != 3:
        sys.exit("Aufruf: claude-export-uebernehmen DATEI.zip")
    quelle, ziel = sys.argv[1], sys.argv[2]
    gefunden = {"Chats": 0, "Projekte": 0, "Gedächtnis-Notizen": 0}
    with zipfile.ZipFile(quelle) as z:
        for info in z.infolist():
            basis = os.path.basename(info.filename)
            if info.is_dir() or not basis:
                continue
            if basis == "conversations.json":
                gefunden["Chats"] += chats(json.loads(z.read(info)), ziel)
            elif basis == "projects.json":
                gefunden["Projekte"] += projekte(json.loads(z.read(info)), ziel)
            elif basis.endswith(".md"):
                name = dateiname(basis[:-3], "Notiz") + ".md"
                schreiben(os.path.join(ziel, "Claude-Gedächtnis", name), z.read(info).decode("utf-8", "replace"))
                gefunden["Gedächtnis-Notizen"] += 1
    if not any(gefunden.values()):
        sys.exit("In der ZIP war nichts Passendes (kein Claude-Export, keine .md-Dateien).")
    for k, v in gefunden.items():
        if v:
            print(f"{k}: {v}")
    print(f"Fertig. Liegt in {ziel}")


if __name__ == "__main__":
    main()
