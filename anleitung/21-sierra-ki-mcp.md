# Claude liest Sierra Chart (KI-Anbindung, nur lesen)

Mit dem **Sierra Chart MCP** kann Claude in Sierra Chart nachsehen: welche Chartbooks und
Charts offen sind, welche Studien und Zeichnungen darauf liegen, welche Daten geladen sind,
und ob etwas klemmt. Du fragst zum Beispiel: „Welche Studien liegen auf meinem ES-Chart?“
oder „Warum kommen im Chart 3 keine Daten?“.

**Sicherheit:**
- Open Source (MIT-Lizenz): https://github.com/EliaSupernova/sierra-chart-mcp
- Das Projekt hat **keine** Order-, Positions-, Konto- oder Broker-Funktionen. Claude kann
  damit nie handeln. `sierra-mcp-install` prüft das vor dem Bau noch einmal.
- Wir installieren eine **feste, durchgesehene Version** (nie automatisch die neueste).
- **Nur lesen:** In der Brücken-Studie steht „Allow Configuration Changes“ auf **No**.
  Stellst du es selbst auf Yes, darf Claude Chart-Einstellungen ändern (keine Orders).
- Alles bleibt auf deinem PC (Datei-Warteschlange im Sierra-Ordner, kein Internet).
- Das Projekt ist neu und experimentell. Neue Anfragen erst im Sim-Modus ausprobieren.

## Einrichten (einmalig)

1. Sierra Chart muss installiert sein (einmal im Dock angeklickt).
2. Im Terminal:
   ```
   sierra-mcp-install
   ```
   Lädt, baut und verbindet Claude (Terminal und Claude Desktop). Dauert beim ersten Mal
   ein paar Minuten.
3. Sierra Chart neu starten. Im Hauptchart: **Analysis → Studies → Add Custom Study** →
   „SierraMCPBridge“ → **Sierra MCP Bridge** → Add.
4. In den Einstellungen der Studie: **Controller Instance = Yes**.
   „Allow Configuration Changes“ auf **No** lassen. OK.
5. Claude Desktop einmal neu starten. Dann Claude fragen: „Prüfe sierra_status“.

## Ausschalten

- Vorübergehend: die Studie „Sierra MCP Bridge“ im Chart entfernen.
- Ganz entfernen:
  ```
  sierra-mcp-install --remove
  ```
- Für immer aus: in `einstellungen.nix` `sierraKiMcp = false;`, dann `system-apply`.

## Probleme

| Problem | Lösung |
|---|---|
| „ACS_Source is missing“ | Sierra Chart → Help → Download Currently Installed Version, dann nochmal |
| „Building the bridge failed“ | `tail -n 40 ~/.local/share/sierra-mcp/build.log` an Claude schicken |
| Claude antwortet „timeout“ | Läuft Sierra Chart? Ist die Studie im Chart und Controller Instance = Yes? |
