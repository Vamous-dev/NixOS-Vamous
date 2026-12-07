# ──────────────────────────────────────────────────────────────────────
# Kindle mit ALLEN Inhalten, auch deinen eigenen PDFs ("An Kindle senden").
#
# Warum nicht die Web-App? Amazons Kindle für Web (read.amazon.de) zeigt nur
# gekaufte Bücher und Kindle+, keine eigenen Dokumente. Kindle für PC gibt es
# seit Juni 2026 nicht mehr, und die neue Windows-App läuft nicht unter Wine.
# Darum läuft hier die echte Android-Kindle-App in Waydroid (Android in einem
# Fenster). Sie zeigt Bücher UND Dokumente, genau wie dein Kindle.
#
#   kindle        Startet Kindle. Beim ersten Mal richtet es sich selbst ein
#                 (ca. 15 Minuten, einmal Google-Konto, einmal Amazon-Konto).
#   kindle-setup  Die Einrichtung von Hand (nochmal) starten.
#   kindle-usb    Holt die PDFs direkt vom angesteckten Kindle (USB-Kabel)
#                 nach Dokumente/Kindle-Dokumente. Geht sofort, ganz ohne Konto.
#
# Keine Kopierschutz-Umgehung: gekaufte Bücher bleiben in der Kindle-App.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: kindleApp in einstellungen.nix
# ──────────────────────────────────────────────────────────────────────
{ config, pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  waydroidScript = pkgs.python3Packages.callPackage ../pakete/waydroid-script { };
  waydroid = config.virtualisation.waydroid.package;
  paket = "com.amazon.kindle";
  merker = "$HOME/.local/state/nixos-config/kindle-eingerichtet";

  # Gemeinsame Teile der drei Befehle
  gemeinsam = ''
    gruen() { printf '\033[1;32m%s\033[0m\n' "$*"; }
    rot() { printf '\033[1;31m%s\033[0m\n' "$*"; }
    gelb() { printf '\033[1;33m%s\033[0m\n' "$*"; }
    info() { printf '\033[1;34m▶ %s\033[0m\n' "$*"; }
    weiter() { read -r -p "$1 (Enter drücken) " _; }
    mkdir -p "$HOME/.local/state/nixos-config"
    PROTOKOLL="$HOME/.local/state/nixos-config/kindle.log"

    # Android-Sitzung starten (falls nicht schon läuft) und warten, bis sie bereit ist.
    android_bereit() {
      [[ "$(waydroid prop get sys.boot_completed 2>/dev/null | tail -n 1)" == "1" ]]
    }
    android_starten() {
      if ! android_bereit; then
        setsid waydroid session start >>"$PROTOKOLL" 2>&1 < /dev/null &
        for _ in $(seq 1 120); do
          android_bereit && break
          sleep 1
        done
      fi
      android_bereit
    }
    android_neustart() {
      waydroid session stop >>"$PROTOKOLL" 2>&1 || true
      sleep 3
      android_starten
    }
    kindle_installiert() {
      waydroid app list 2>/dev/null | grep -q "packageName: ${paket}"
    }
  '';

  setup = pkgs.writeShellApplication {
    name = "kindle-setup";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux wl-clipboard xdg-utils libnotify waydroid waydroidScript lzip sqlite androidFix ];
    text = gemeinsam + ''
      echo "=== kindle-setup $(date '+%d.%m.%Y %H:%M:%S') ===" >>"$PROTOKOLL"
      echo
      gruen "Kindle mit allen Büchern UND deinen PDFs einrichten"
      echo
      echo "Das passiert einmalig (ca. 15 Minuten):"
      echo "  1. Android für Kindle herunterladen (ca. 1 GB)"
      echo "  2. Dieses Android einmal bei Google anmelden (für den Play Store)"
      echo "  3. Kindle aus dem Play Store installieren und mit Amazon anmelden"
      echo
      echo "Zwischendurch fragt es nach deinem PC-Passwort."
      echo

      if [[ "''${XDG_SESSION_TYPE:-}" != "wayland" ]]; then
        rot "Das geht nur in der normalen Plasma-Sitzung (Wayland)."
        echo "Abmelden, unten links beim Anmelden \"Plasma (Wayland)\" wählen, nochmal versuchen."
        exit 1
      fi

      # ── 1. Android herunterladen ──
      if [[ ! -f /var/lib/waydroid/waydroid.cfg ]]; then
        info "Schritt 1/3: Android herunterladen (ca. 1 GB, je nach Internet 2 bis 10 Minuten)"
        sudo env PATH="$PATH" ${waydroid}/bin/waydroid init -s GAPPS -f
        sudo systemctl restart waydroid-container
      else
        gruen "Schritt 1/3: Android ist schon da."
      fi

      # ARM-Übersetzung (Intel-Variante), ohne sie startet die Kindle-App nicht
      if [[ ! -e /var/lib/waydroid/overlay/system/lib64/libhoudini.so ]]; then
        info "Übersetzer für Android-Apps einbauen (libhoudini)"
        waydroid session stop >>"$PROTOKOLL" 2>&1 || true
        sudo env PATH="$PATH" ${waydroidScript}/bin/waydroid-script install libhoudini
        sudo systemctl restart waydroid-container
      fi

      info "Android starten (beim ersten Mal bis zu 2 Minuten)"
      if ! android_starten; then
        rot "Android startet nicht. Bitte PC neu starten und kindle-setup nochmal eingeben."
        echo "Für Claude: das Protokoll steht in $PROTOKOLL"
        exit 1
      fi
      # Jede Android-App im eigenen Fenster statt in einem großen Handy-Bildschirm
      if [[ "$(waydroid prop get persist.waydroid.multi_windows 2>/dev/null | tail -n 1)" != "true" ]]; then
        waydroid prop set persist.waydroid.multi_windows true >>"$PROTOKOLL" 2>&1 || true
        android_neustart || true
      fi

      # ── 2. Bei Google anmelden ──
      if [[ ! -e "$HOME/.local/state/nixos-config/kindle-google-registriert" ]]; then
        info "Schritt 2/3: Dieses Android bei Google anmelden"
        id=""
        for _ in $(seq 1 30); do
          id="$(sudo env PATH="$PATH" ${waydroidScript}/bin/waydroid-script certified 2>/dev/null | grep -Eo '^[0-9]{6,}' | head -n 1 || true)"
          [[ -n "$id" ]] && break
          sleep 4
        done
        if [[ -z "$id" ]]; then
          rot "Die Geräte-Nummer kam nicht. kindle-setup bitte nochmal eingeben."
          exit 1
        fi
        printf '%s' "$id" | wl-copy
        echo
        echo "Deine Android-Nummer ist kopiert: $id"
        echo "Gleich öffnet sich eine Google-Seite. Dort:"
        echo "  1. Mit deinem Google-Konto anmelden"
        echo "  2. Ins Feld \"Google Services Framework Android ID\" klicken, Strg+V"
        echo "  3. \"Ich bin kein Roboter\" anklicken, dann \"Registrieren\""
        echo
        weiter "Bereit?"
        xdg-open "https://www.google.com/android/uncertified" >/dev/null 2>&1 || true
        weiter "Registriert?"
        touch "$HOME/.local/state/nixos-config/kindle-google-registriert"
        echo
        gelb "Google braucht jetzt oft 5 bis 20 Minuten, bis der Play Store geht."
        echo "Kurz Kaffee holen. Ich starte Android danach neu."
        weiter "Nach ca. 10 Minuten:"
        android_neustart || true
      else
        gruen "Schritt 2/3: Bei Google schon angemeldet."
      fi

      # Bildschirmtastatur aus, deutsche Tastatur, Deutsch
      if [[ ! -e "$HOME/.local/state/nixos-config/android-fix-1" ]]; then
        android-fix || true
      fi

      # ── 3. Kindle installieren ──
      if ! kindle_installiert; then
        info "Schritt 3/3: Kindle installieren"
        echo "Gleich öffnet sich der Play Store bei der Kindle-App:"
        echo "  1. Mit deinem Google-Konto anmelden (wie eben)"
        echo "  2. \"Installieren\" klicken und warten"
        echo "Steht dort \"Gerät nicht zertifiziert\" oder geht nichts: Fenster offen lassen,"
        echo "10 Minuten warten, dann kindle-setup nochmal eingeben."
        weiter "Bereit?"
        waydroid app intent android.intent.action.VIEW "market://details?id=${paket}" >>"$PROTOKOLL" 2>&1 \
          || waydroid app launch com.android.vending >>"$PROTOKOLL" 2>&1 || true
        echo
        echo "Ich warte, bis Kindle installiert ist (höchstens 30 Minuten) ..."
        for _ in $(seq 1 180); do
          kindle_installiert && break
          sleep 10
        done
      fi

      if ! kindle_installiert; then
        rot "Kindle ist noch nicht installiert."
        echo "Später einfach nochmal kindle-setup eingeben. Erledigte Schritte werden übersprungen."
        exit 1
      fi

      ${lib.optionalString (e.androidStores or true) ''
      # F-Droid und Aurora Store (geprüft), dann deine übrigen Apps
      info "F-Droid und Aurora Store installieren (Signatur wird geprüft)"
      ${androidStores}/bin/android-stores || gelb "Stores später nochmal: android-stores"
      ''}
      ${androidRestore}/bin/android-restore || true

      touch "${merker}"
      echo
      gruen "Fertig! Kindle startet jetzt."
      echo "  1. Mit deinem Amazon-Konto anmelden"
      echo "  2. Unten auf \"Bibliothek\", dann oben \"Filter\" > \"Dokumente\": da sind deine PDFs"
      echo "Ab jetzt: Kindle im Startmenü oder Dock anklicken."
      waydroid app launch ${paket} >>"$PROTOKOLL" 2>&1 || true
      weiter "Fenster schließen:"
    '';
  };

  # Startet Kindle. Erster Klick: Einrichtung im Terminal.
  start = pkgs.writeShellApplication {
    name = "kindle";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux libnotify kdePackages.konsole waydroid setup androidFix wl-clipboard clipboardPush ];
    text = gemeinsam + ''
      if [[ ! -e "${merker}" ]]; then
        if [[ -t 0 ]]; then exec kindle-setup; fi
        exec konsole -e kindle-setup
      fi
      # Einmalig nach dem Update: Tastatur und Sprache in Android einstellen
      if [[ ! -e "$HOME/.local/state/nixos-config/android-fix-1" ]]; then
        if [[ -t 0 ]]; then android-fix || true; else konsole -e android-fix || true; fi
      fi
      if ! android_bereit; then
        notify-send -i accessories-dictionary "Kindle startet" "Nach dem Hochfahren dauert der erste Start ca. 20 Sekunden." || true
        if ! android_starten; then
          notify-send -u critical "Kindle" "Startet nicht. Im Terminal kindle-setup eingeben." || true
          exit 1
        fi
      fi
      # Kindle-Logo fürs Startmenü/Dock übernehmen (einmalig)
      logo="$HOME/.local/share/waydroid/data/icons/${paket}.png"
      ziel="$HOME/.local/share/icons/hicolor/256x256/apps/kindle-app.png"
      if [[ -s "$logo" && ! -s "$ziel" ]]; then
        mkdir -p "$(dirname "$ziel")"
        cp "$logo" "$ziel" || true
      fi
      # Aktuelle PC-Zwischenablage gleich nach Android
      wl-paste --no-newline --type text 2>/dev/null | android-clipboard-push || true
      ${lib.optionalString (e.androidStores or true) ''
      # Einmalig: F-Droid und Aurora Store (geprüft) im Hintergrund nachinstallieren
      if [[ ! -e "$HOME/.local/state/nixos-config/android-stores-1" ]]; then
        (setsid ${androidStores}/bin/android-stores >>"$PROTOKOLL" 2>&1 < /dev/null &)
      fi
      ''}      exec waydroid app launch ${paket}
    '';
  };

  # Holt die eigenen Dokumente vom angesteckten Kindle (USB).
  usb = pkgs.writeShellApplication {
    name = "kindle-usb";
    runtimeInputs = with pkgs; [ coreutils findutils gnugrep util-linux go-mtpfs xdg-utils libnotify ];
    text = gemeinsam + ''
      ziel="$HOME/Dokumente/Kindle-Dokumente"
      mkdir -p "$ziel"
      quelle=""
      mtp=""
      aufraeumen() {
        if [[ -n "$mtp" ]]; then
          fusermount -u "$mtp" 2>/dev/null || true
          rmdir "$mtp" 2>/dev/null || true
        fi
      }
      trap aufraeumen EXIT

      # Ältere Kindles: erscheinen als USB-Laufwerk
      for d in /run/media/"$USER"/*; do
        if [[ -d "$d/documents" ]]; then quelle="$d/documents"; break; fi
      done
      # Neuere Kindles (ab 2024): MTP wie ein Handy
      if [[ -z "$quelle" ]]; then
        mtp="$(mktemp -d)"
        go-mtpfs -android=false "$mtp" >>"$PROTOKOLL" 2>&1 &
        for _ in $(seq 1 15); do
          mountpoint -q "$mtp" && break
          sleep 1
        done
        if mountpoint -q "$mtp"; then
          quelle="$(find "$mtp" -maxdepth 2 -type d -iname documents 2>/dev/null | head -n 1 || true)"
        fi
      fi
      if [[ -z "$quelle" ]]; then
        rot "Kein Kindle gefunden."
        echo "Kindle per USB-Kabel anstecken, entsperren, und Dolphin schließen. Dann nochmal kindle-usb."
        exit 1
      fi

      info "Kopiere deine Dokumente von $quelle"
      anzahl=0
      while IFS= read -r -d "" datei; do
        name="$(basename "$datei")"
        if [[ ! -e "$ziel/$name" ]]; then
          cp "$datei" "$ziel/$name" && anzahl=$((anzahl + 1))
        fi
      done < <(find "$quelle" -type f \( -iname '*.pdf' -o -iname '*.epub' -o -iname '*.docx' -o -iname '*.txt' -o -iname '*.azw3' -o -iname '*.mobi' \) -not -path '*.sdr/*' -print0)
      gruen "$anzahl neue Datei(en) in Dokumente/Kindle-Dokumente."
      echo "Hinweis: Nur was auf dem Kindle heruntergeladen ist, kann kopiert werden."
      xdg-open "$ziel" >/dev/null 2>&1 || true
    '';
  };


  # Android alltagstauglich machen (einmalig, braucht dein PC-Passwort):
  # Bildschirmtastatur aus, deutsche Tastatur, Android auf Deutsch.
  androidFix = pkgs.writeShellApplication {
    name = "android-fix";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux waydroid ];
    text = gemeinsam + ''
      echo "=== android-fix $(date '+%d.%m.%Y %H:%M:%S') ===" >>"$PROTOKOLL"
      gruen "Android einstellen: echte Tastatur, deutsches Layout, Deutsch"
      echo "Fragt gleich nach deinem PC-Passwort."
      if ! android_starten; then
        rot "Android startet nicht. PC neu starten und android-fix nochmal eingeben."
        exit 1
      fi
      sh_android() { sudo ${waydroid}/bin/waydroid shell -- /system/bin/sh -c "$1" 2>&1 | tee -a "$PROTOKOLL" >/dev/null; }

      info "Bildschirmtastatur aus (deine echte Tastatur reicht)"
      sh_android "settings put secure show_ime_with_hard_keyboard 0" || true

      info "Deutsche Tastatur (Y/Z, Umlaute, Sonderzeichen wie am PC)"
      # Android merkt sich das Layout je Tastatur. Die Waydroid-Tastatur ist
      # immer "vendor:1,product:1" (Android-Quelltext, InputManagerService).
      xml="<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
      <input-manager-state>
        <input-devices>
          <input-device descriptor=\"vendor:1,product:1\">
            <keyboard-layout descriptor=\"com.android.inputdevices/com.android.inputdevices.InputDeviceReceiver/keyboard_layout_german\" current=\"true\" />
          </input-device>
        </input-devices>
      </input-manager-state>"
      daten="$(printf '%s\n' "$xml" | base64 -w0)"
      f=/data/system/input-manager-state.xml
      sh_android "echo $daten | base64 -d > $f.tmp && chown 1000:1000 $f.tmp && chmod 600 $f.tmp && rm -f $f.bak $f.new && mv $f.tmp $f && (restorecon $f 2>/dev/null; true)" || true

      info "Android auf Deutsch"
      sh_android "setprop persist.sys.locale de-DE" || true

      info "Android neu starten"
      android_neustart || true

      # Zwischenablage: läuft der Abgleich mit dem PC?
      if grep -q "missing pyclip" /var/lib/waydroid/waydroid.log 2>/dev/null; then
        gelb "Hinweis: Der Zwischenablage-Abgleich meldet einen Fehler. Nimm Meta+Strg+V."
      fi
      touch "$HOME/.local/state/nixos-config/android-fix-1"
      gruen "Fertig."
      echo "Passwörter: Strg+V geht jetzt in Android-Apps. Falls nicht: Meta+Strg+V tippt die"
      echo "Zwischenablage direkt ins Android-Feld. Noch bequemer: Bitwarden in Android, siehe anleitung/17-kindle.md"
    '';
  };

  # Meta+Strg+V: tippt die Zwischenablage (z.B. Passwort aus Bitwarden) ins
  # gerade angeklickte Feld einer Android-App. Geht auch, wenn Strg+V dort nicht geht.
  androidPaste = pkgs.writeShellApplication {
    name = "android-paste";
    # Tippt wie die echte Tastatur (ydotool), geht in jedem Android-Feld
    runtimeInputs = with pkgs; [ coreutils wl-clipboard libnotify ydotool ];
    text = ''
      exec ${pkgs.python3}/bin/python3 -I ${../werkzeuge/android-paste.py}
    '';
  };

  # APK-Datei installieren (Doppelklick in Dolphin oder: android-install datei.apk)
  androidInstall = pkgs.writeShellApplication {
    name = "android-install";
    runtimeInputs = with pkgs; [ coreutils libnotify waydroid ];
    text = gemeinsam + ''
      if [[ $# -lt 1 || ! -f "$1" ]]; then
        echo "So geht's: android-install Datei.apk"
        exit 1
      fi
      if ! android_starten; then
        notify-send -u critical -a Android "Android startet nicht" "PC neu starten und nochmal versuchen." || true
        exit 1
      fi
      if waydroid app install "$1" >>"$PROTOKOLL" 2>&1; then
        notify-send -a Android "Installiert" "$(basename "$1") ist jetzt im Startmenü." || true
      else
        notify-send -u critical -a Android "Installieren ging nicht" "$(basename "$1")" || true
        exit 1
      fi
    '';
  };

  apkEintrag = pkgs.makeDesktopItem {
    name = "android-install";
    desktopName = "Android-App installieren";
    exec = "android-install %f";
    icon = "android-studio";
    mimeTypes = [ "application/vnd.android.package-archive" ];
    noDisplay = true;
  };


  # ── Zwischenablage PC → Android (normales Strg+V in Android-Apps) ──
  clipboardPython = pkgs.python3.withPackages (p: [ p.gbinder-python ]);
  clipboardPush = pkgs.writeShellApplication {
    name = "android-clipboard-push";
    runtimeInputs = with pkgs; [ coreutils wl-clipboard ];
    # timeout: schläft Android gerade, wartet es nicht ewig
    text = ''
      exec timeout 5 ${clipboardPython}/bin/python3 -I ${../werkzeuge/android-clipboard.py} "$@"
    '';
  };

  # ── Android bremsen, damit Sierra Chart & Co. immer Vorrang haben ──
  # Android bekommt nur einen kleinen Anteil der Rechenleistung, wenn der PC
  # ausgelastet ist (cpu.weight 20 statt 100), und höchstens 4 Kerne.
  # LXC legt Android in eine eigene Gruppe, die systemd nicht kennt. Darum
  # setzt dieser kleine Dienst die Grenzen alle 30 Sekunden (kostet nichts).
  bremse = pkgs.writeShellScript "android-bremse" ''
    for g in /sys/fs/cgroup/lxc.payload.waydroid /sys/fs/cgroup/*/lxc.payload.waydroid /sys/fs/cgroup/*/*/lxc.payload.waydroid; do
      [ -d "$g" ] || continue
      eltern="$(${pkgs.coreutils}/bin/dirname "$g")"
      ${pkgs.gnugrep}/bin/grep -qw cpu "$eltern/cgroup.subtree_control" 2>/dev/null \
        || echo "+cpu" > "$eltern/cgroup.subtree_control" 2>/dev/null || true
      [ -w "$g/cpu.weight" ] && [ "$(cat "$g/cpu.weight")" != "20" ] && echo 20 > "$g/cpu.weight"
      [ -w "$g/cpu.max" ] && [ "$(cat "$g/cpu.max")" != "400000 100000" ] && echo "400000 100000" > "$g/cpu.max"
      [ -w "$g/io.weight" ] && echo "default 20" > "$g/io.weight" 2>/dev/null
    done
    exit 0
  '';

  # Ist 10 Minuten lang keine Android-App offen, wird Android ganz beendet.
  # Das gibt den Arbeitsspeicher frei (mehrere GB). Der nächste Klick auf eine
  # Android-App startet es wieder (ca. 20 Sekunden). Das Android-Menü neben der
  # Uhr startet Android NICHT, es liest nur Dateien.
  # "Keine App offen": auf KDE fragt es KWin nach Fenstern "waydroid.*" (kdotool),
  # sonst zählt nur Androids eigener Schlafmodus (FROZEN). Früher NUR FROZEN: das
  # kam erst nach der Bildschirm-Abschaltung, darum blieb Android oft stundenlang an.
  schlafen = pkgs.writeShellApplication {
    name = "android-schlafen";
    runtimeInputs = with pkgs; [ coreutils gnugrep waydroid kdotool ];
    text = ''
      merk="''${XDG_RUNTIME_DIR:-/tmp}/android-schlaeft-seit"
      status="$(waydroid status 2>/dev/null || true)"
      if ! grep -q "^Session:.*RUNNING" <<<"$status"; then
        rm -f "$merk"; exit 0   # Android läuft gar nicht
      fi
      untaetig=0
      if grep -q "^Container:.*FROZEN" <<<"$status"; then
        untaetig=1
      elif fenster="$(kdotool search --class '^waydroid' 2>/dev/null)"; then
        [[ -z "$fenster" ]] && untaetig=1
      fi
      if (( untaetig )); then
        [[ -e "$merk" ]] || date +%s > "$merk"
        if (( $(date +%s) - $(cat "$merk") >= 600 )); then
          waydroid session stop >/dev/null 2>&1 || true
          rm -f "$merk"
        fi
      else
        rm -f "$merk"
      fi
    '';
  };


  # ── Weitere Android-Apps mit eigenem Symbol im Dock/Startmenü ──
  # Erster Klick: öffnet den Play Store bei der App ("Installieren").
  # Danach startet der Klick die App direkt. Neue App: einfach hier ergänzen.
  androidApps = [
    { id = "android-audible"; name = "Audible"; paket = "com.audible.application"; text = "Hörbücher"; }
  ];

  androidStart = pkgs.writeShellApplication {
    name = "android-start";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux libnotify kdePackages.konsole waydroid wl-clipboard clipboardPush setup ];
    text = gemeinsam + ''
      if [[ $# -lt 1 ]]; then
        echo "So geht's: android-start paket.name [Name] [Symbolname]"
        exit 1
      fi
      app="$1"; name="''${2:-$1}"; symbol="''${3:-}"
      if [[ ! -f /var/lib/waydroid/waydroid.cfg ]]; then
        notify-send -a Android "Android einrichten" "Einmalig, ca. 15 Minuten. Danach $name nochmal anklicken." || true
        if [[ -t 0 ]]; then exec kindle-setup; fi
        exec konsole -e kindle-setup
      fi
      if ! android_bereit; then
        notify-send -a Android "$name startet" "Nach dem Hochfahren dauert der erste Start ca. 20 Sekunden." || true
        if ! android_starten; then
          notify-send -u critical -a Android "$name" "Android startet nicht. PC neu starten und nochmal versuchen." || true
          exit 1
        fi
      fi
      # Aktuelle PC-Zwischenablage gleich nach Android
      wl-paste --no-newline --type text 2>/dev/null | android-clipboard-push || true
      ${lib.optionalString (e.androidStores or true) ''
      # Einmalig: F-Droid und Aurora Store (geprüft) im Hintergrund nachinstallieren
      if [[ ! -e "$HOME/.local/state/nixos-config/android-stores-1" ]]; then
        (setsid ${androidStores}/bin/android-stores >>"$PROTOKOLL" 2>&1 < /dev/null &)
      fi
      ''}      if ! waydroid app list 2>/dev/null | grep -qxF "packageName: $app"; then
        notify-send -a Android "$name installieren" "Im Play Store auf \"Installieren\" klicken. Danach startet $name hier per Klick." || true
        exec waydroid app intent android.intent.action.VIEW "market://details?id=$app"
      fi
      # Logo der App fürs Dock übernehmen (einmalig)
      if [[ -n "$symbol" ]]; then
        logo="$HOME/.local/share/waydroid/data/icons/$app.png"
        ziel="$HOME/.local/share/icons/hicolor/256x256/apps/$symbol.png"
        if [[ -s "$logo" && ! -s "$ziel" ]]; then
          mkdir -p "$(dirname "$ziel")"
          cp "$logo" "$ziel" || true
        fi
      fi
      exec waydroid app launch "$app"
    '';
  };

  androidEintraege = map (a: pkgs.makeDesktopItem {
    name = a.id;
    desktopName = a.name;
    genericName = a.text;
    exec = "android-start ${a.paket} ${lib.escapeShellArg a.name} ${a.id}";
    icon = a.id;
    startupWMClass = "waydroid.${a.paket}"; # Fenster gehört zum Dock-Symbol
    categories = [ "AudioVideo" ];
    keywords = [ (lib.toLower a.name) "android" ];
  }) androidApps;

  # Ersatz-Symbol, bis die App installiert ist (dann kommt ihr echtes Logo)
  androidSymbole = pkgs.runCommand "android-app-symbole" { nativeBuildInputs = [ pkgs.librsvg ]; } (''
    mkdir -p $out/share/icons/hicolor/256x256/apps
  '' + lib.concatMapStrings (a: ''
    rsvg-convert -w 256 -h 256 ${pkgs.kdePackages.breeze-icons}/share/icons/breeze/devices/64/audio-headphones.svg \
      -o $out/share/icons/hicolor/256x256/apps/${a.id}.png
  '') androidApps);

  # Befehl je App, z.B. "audible"
  androidBefehle = map (a: pkgs.writeShellScriptBin (lib.toLower a.name) ''
    exec ${androidStart}/bin/android-start ${a.paket} ${lib.escapeShellArg a.name} ${a.id}
  '') androidApps;

  # Liste/Start für das Android-Menü neben der Uhr (pakete/android-menue)
  androidAppsListe = pkgs.runCommand "android-apps" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir -p $out/bin
    makeWrapper ${pkgs.python3}/bin/python3 $out/bin/android-apps \
      --add-flags "-I ${../pakete/android-menue/android-apps.py}" \
      --set ANDROID_AUSBLENDEN ${lib.escapeShellArg (lib.concatStringsSep "|" (e.androidAusblenden or [ ]))} \
      --suffix PATH : ${lib.makeBinPath [ pkgs.kdePackages.konsole start androidStart pkgs.procps pkgs.libnotify ]}
  '';
  # Dock-Symbol "Android-Apps": öffnet dasselbe Menü als kleines Fenster (KDE),
  # nochmal klicken schließt es. Auf GNOME zeigt es, wo das Menü oben rechts sitzt.
  androidAppsEintrag = pkgs.makeDesktopItem {
    name = "android-apps";
    desktopName = "Android-Apps";
    genericName = "Alle Android-Apps (Kindle, Audible ...)";
    exec = "android-apps menu";
    icon = "nixos-android-robot";
    startupWMClass = "plasmawindowed"; # Fenster gehört zum Dock-Symbol
    categories = [ "Utility" ];
    keywords = [ "android" "apps" "kindle" "audible" "waydroid" ];
  };
  androidAppsSymbol = pkgs.runCommand "android-apps-symbol" { } ''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/android-menue/ui/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-android-robot.svg
  '';

  # ── App-Stores ohne Google: F-Droid und Aurora Store (androidStores) ──
  # Werden einmal automatisch installiert, sobald Android läuft. Jede APK wird VOR
  # der Installation geprüft: Sie muss mit dem echten Schlüssel des Herstellers
  # signiert sein (SHA-256 des Zertifikats, fest hier eingetragen). Passt er nicht,
  # wird NICHTS installiert und es kommt eine rote Meldung.
  #   F-Droid: Schlüssel laut f-droid.org/docs/Release_Channels_and_Signing_Keys
  #   Aurora:  Schlüssel laut README von gitlab.com/AuroraOSS/AuroraStore (Releases dort)
  # Updates holen sich beide danach selbst (nur mit demselben Schlüssel möglich).
  fdroidSchluessel = "43238d512c1e5eb2d6569f4a3afbf5523418b82e0a3ed1552770abb9a9c9ccab";
  auroraSchluessel = "4c626157ad02bda3401a7263555f68a79663fc3e13a4d4369a12570941aa280f";
  androidStores = pkgs.writeShellApplication {
    name = "android-stores";
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused curl jq apksigner util-linux libnotify waydroid ];
    text = gemeinsam + ''
      # android-stores          installiert fehlende Stores (geprüft)
      # android-stores --check  prüft nur, ob eine APK-Datei echt ist: android-stores --check DATEI fdroid|aurora
      erwartet() { case "$1" in fdroid) echo "${fdroidSchluessel}" ;; aurora) echo "${auroraSchluessel}" ;; esac; }

      # Gibt 0 zurück, wenn die APK gültig signiert ist und ALLE Unterzeichner den erwarteten Schlüssel haben
      echt() {
        local datei="$1" soll="$2" ausgabe ist
        if ! ausgabe="$(apksigner verify --print-certs "$datei" 2>&1)"; then
          rot "Signatur ungültig: $datei"; return 1
        fi
        ist="$(grep -Ei 'certificate SHA-256 digest' <<<"$ausgabe" | sed -E 's/.*: *//' | tr 'A-F' 'a-f' | sort -u)"
        if [[ "$ist" != "$soll" ]]; then
          rot "FALSCHER SCHLÜSSEL in $datei"
          echo "  erwartet: $soll"
          echo "  gefunden: ''${ist:-keiner}"
          return 1
        fi
        return 0
      }

      if [[ "''${1:-}" == "--check" ]]; then
        [[ $# -eq 3 ]] || { echo "So geht's: android-stores --check DATEI.apk fdroid|aurora"; exit 2; }
        if echt "$2" "$(erwartet "$3")"; then gruen "Echt: $2 ist vom richtigen Hersteller signiert."; exit 0; fi
        exit 1
      fi

      installiert() { waydroid app list 2>/dev/null | grep -qxF "packageName: $1"; }
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT
      fehler=0

      holen() { # name paket url schluessel
        local name="$1" paket="$2" url="$3" soll="$4" datei="$tmp/$2.apk"
        if installiert "$paket"; then gruen "$name ist schon installiert."; return 0; fi
        info "$name herunterladen"
        if ! curl -fsSL --retry 3 -o "$datei" "$url"; then
          rot "$name: Download fehlgeschlagen ($url)"; return 1
        fi
        info "$name prüfen (Signatur des Herstellers)"
        if ! echt "$datei" "$soll"; then
          notify-send -u critical -a Android "$name NICHT installiert" "Die heruntergeladene Datei ist nicht vom echten Hersteller signiert. Nichts wurde installiert." || true
          return 1
        fi
        gruen "$name ist echt (Schlüssel stimmt). Installieren ..."
        if ! waydroid app install "$datei" >>"$PROTOKOLL" 2>&1; then
          rot "$name: Installation fehlgeschlagen (Protokoll: $PROTOKOLL)"; return 1
        fi
        for _ in $(seq 1 30); do installiert "$paket" && break; sleep 2; done
        if installiert "$paket"; then gruen "$name installiert."; else rot "$name: nach der Installation nicht gefunden."; return 1; fi
      }

      if ! android_starten; then
        rot "Android startet nicht. Später nochmal: android-stores"; exit 1
      fi

      holen "F-Droid" org.fdroid.fdroid "https://f-droid.org/F-Droid.apk" "${fdroidSchluessel}" || fehler=1

      # Aurora: neueste Version aus den offiziellen GitLab-Releases. Die normale APK
      # "AuroraStore-<Version>.apk" (nicht -hw/-preload/debug) steht als Link in der Beschreibung.
      aurora_rel="$(curl -fsSL --retry 3 "https://gitlab.com/api/v4/projects/AuroraOSS%2FAuroraStore/releases/permalink/latest" 2>/dev/null || true)"
      aurora_pfad="$(jq -r '.description // empty' <<<"$aurora_rel" 2>/dev/null \
        | grep -oE '\(/uploads/[0-9a-f]+/AuroraStore-[0-9.]+\.apk\)' | head -n 1 | tr -d '()' || true)"
      aurora_url=""
      [[ -n "$aurora_pfad" ]] && aurora_url="https://gitlab.com/-/project/6922885$aurora_pfad"
      if [[ -z "$aurora_url" ]]; then
        if ! installiert com.aurora.store; then rot "Aurora Store: Download-Adresse nicht gefunden (GitLab)."; fehler=1; fi
      else
        holen "Aurora Store" com.aurora.store "$aurora_url" "${auroraSchluessel}" || fehler=1
      fi

      if (( fehler )); then
        gelb "Nicht alles hat geklappt. Später nochmal im Terminal: android-stores"
        exit 1
      fi
      mkdir -p "$HOME/.local/state/nixos-config"
      touch "$HOME/.local/state/nixos-config/android-stores-1"
      notify-send -a Android "F-Droid und Aurora Store sind da" "Beide geprüft (echter Hersteller-Schlüssel). Sie stehen im Android-Menü." || true
    '';
  };

  # ── Deine Android-Apps nach einer Neuinstallation zurückholen ──
  # Liste: androidWiederherstellen in persoenlich.nix (privat, nie auf GitHub).
  # Android-Apps lassen sich nicht ganz ohne Klick installieren (Android fragt bei
  # jeder App). Darum öffnet android-restore jede fehlende App nacheinander im
  # richtigen Store, du klickst nur "Installieren".
  androidRestore = pkgs.writeShellApplication {
    name = "android-restore";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux libnotify waydroid androidStores ];
    text = gemeinsam + ''
      liste=(${lib.concatMapStringsSep " " (a: lib.escapeShellArg "${a.paket}|${a.name or a.paket}|${a.quelle or "play"}") (e.androidWiederherstellen or [ ])})
      if (( ''${#liste[@]} == 0 )); then
        echo "Keine Apps in androidWiederherstellen (persoenlich.nix) eingetragen."
        exit 0
      fi
      android_starten || { rot "Android startet nicht."; exit 1; }
      [[ -e "$HOME/.local/state/nixos-config/android-stores-1" ]] || android-stores || true
      installiert() { waydroid app list 2>/dev/null | grep -qxF "packageName: $1"; }
      fehlt=0
      for eintrag in "''${liste[@]}"; do
        IFS='|' read -r app name quelle <<<"$eintrag"
        if installiert "$app"; then gruen "$name: schon da"; continue; fi
        fehlt=1
        case "$quelle" in
          fdroid) adresse="https://f-droid.org/packages/$app/" ; wo="F-Droid" ;;
          aurora) adresse="market://details?id=$app" ; wo="Aurora Store (bei der Frage Aurora wählen)" ;;
          *)      adresse="https://play.google.com/store/apps/details?id=$app" ; wo="Play Store" ;;
        esac
        info "$name: öffnet sich in $wo. Dort \"Installieren\" klicken."
        waydroid app intent android.intent.action.VIEW "$adresse" >>"$PROTOKOLL" 2>&1 || true
        weiter "Weiter zur nächsten App:"
      done
      (( fehlt )) || gruen "Alle deine Android-Apps sind da."
    '';
  };
  restoreEintrag = pkgs.makeDesktopItem {
    name = "android-restore";
    desktopName = "Android-Apps zurückholen";
    genericName = "Nach Neuinstallation: deine Android-Apps wieder installieren";
    exec = "konsole --hold -e android-restore";
    icon = "nixos-android-robot";
    categories = [ "System" ];
  };

  eintrag = pkgs.makeDesktopItem {
    name = "kindle-app";
    desktopName = "Kindle (mit PDFs)";
    genericName = "Bücher und eigene Dokumente lesen";
    exec = "kindle";
    icon = "kindle-app";
    startupWMClass = "waydroid.${paket}"; # Fenster gehört zum Dock-Symbol
    categories = [ "Office" "Viewer" ];
    keywords = [ "kindle" "amazon" "ebook" "pdf" "buch" ];
  };

  usbEintrag = pkgs.makeDesktopItem {
    name = "kindle-usb";
    desktopName = "Kindle-PDFs per USB holen";
    exec = "konsole --hold -e kindle-usb";
    icon = "drive-removable-media-usb";
    categories = [ "Office" ];
  };
in
lib.mkIf e.kindleApp {
  virtualisation.waydroid.enable = true;
  # Für Meta+Strg+V: Tastendrücke wie die echte Tastatur (auch vom Übersetzer genutzt)
  programs.ydotool.enable = true;
  users.users.${e.benutzername}.extraGroups = [ "ydotool" ];
  environment.systemPackages = [ start setup usb eintrag usbEintrag waydroidScript pkgs.wl-clipboard
    androidFix androidPaste androidInstall apkEintrag pkgs.android-tools clipboardPush androidStart androidAppsListe androidRestore restoreEintrag ]
    ++ lib.optional (e.androidStores or true) androidStores
    ++ lib.optionals (e.androidMenue or true) [ androidAppsEintrag androidAppsSymbol ]
    ++ androidEintraege ++ androidBefehle ++ [ androidSymbole ];
  xdg.mime.defaultApplications."application/vnd.android.package-archive" = "android-install.desktop";

  # Jede neue PC-Zwischenablage (z.B. Passwort aus Bitwarden) sofort nach Android
  systemd.user.services.android-zwischenablage = {
    description = "Zwischenablage PC nach Android (Strg+V in Android-Apps)";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste --type text --watch ${clipboardPush}/bin/android-clipboard-push";
      Restart = "always";
      RestartSec = 5;
      Nice = 10;
    };
  };

  # Android bremsen (siehe oben)
  systemd.services.android-bremse = {
    description = "Android (Waydroid) bekommt wenig Rechenleistung";
    serviceConfig = { Type = "oneshot"; ExecStart = bremse; };
  };
  systemd.timers.android-bremse = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnBootSec = "1min"; OnUnitActiveSec = "30s"; AccuracySec = "5s"; };
  };
  # Der Waydroid-Dienst selbst mit niedriger Priorität
  systemd.services.waydroid-container.serviceConfig = { Nice = 10; CPUWeight = 20; IOWeight = 20; };

  # Android nach 10 Minuten ohne Android-App ganz beenden (Prüfung jede Minute)
  systemd.user.services.android-schlafen = {
    description = "Android beenden, wenn länger keine Android-App offen ist";
    serviceConfig = { Type = "oneshot"; ExecStart = "${schlafen}/bin/android-schlafen"; };
  };
  systemd.user.timers.android-schlafen = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnActiveSec = "1min"; OnUnitActiveSec = "1min"; AccuracySec = "10s"; };
  };
}
