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

1. Neben der Uhr auf das **grüne App-Raster** (Android-Menü) klicken, dort auf
   **Android einrichten** bzw. **Kindle**. (Oder im Startmenü **Kindle (mit PDFs)**.) Ein Terminal öffnet sich und führt dich durch.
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

Danach startet Kindle per Klick im Android-Menü neben der Uhr (nach dem Hochfahren ca. 20 Sekunden).

## Android-Menü neben der Uhr

Das grüne App-Raster unten rechts neben der Uhr (GNOME: oben rechts) zeigt **alle** installierten
Android-Apps mit ihrem Symbol: Kindle, Audible und alles, was du aus dem Play Store holst.
Ein Klick startet die App (Android fährt dafür selbst hoch). Neue Apps erscheinen dort von
selbst. Die letzte Kachel **Play Store** öffnet den Play Store zum Installieren. Android-eigene Programme
(Einstellungen, Dateien, Uhr ...) zeigt es nicht, die stehen weiter im Startmenü.
Dasselbe Menü gibt es auch im Dock (**Android-Apps**): Klick öffnet es als kleines Fenster,
nochmal klicken schließt es. Schalter: `androidMenue` in `einstellungen.nix`.
Apps, die du dort nicht sehen willst (z.B. Kontakte, Messages): in `einstellungen.nix` bei
`androidAusblenden` den Namen dazuschreiben, wie er im Menü steht.

## Weitere Android-Apps

Andere Linux-Systeme (Ubuntu, Fedora, Bazzite/Steam Deck) nehmen für Android-Apps alle
dasselbe: **Waydroid**. Bazzite richtet es mit einem Befehl ein, genau wie hier
`kindle-setup`. Die Alternativen (Android Translation Layer, Anbox) laufen 2026 nur mit
wenigen Apps oder sind eingestellt. Darum bleibt es bei Waydroid, nur bequemer eingestellt.

- **Play Store**: im Startmenü "Play Store" (Meta-Taste, "play" tippen). App installieren,
  fertig. Jede installierte App erscheint von selbst im Startmenü wie ein normales Programm.
- **APK-Datei**: in Dolphin doppelt anklicken, oder im Terminal:

```
android-install Datei.apk
```

- **Audible**: im Terminal `audible` (oder Startmenü "Audible") öffnet beim ersten Mal den
  Play Store bei Audible: "Installieren" klicken. Danach steht Audible im Android-Menü neben
  der Uhr. Mit deinem Amazon-Konto anmelden, Hörbücher herunterladen, fertig.
- App deinstallieren: im Startmenü Rechtsklick auf die App > "App-Einstellungen" > Deinstallieren.

## F-Droid und Aurora Store (ohne Google)

Beide kommen automatisch dazu, sobald Android einmal läuft (oder im Terminal `android-stores`).
Vor der Installation wird jede Datei geprüft: Sie muss mit dem **echten Schlüssel des
Herstellers** signiert sein. Die Prüfsummen (SHA-256) stehen fest in der Config:

- F-Droid: `43238d512c1e5eb2d6569f4a3afbf5523418b82e0a3ed1552770abb9a9c9ccab`
  (veröffentlicht auf f-droid.org, "Release Channels and Signing Keys")
- Aurora Store: `4c626157ad02bda3401a7263555f68a79663fc3e13a4d4369a12570941aa280f`
  (veröffentlicht im README von gitlab.com/AuroraOSS/AuroraStore, Download von dort)

Passt der Schlüssel nicht, wird **nichts** installiert und eine rote Meldung erscheint.
Updates holen sich beide danach selbst. Android installiert ein Update nur, wenn es mit
demselben Schlüssel signiert ist. Eine APK selbst prüfen:

```
android-stores --check Datei.apk fdroid
```

Schalter: `androidStores` in `einstellungen.nix`.

## Nach einer Neuinstallation: Apps zurückholen

Deine Android-Apps stehen in der Liste `androidWiederherstellen` in `persoenlich.nix`
(privat, kommt nie auf GitHub). Am Ende der Android-Einrichtung (oder Startmenü
"Android-Apps zurückholen", Terminal `android-restore`) öffnet sich jede fehlende App
nacheinander im richtigen Store. Du klickst nur **Installieren**, dann Enter.
Ganz ohne Klick geht es nicht: Android fragt bei jeder App selbst nach.
Deine Daten in den Apps (Anmeldungen, Wallets, 2FA-Codes) kommen so NICHT zurück:
die sicherst du in der jeweiligen App (z.B. Aegis: Export, Wallets: Seed-Wörter).

## Tastatur und Passwörter

Einmalig nach dem Update stellt `android-fix` Android ein (geht beim nächsten Kindle-Klick von
selbst auf, fragt dein PC-Passwort):

- Bildschirmtastatur **aus**, du tippst mit deiner echten Tastatur
- **Deutsches** Tastatur-Layout (sonst sind Y/Z und Sonderzeichen vertauscht, Passwörter falsch)
- Android auf **Deutsch**

Nochmal ausführen geht jederzeit:

```
android-fix
```

**Passwörter aus Bitwarden** (PC) in eine Android-App:

1. In Bitwarden das Passwort kopieren.
2. In der Android-App ins Passwortfeld klicken.
3. `Strg+V`. Ein kleiner Dienst (`android-zwischenablage`) legt jeden Text, den du am PC
   kopierst, sofort auch in Androids Zwischenablage.
4. Nimmt das Feld `Strg+V` nicht an (z.B. die Kindle-/Amazon-Anmeldung): **`Meta+Strg+V`**.
   Das tippt die Zwischenablage Taste für Taste ins Feld, wie deine echte Tastatur.
   Geht in jedem Android-Feld. Kurz die Tasten loslassen, dann tippt es von selbst.

Prüfen, ob Android dieselbe Zwischenablage hat wie der PC (eine Android-App muss offen sein):

```
android-clipboard-push --test
```

**Am bequemsten (wie am Handy):** Bitwarden auch in Android installieren (Play Store), dann
in Android: Einstellungen > Passwörter und Konten > Autofill-Dienst > **Bitwarden**. Dann
füllt Bitwarden Logins in Android-Apps selbst aus.

## Leistung: Android bremst den PC nicht

- Android bekommt nur einen **kleinen Anteil** der Rechenleistung, wenn der PC zu tun hat
  (Sierra Chart & Co. haben immer Vorrang), und **höchstens 4 Kerne**.
- Ist **keine Android-App offen**, schläft Android nach 1 Minute (0 % Prozessor).
- Ist **10 Minuten** keine Android-App offen, wird Android ganz beendet (gibt den Arbeitsspeicher frei).
  Das Android-Menü neben der Uhr startet Android nicht, es zeigt nur die Liste.
  Der nächste Klick auf eine Android-App startet es wieder (ca. 20 Sekunden).

## Banking-Apps (Revolut, Sparkasse, S-pushTAN)

Laufen hier **nicht**, und das lässt sich nicht sauber ändern. Banken prüfen, ob das Gerät
ein echtes, zertifiziertes Handy ist (Google "Play Integrity", gesperrter Bootloader, kein
Root). Android im Fenster besteht diese Prüfung nicht: Revolut meldet "Gerät nicht sicher",
die Sparkassen-Apps verweigern den Start. Tricks, die das umgehen, schwächen genau den
Schutz deines Kontos und können jederzeit wieder brechen. Darum baue ich keine ein.

So geht es trotzdem:

- **Sparkasse**: Online-Banking im Browser (Brave), Freigabe wie gewohnt mit **S-pushTAN
  auf dem Handy**. Das ist auch sicherer: Banking und TAN gehören auf zwei Geräte.
- **Revolut**: Web-App **app.revolut.com** im Browser, Anmeldung bestätigst du in der
  Revolut-App auf dem Handy.

## Eine App startet nicht oder schließt sich sofort

Manche Apps gibt es nur für Handy-Prozessoren (ARM). Dafür ist ein Übersetzer eingebaut
(libhoudini). Startet eine App trotzdem nicht, schick Claude ein Foto. Es gibt einen
zweiten Übersetzer (libndk), aber nie beide zugleich.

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
- Alles zurücksetzen (Android neu): `sudo rm -rf /var/lib/waydroid/* ~/.local/share/waydroid ~/.local/state/nixos-config/kindle-*`
