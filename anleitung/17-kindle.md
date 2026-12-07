# 17 – Kindle mit allen Büchern UND deinen PDFs

**Das Problem:** Die Kindle-Web-App (read.amazon.de) zeigt nur gekaufte Bücher und
Kindle+. Deine eigenen PDFs ("An Kindle senden") zeigt Amazon dort **grundsätzlich nicht**,
egal was du einstellst. Kindle für PC gibt es seit Juni 2026 nicht mehr, und die neue
Windows-App läuft unter Linux nicht.

**Die Lösung:** Die echte **Kindle-App fürs Handy** läuft hier in einem Fenster
(Waydroid = Android im Fenster). Sie zeigt alles, was auch auf deinem Kindle ist:
Bücher, Kindle+ und deine PDFs. Lesestand und Markierungen werden abgeglichen.

Schalter: `kindleApp = true;` in `einstellungen.nix` (schon an).

## Einmal einrichten (ca. 15 Minuten)

1. Im Dock auf **Kindle (mit PDFs)** klicken. Ein Terminal öffnet sich und führt dich durch.
2. **PC-Passwort** eingeben, wenn es fragt. Android wird geladen (ca. 1 GB).
3. **Bei Google anmelden:** Eine Google-Seite öffnet sich. Die Nummer ist schon kopiert:
   anmelden, ins Feld klicken, `Strg+V`, "Ich bin kein Roboter", **Registrieren**.
   Dann ca. 10 Minuten warten (Google braucht so lange), Enter drücken.
4. **Play Store:** öffnet sich bei Kindle. Mit Google anmelden, **Installieren**.
5. Kindle startet. Mit deinem **Amazon-Konto** anmelden.
6. Deine PDFs: unten **Bibliothek**, oben **Filter** → **Dokumente**.

Klappt ein Schritt nicht (z.B. "Gerät nicht zertifiziert"): 10 Minuten warten und im
Terminal nochmal eingeben:

```
kindle-setup
```

Erledigte Schritte werden übersprungen.

Danach startet Kindle einfach per Klick im Dock (nach dem Hochfahren ca. 20 Sekunden).

## Sofort, ohne Konto: PDFs per USB vom Kindle holen

Kindle per USB-Kabel anstecken, entsperren, Dolphin schließen. Dann im Terminal:

```
kindle-usb
```

Alle PDFs (und andere eigene Dokumente), die auf dem Kindle heruntergeladen sind, landen in
**Dokumente/Kindle-Dokumente** und öffnen sich mit Okular. Geht auch über das Startmenü:
"Kindle-PDFs per USB holen".

## Gut zu wissen

- Läuft nur in der normalen Plasma-Sitzung (Wayland), das ist bei dir Standard.
- Ein VPN mit "Kill Switch" (Mullvad, IVPN) kann Android das Internet abschneiden. Dann
  Kill Switch kurz aus, oder im VPN "lokales Netzwerk erlauben" an.
- Android im Hintergrund braucht etwas Arbeitsspeicher. Ganz beenden: `waydroid session stop`.
- Kein Kopierschutz wird umgangen. Gekaufte Bücher bleiben in der Kindle-App.
- Alles zurücksetzen (Android neu): `sudo rm -rf /var/lib/waydroid ~/.local/share/waydroid ~/.local/state/nixos-config/kindle-*`
