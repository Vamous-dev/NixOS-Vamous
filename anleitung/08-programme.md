# Deine Programme: was installiert ist und warum

Grundregel: **nativ aus NixOS** (schnell, automatisch aktuell). Geschlossene Apps, die man
Flatpaks gibt es nur noch für Apps, die du selbst im App-Store wählst.

## Deine bisherigen Apps

| Du nutzt | Unter NixOS | Wie |
|---|---|---|
| Bitwarden, Proton Pass | Bitwarden (einziger Passwort-Manager) | nativ, im Dock |
| Signal | Signal | nativ (Open Source) |
| WhatsApp, Telegram, Matrix | **Ferdium** (alle in einem Fenster, als Reiter, im Dock) | nativ. Eigene WhatsApp- und Telegram-Apps gibt es nicht mehr. |
| Discord | **Vesktop** (ohne Tracking, Bildschirm mit Ton teilen) | nativ; offizielles Discord optional (`discord = true;`) |
| Brave | Brave, **Hauptbrowser mit Verlauf** (Meta+B, im Dock) | nativ, ohne Einschränkungen |
| Mullvad Browser | anonym surfen, vergisst alles | nativ |
| Proton Mail | Proton Mail als **Web-App** (eigenes Fenster mit Brave, im Dock) | Die Desktop-App ist nur mit Bezahl-Abo nutzbar, die Web-App ist kostenlos und gleich gut. |
| Proton VPN | Proton VPN | nativ |
| Proton Drive | Web-Version im Browser | Eine Linux-App ist angekündigt, aber noch nicht erschienen. |
| Aegis (2FA) | bleibt auf dem Handy | |
| Cursor, VS Code | Cursor, **VSCodium** (VS Code ohne Microsoft-Tracking) | nativ |
| OBS, Thunderbird, OnlyOffice | dieselben | nativ |
| Sierra Chart | Sierra Chart über Wine | eigene Umgebung, siehe 06 |
| TradingView | TradingView Desktop | nativ |
| FreeTube | FreeTube | nativ |
| Send to Kindle | **Calibre** („An Gerät senden“ per E-Mail) oder amazon.com/sendtokindle | nativ |
| Claude Desktop | offizielle Linux-App von Anthropic, direkt im System | installiert sich beim ersten Anmelden selbst, Updates jeden Montag automatisch |
| Icedrive | Icedrive-AppImage über **Gear Lever** | siehe unten |
| Gmail, X | im Browser (Brave: ⋮ → „Als App installieren“) | Empfehlung: Gmail nach Proton Mail umziehen |
| Wispr Flow | **Handy** (Diktieren, läuft komplett lokal) | nativ. Ein/aus mit **Meta+H**, siehe unten „Diktieren“. |
| WinRAR, 7-Zip | im Dateimanager eingebaut (Rechtsklick → Entpacken) | rar, 7z, zip |
| Mullvad VPN, IVPN | beide | nativ. **Immer nur ein VPN gleichzeitig verbinden**, siehe unten. |

## AppImages mit Gear Lever (z. B. Icedrive)

1. Programm-Seite öffnen und die **AppImage**-Datei laden:
   - Icedrive: https://icedrive.net/apps/desktop-laptop (Linux)
2. Die Datei doppelklicken → **Gear Lever** öffnet sich → „Integrieren“.
3. Fertig, das Programm steht im Startmenü. Gear Lever meldet auch Updates.

## Bitcoin & Krypto

| App | Zweck | Absicherung |
|---|---|---|
| BitBoxApp | BitBox | USB-Regeln eingebaut |
| Blockstream App (Green) | BTC, Liquid, Lightning, Jade | nativ (offizielles Programm) |
| Sparrow | BTC für Profis, Hardware-Wallets, Multisig | nativ |
| Electrum | BTC + Lightning | **Firejail-Käfig** (sieht deine Dateien nicht) |
| Feather | Monero (XMR) | nativ |
| Aqua | nur Android/iOS | – |

Tipp: Für größere Beträge immer die Hardware-Wallet benutzen. Auf dem Laptop 1 (Trading) ist
alles dabei, aber keine Spiele und keine Hacker-Tools, damit es schlank bleibt.

## Sicherheit & Datenschutz

| App | Zweck |
|---|---|
| Portmaster (aus, bei Bedarf einschalten) | Programm-Firewall (Schalter `programmFirewall`) |
| Mullvad Browser, Tor Browser | anonym surfen |
| VeraCrypt | verschlüsselte Container/USB-Sticks |
| Metadata Cleaner, BleachBit | Metadaten entfernen, Datenmüll löschen |
| ClamTk | Virenscanner für Downloads/USB-Sticks |
| Vorta | verschlüsselte Backups (z.B. auf die externe SSD) |
| Schnappschüsse (btrfs-assistant) | Sicherungspunkte deiner Dateien |

## Mit deinem GrapheneOS-Handy

| Am PC | Am Handy (F-Droid/Accrescent/Play) | Wofür |
|---|---|---|
| KDE Connect (PC) / GSConnect (Laptops) | KDE Connect | Dateien, Zwischenablage, Benachrichtigungen |
| LocalSend | LocalSend | Dateien schicken, ohne Cloud |
| Syncthing | Syncthing-Fork | Ordner automatisch abgleichen, ohne Cloud |
| Proton-Apps | Proton-Apps | Mail, Pass, VPN, Drive |
| Signal, Molly | Signal / Molly | Messenger |

## Selbst gehostete Cloud

Das ist **Nextcloud**. Der Nextcloud-Client ist installiert. Daneben ist Syncthing dabei.

## Fotobearbeitung (statt Adobe)

| Adobe | Open Source |
|---|---|
| Photoshop | GIMP, Krita, Pinta (einfach) |
| Lightroom | darktable, RawTherapee |
| Illustrator | Inkscape |
| InDesign | Scribus |
| Premiere | Kdenlive |

## Elgato

Elgato hat keine Linux-Apps. Stattdessen:
- **Stream Deck** → StreamController (fertig eingerichtet)
- **Facecam/Cam Link/Capture-Karten** → laufen ohne Treiber; Regler in „Kamera-Regler“ (cameractrls) oder guvcview
- **Key Light** → über die Elgato-App am Handy steuern

## Programme anderer Systeme

- **Distrobox** (Oberfläche **BoxBuddy**): fertige Debian-, Fedora- und Arch-Box.
  In BoxBuddy die Box wählen → Programm installieren → erscheint im Startmenü.
- **Bottles**: Windows-Programme mit Oberfläche. Sierra Chart bleibt in seiner eigenen Umgebung.
- **Gear Lever**: AppImages.
- **Flatpak/Discover/GNOME Software**: App-Store.

## Drei VPNs: so stören sie sich nicht

- Immer nur **ein** VPN verbinden. Vor dem Wechsel das alte trennen.
- Nur **eins** darf „Beim Start verbinden“ und „Kill Switch“ eingeschaltet haben (Empfehlung: Mullvad).
- Kein Internet mehr, nachdem Proton VPN beendet wurde? Im Terminal:
  `nmcli connection delete pvpn-killswitch pvpn-killswitch-ipv6`

## Brave-Erweiterungen (einmal selbst installieren)

Brave hat keine Vorgaben mehr, also installierst du Erweiterungen selbst: Link öffnen, „Hinzufügen“.
Werbeblocker brauchst du nicht, den hat Brave eingebaut. Bitwarden bewusst nicht (nur die App).
**Zuerst diese zwei:** DeepL und Loom (erste zwei Zeilen). Loom-Videos ansehen: Web-App „Loom“ im Dock.

| Erweiterung | Link |
|---|---|
| DeepL | https://chromewebstore.google.com/detail/cofdbpoegempjloogbagkncekinflcnj |
| Loom (Videos aufnehmen und als Link teilen) | https://chromewebstore.google.com/detail/liecbddmkiiihnedobmlmillhodjkdmb |
| Consent-O-Matic (lehnt Cookie-Banner automatisch ab) | https://chromewebstore.google.com/detail/mdjildafknihdffpkfmmpnpoiajfjnjd |
| Privacy Pass (weniger Captchas bei Cloudflare) | https://chromewebstore.google.com/detail/ajhmfdgkijocedmfjonnpjfojldioehi |
| Buster (löst Captchas per Sprache) | https://chromewebstore.google.com/detail/mpbjkejclgfgadiemmefgebjfooflfhl |
| SponsorBlock (überspringt Werbung in YouTube-Videos) | https://chromewebstore.google.com/detail/mnjggcdmjocbbbhaepdhchncahnbgone |
| DeArrow (bessere YouTube-Titel/Vorschaubilder) | https://chromewebstore.google.com/detail/enamippconapkdmgfgjchkhakpfinmaj |
| Return YouTube Dislike | https://chromewebstore.google.com/detail/gebbhagfogifgggkldgodflihgfeippi |
| ClearURLs (entfernt Tracking aus Links) | https://chromewebstore.google.com/detail/lckanjgmijmafbedllaakclkaicjfmnk |
| LocalCDN (lädt Bibliotheken lokal statt von Google & Co.) | https://chromewebstore.google.com/detail/njdfdhgcmkocbgbhcioffdbicglldapd |
| Vimium (Browser per Tastatur steuern) | https://chromewebstore.google.com/detail/dbepggeogbaibhgnhhndojpepiihcmeb |
| Tab Session Manager (Tab-Sitzungen speichern) | https://chromewebstore.google.com/detail/iaiomicjabeggjcfkbimgmglanimpnae |
| Unhook (YouTube ohne Empfehlungen) | https://chromewebstore.google.com/detail/khncfooichmfjbepaaaebmommgaepoid |
| Wayback Machine (alte Versionen von Seiten) | https://chromewebstore.google.com/detail/fpnmgdkabkmnadcjpehmlllkndpkmiak |

## Ferdium einrichten (einmalig, 2 Minuten)

Ferdium sammelt deine Messenger in einem Fenster. Beim ersten Start:
1. „Ohne Konto benutzen“ (Use Ferdium without an Account) wählen.
2. Links auf **+** → **WhatsApp** → Hinzufügen → QR-Code mit dem Handy scannen.
3. Genauso **Telegram** und **Element** (Matrix) hinzufügen.

Signal, Threema und Discord (Vesktop) bleiben eigene Apps, aber nicht im Dock: im Startmenü suchen.
Vorab einrichten kann die Konfiguration die Reiter nicht: Ferdium speichert sie in seiner
eigenen Datenbank, und jeder Dienst braucht ohnehin deine Anmeldung.

## KI-Menü (alle KIs an einer Stelle)

Im Dock sitzt das Symbol **KI** (Netz aus Punkten). Auf GNOME sitzt es oben rechts.
Ein Klick zeigt alle KIs, noch ein Klick öffnet eine.

- **Echte App:** Claude, Lumo und ChatGPT (offizielle App von OpenAI, braucht ein Konto).
- **ChatGPT „ohne Konto“:** dasselbe ChatGPT im KI-Fenster, dort kannst du ohne Anmeldung fragen.
- **KI-Fenster:** Perplexity, Grok, Z.ai. Von ihnen gibt es keine offizielle Linux-App für den
  Chat (Stand Dezember 2026). Das KI-Fenster ist ein kleines eigenes Fenster mit eigenem Profil:
  kein Brave-Verlauf, Logins bleiben gespeichert.
- **Echte Logos:** jede bekannte KI zeigt ihr echtes Logo, fest eingebaut. Nur bei einer
  eigenen KI holt das Menü das Logo einmal von der Seite (`ki-app logos` holt es neu).
- Unter jedem Namen steht klein **App**, **Fenster** oder **ohne Konto**.
- Mehr oder andere KIs: in `einstellungen.nix` die Liste `kiListe` ändern, z. B. `"gemini"`,
  `"mistral"`, `"deepseek"`, `"copilot"` dazuschreiben, oder eine eigene:
  `{ name = "Name"; url = "https://..."; }`. Danach `system-apply`.
- ChatGPT nur im Fenster, ohne die App: `chatgptApp = false;`

## Kindle

Im Android-Menü neben der Uhr ist **Kindle**: die echte Android-Kindle-App mit allen gekauften Büchern
und deinen eigenen PDFs. Einrichtung und Tipps: [17-kindle.md](17-kindle.md).

## Diktieren (Meta+H)

Sprechen statt tippen, auf Deutsch oder Englisch. Läuft komplett auf deinem PC, nichts geht
ins Internet.

1. Cursor dahin setzen, wo der Text hin soll (Chat, Notiz, Brave ...).
2. **Meta+H** drücken und sprechen.
3. **Meta+H** nochmal drücken. Nach ein bis zwei Sekunden steht der Text da.

**Beim allerersten Mal** öffnet sich das Fenster von **Handy** (so heißt das Programm, nichts
mit dem Telefon). Dort das Modell **Parakeet V3** wählen und laden (etwa 0,5 GB, einmalig).
Danach läuft Handy unsichtbar mit einem Symbol unten rechts. Sprache stellt sich von selbst ein.

- Befehl im Terminal: `dictate` (alt: `diktieren`).
- Im Terminal (Wave, Konsole) fügt Strg+V nicht ein. Dort danach **Strg+Umschalt+V** drücken,
  der Text liegt in der Zwischenablage.
- Geht nichts? Einmal ab- und wieder anmelden (das Einfügen braucht nach dem Update ein neues
  Recht). Ausschalten: `handy = false;` in einstellungen.nix.

## Übersetzer (Crow Translate)

Unten rechts im Systembereich ist das Symbol vom **Übersetzer** (startet automatisch).

1. Auf das Symbol klicken, es öffnet sich ein kleines Fenster.
2. Deutschen Text eintippen oder einfügen, dann Strg+Enter. Er wird zu **Englisch** übersetzt.
   Englischen Text aus Discord/WhatsApp einfügen, dann wird er zu **Deutsch**.
3. Auf das Kopieren-Symbol unter der Übersetzung klicken und im Chat mit Strg+V einfügen.

**Mit DeepL statt Google:** Im Fenster oben bei den Übersetzungsdiensten „DeepL“ wählen.
Crow fragt DeepL über einen freien Vermittlungsdienst (Mozhi) an, ohne Konto.

Gut zu wissen: Der Text geht zum Übersetzen ins Internet (wie bei der DeepL-Webseite).
Passwörter und Privates also nicht hineinkopieren.

## Obsidian = dein Claude-Ordner

Alles von Claude liegt an einem Ort, deinem Obsidian-Tresor **Dokumente/Obsidian**
(Obsidian im Dock), und bleibt privat auf deinem PC:

- **Claude-Gedächtnis**: alles, was Claude sich über dich und deine Geräte gemerkt hat.
- **Claude-Chats**: deine alten Chats von claude.ai, eine Notiz pro Chat.
- **Claude-Projekte**: deine Projekte mit Anweisungen und Dateien.
- **Claude-Artefakte**: Dokumente, Seiten und Bilder, die Claude gemacht hat (selbst hineinlegen).
- **Claude-Exporte**: die Original-ZIPs der Claude-Datenexporte.
- **Mini-Programme**: Verknüpfung zu deinen Skripten (`pc-customize`).

Wo was liegt, zeigt der Befehl `folders`.

**Gedächtnis übernehmen:** Die Datei `claude-memory.zip` von Claude nach Downloads laden,
dann im Terminal `claude-export-import` eingeben.

**Alle Chats übernehmen:**
1. claude.ai → Einstellungen → Datenschutz → **Daten exportieren**. Du bekommst eine E-Mail mit Link.
2. Die ZIP aus der E-Mail nach Downloads laden.
3. Im Terminal: `claude-export-import`. Fertig, die Chats sind in Obsidian.
   Später nochmal machen geht jederzeit: Vorhandene Notizen werden aktualisiert, deine bleiben.

**Claude mit diesem Gedächtnis fragen:** im Terminal `claude-memory`. Claude startet im Tresor
und kann alle Notizen lesen (z. B. „Was haben wir zu Sierra Chart entschieden?“).

### NexusFi in Ferdium

1. Ferdium öffnen, links unten auf **+** (Dienst hinzufügen).
2. Oben suchen: **Custom Website** auswählen.
3. Name: `NexusFi`, Adresse: `https://nexusfi.com/`
4. Bei „Eigenes Symbol“ auf das Bildfeld klicken und **Bilder/Symbole/nexusfi.png** wählen.
5. **Speichern**. Danach einmal auf der Seite oben rechts „Login“, Ferdium merkt sich die Anmeldung.

## Englisch lesen mit Übersetzung

**Markieren + Meta+Y (überall):** In einem PDF (Okular), in Brave oder sonst wo ein Wort oder
einen Satz mit der Maus markieren, dann **Meta+Y**. Oben rechts erscheint die deutsche Übersetzung
(15 Sekunden). Sie ist auch gleich kopiert.

**E-Books (EPUB) mit Foliate:** EPUB-Dateien öffnen sich in **Foliate**. Wort markieren → im
kleinen Menü **Übersetzen** wählen. Foliate kann auch PDFs öffnen (Datei → Öffnen).
Kindle-Bücher gehen dort nicht (Kopierschutz), die liest du in der Kindle-App (Android-Menü neben der Uhr).
