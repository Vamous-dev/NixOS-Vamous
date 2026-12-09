# 23 – Automatische Tests: Sicherheit und Nutzer-Test

Auf GitHub laufen drei Prüfungen von selbst. Du musst nichts tun, nur auf den
Haken schauen: **Actions** oben im Repo → Lauf anklicken → **Summary**.

| Prüfung | Wann | Was sie macht |
|---|---|---|
| **Prüfung** | jede Änderung | Passt alles zusammen? Alle Geräte-Varianten, Hilfsbefehle (shellcheck), private Wörter |
| **Sicherheit** | jede Änderung + jeden Montag | Passwörter/Schlüssel im ganzen Verlauf (gitleaks), feste Sicherheitsregeln, GitHub-Abläufe (zizmor), bekannte Schwachstellen in Programmen (vulnix) |
| **Nutzer-Test** | Änderungen an main + jeden Montag | Ein virtueller PC mit deiner Konfiguration startet, und es werden Nutzer simuliert |

## Was der Nutzer-Test durchspielt

1. **Anmelden**: falsches Passwort muss scheitern. Das richtige Passwort enthält ein „z“ und
   wird mit deutscher Tastatur getippt. Klappt das nicht, hat der Anmeldebildschirm das
   falsche Tastatur-Layout (genau so etwas kann „Passwort abgelehnt“ auslösen).
2. **Hauptnutzer**: KDE startet, keine abgestürzten Dienste, alle wichtigen Befehle sind da,
   `sudo` fragt nach dem Passwort, dein Ordner ist für andere gesperrt.
3. **Gast ohne Admin-Rechte**: bekommt kein `sudo`, kein `pkexec`, sieht deine Dateien nicht,
   kann das System nicht verändern.
4. **Angreifer im selben Netz** (z.B. fremdes WLAN): scannt alle Türen (Ports). Nur die
   bekannten dürfen offen sein, SSH muss zu sein, und der Schreibtisch muss danach noch laufen.

Bildschirmfotos: im Lauf unten unter **Artifacts → nutzertest**.

## Die Sicherheitsregeln

Stehen in `tests/sicherheitsregeln.nix`. Wichtigste Regel: **Nur bekannte Türen sind offen.**
Öffnet eine neue Version eine neue Tür (z.B. ein neues Programm), wird die Prüfung rot,
bis die Tür dort mit Grund eingetragen ist. So geht nichts unbemerkt auf.

## Rot – was tun?

- **Prüfung** oder **Sicherheit** rot: diese Version NICHT anwenden, Claude den Link zum Lauf schicken.
- **Nutzer-Test** rot: im Summary steht in einfacher Sprache, welcher Ablauf gescheitert ist.
- **Schwachstellen in Programmen** sind nur ein Hinweis (gelb). Sie verschwinden mit `system-update`,
  sobald NixOS die Programme repariert hat.

Selbst starten: Actions → links die Prüfung wählen → **Run workflow**.
