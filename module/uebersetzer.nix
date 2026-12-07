# ──────────────────────────────────────────────────────────────────────
# Mini-Übersetzer: Crow Translate, Symbol unten rechts im Systembereich.
# Meta+Y: markierten Text übersetzen (Fenster oben rechts, auch kopiert).
# Meta+Shift+Y: Deutsch im Chat-Feld tippen → wird durch Englisch ersetzt.
# Geht nichts mehr ("rate limited"): translator-repair (läuft auch stündlich).
# Foliate: E-Book-Leser mit Übersetzen beim Markieren.
# Klick aufs Symbol → Text rein → Übersetzung kopieren.
# Deutsch wird automatisch zu Englisch, Englisch zu Deutsch.
# Anleitung: anleitung/08-programme.md ("Übersetzer")
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  autostart = pkgs.writeTextDir "etc/xdg/autostart/crow-translate.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Crow Translate
    Exec=${pkgs.crow-translate}/bin/crow
    Icon=org.kde.CrowTranslate
    X-KDE-autostart-phase=2
  '';

  # Crow übersetzt über öffentliche Mozhi-Server. Ist einer überlastet
  # ("instance has been rate limited"), sucht translator-repair einen, der geht.
  # Reihenfolge der Dienste: DeepL, dann Google, dann Bing.
  # Crow steht danach immer auf Deutsch → Englisch (DeepL braucht eine feste
  # Ausgangssprache, "Automatisch" geht dort nicht).
  # Läuft automatisch beim Login und jede Stunde.
  mozhiServer = [
    "https://mozhi.aryak.me" "https://mozhi.adminforge.de" "https://translate.nerdvpn.de"
    "https://mozhi.ducks.party" "https://mozhi.canine.tools" "https://mozhi.gitro.xyz"
    "https://nyc1.mz.ggtyler.dev" "https://mozhi.frontendfriendly.xyz" "https://mozhi.pussthecat.org"
    "https://translate.privacyredirect.com" "https://mo.zorby.top" "https://translate.bus-hit.me"
    "https://translate.projectsegfau.lt"
  ];
  # Gewählter Server + Dienst, damit Meta+Y und Meta+Shift+Y denselben nehmen
  stand = "$HOME/.local/state/nixos-config/uebersetzer";

  reparieren = pkgs.writeShellApplication {
    name = "translator-repair";
    runtimeInputs = with pkgs; [ curl gnugrep gnused gawk procps libnotify coreutils util-linux crow-translate ];
    text = ''
      ziel="$HOME/.config/crow-translate/crow-translate.conf"
      stand="${stand}"
      mkdir -p "$(dirname "$ziel")" "$(dirname "$stand")"; touch "$ziel"
      leise=0; [ "''${1:-}" = "--quiet" ] && leise=1
      meldung() { [ "$leise" = 1 ] || notify-send -a Übersetzer -i org.kde.CrowTranslate "$1" "''${2:-}" 2>/dev/null || true; echo "$1 ''${2:-}"; }

      # lies <Abschnitt> <Schlüssel>
      lies() { awk -v a="[$1]" -v k="$2" '/^\[/{t=($0==a)} t&&index($0,k"=")==1{print substr($0,length(k)+2); exit}' "$ziel"; }
      # setze <Abschnitt> <Schlüssel> <Wert>; merkt sich, ob sich etwas geändert hat
      geaendert=0
      setze() {
        [ "$(lies "$1" "$2")" = "$3" ] && return 0
        geaendert=1
        awk -v a="[$1]" -v k="$2" -v w="$3" '
          /^\[/ { if (t && !f) { print k"="w; f=1 } t=($0==a) }
          t && index($0,k"=")==1 { if (!f) print k"="w; f=1; next }
          { print }
          END { if (!f) { if (!t) print "\n"a; print k"="w } }' "$ziel" > "$ziel.neu"
        mv "$ziel.neu" "$ziel"
      }

      # geht <server> <dienst>: echte Mini-Übersetzung Deutsch → Englisch
      geht() { curl -fsS -m 8 "$1/api/translate?engine=$2&from=de&to=en&text=Guten%20Morgen" 2>/dev/null | grep -q '"translated-text":"[^"]'; }

      aktuell="$(lies Translation Instance)"
      neu=""; dienst=""
      for d in deepl google duckduckgo; do
        for s in "$aktuell" ${lib.escapeShellArgs mozhiServer}; do
          [ -n "$s" ] || continue
          if geht "$s" "$d"; then neu="$s"; dienst="$d"; break 2; fi
        done
      done
      if [ -z "$neu" ]; then
        meldung "Übersetzer: kein Server erreichbar" "Internet prüfen. Später nochmal: translator-repair"
        exit 1
      fi
      printf '%s %s\n' "$neu" "$dienst" > "$stand"

      case "$dienst" in deepl) nr=2 ;; google) nr=0 ;; *) nr=3 ;; esac
      einstellen() {
        setze Translation Instance "$neu"
        setze MainWindow CurrentEngine "$nr"
        # immer Deutsch → Englisch (erster Knopf links/rechts, -2 wäre "Automatisch")
        setze Buttons Source de
        setze Buttons CheckedSource 0
        setze Buttons Translation en
        setze Buttons CheckedTranslation 0
        # Symbol unten rechts in der Leiste immer an
        setze General TrayIconVisible true
      }
      einstellen

      # Crow neu starten, damit es das übernimmt (nur wenn es lief und sich was geändert hat)
      if [ "$geaendert" = 1 ] && pkill -x crow 2>/dev/null; then
        sleep 2
        # Crow schreibt beim Beenden evtl. alte Werte zurück → nochmal setzen
        einstellen
        setsid -f crow >/dev/null 2>&1 || true
      fi
      # Symbol fehlt, weil Crow nicht läuft → starten (nur in der Sitzung)
      if ! pgrep -x crow >/dev/null 2>&1 && [ -n "''${WAYLAND_DISPLAY:-}''${DISPLAY:-}" ]; then
        setsid -f crow >/dev/null 2>&1 || true
      fi
      case "$dienst" in deepl) name=DeepL ;; google) name=Google ;; *) name=Bing ;; esac
      meldung "Übersetzer bereit ($name)" "Server: $neu"
    '';
  };

  # Gemeinsame Übersetzungs-Funktion für die beiden Tasten
  uebersetzeSkript = ziel: ''
    zielsprache=${ziel}
    uebersetze() {
      read -r srv dienst < "${stand}" 2>/dev/null || { srv=""; dienst=google; }
      quelle=(); [ "$dienst" = deepl ] && [ "$zielsprache" = en ] && quelle=(-s de)
      [ "$dienst" = duckduckgo ] && dienst=bing
      [ "$dienst" = deepl ] && [ "$zielsprache" != en ] && dienst=google
      url=(); [ -n "$srv" ] && url=(-u "$srv")
      QT_QPA_PLATFORM=offscreen timeout 20 crow -b -t "$zielsprache" -e "$dienst" "''${quelle[@]}" "''${url[@]}" "$text" 2>/dev/null || true
    }
    kaputt() { [ -z "$1" ] || printf '%s' "$1" | grep -qi '^error\|instance error\|rate limited'; }
    ergebnis="$(uebersetze)"
    if kaputt "$ergebnis"; then
      # Server überlastet → anderen suchen und nochmal
      translator-repair --quiet >/dev/null 2>&1 || true
      ergebnis="$(uebersetze)"
    fi
  '';

  # Meta+Y: markiertes Wort/Satz ins Deutsche → kleines Fenster mit Übersetzung.
  # Funktioniert überall, wo man Text markieren kann (Okular-PDF, Brave, Foliate ...).
  markierung = pkgs.writeShellApplication {
    name = "translate-selection";
    runtimeInputs = with pkgs; [ wl-clipboard crow-translate libnotify coreutils gnugrep reparieren ];
    text = ''
      text="$(wl-paste --primary --no-newline 2>/dev/null || true)"
      [ -n "$text" ] || text="$(wl-paste --no-newline 2>/dev/null || true)"
      if [ -z "$text" ]; then
        notify-send -a Übersetzer "Nichts markiert" "Erst ein Wort oder einen Satz mit der Maus markieren."
        exit 0
      fi
      text="$(printf '%s' "$text" | head -c 2000)"
      ${uebersetzeSkript "de"}
      if kaputt "$ergebnis"; then
        notify-send -a Übersetzer "Keine Übersetzung" "Kein Übersetzungsdienst erreichbar (Internet?)."
        exit 0
      fi
      printf '%s' "$ergebnis" | wl-copy 2>/dev/null || true
      notify-send -a Übersetzer -i org.kde.CrowTranslate -t 15000 "$(printf '%s' "$text" | head -c 80)" "$ergebnis"
    '';
  };

  # Meta+Shift+Y: im Chat (WhatsApp, Telegram, Discord, Brave ...) Deutsch ins
  # Eingabefeld tippen, Taste drücken → der Text wird durch Englisch ersetzt.
  # Abschicken machst du selbst (Enter), damit du vorher lesen kannst.
  chat = pkgs.writeShellApplication {
    name = "translate-chat";
    runtimeInputs = with pkgs; [ wl-clipboard crow-translate libnotify coreutils gnugrep ydotool reparieren ];
    text = ''
      export YDOTOOL_SOCKET="''${YDOTOOL_SOCKET:-/run/ydotoold/socket}"
      # Tasten der Tastenkombination loslassen lassen (Meta, Shift)
      sleep 0.35
      ydotool key 125:0 126:0 42:0 54:0 29:0 97:0 >/dev/null 2>&1 || true
      alt="$(wl-paste --no-newline 2>/dev/null || true)"
      # alles im Eingabefeld markieren und kopieren (Strg+A, Strg+C)
      printf "" | wl-copy
      ydotool key 29:1 30:1 30:0 29:0 >/dev/null 2>&1
      sleep 0.1
      ydotool key 29:1 46:1 46:0 29:0 >/dev/null 2>&1
      sleep 0.3
      text="$(wl-paste --no-newline 2>/dev/null || true)"
      if [ -z "$text" ]; then
        notify-send -a Übersetzer "Nichts zu übersetzen" "Erst im Chat-Feld Deutsch tippen, dann Meta+Shift+Y."
        exit 0
      fi
      text="$(printf '%s' "$text" | head -c 4000)"
      ${uebersetzeSkript "en"}
      if kaputt "$ergebnis"; then
        notify-send -a Übersetzer "Keine Übersetzung" "Kein Übersetzungsdienst erreichbar. Dein Text bleibt stehen."
        [ -n "$alt" ] && printf '%s' "$alt" | wl-copy
        exit 0
      fi
      # Übersetzung einfügen (ersetzt den markierten deutschen Text)
      printf '%s' "$ergebnis" | wl-copy
      sleep 0.15
      ydotool key 29:1 47:1 47:0 29:0 >/dev/null 2>&1
      # alte Zwischenablage zurück
      sleep 0.5
      if [ -n "$alt" ]; then printf '%s' "$alt" | wl-copy; fi
    '';
  };
in
lib.mkIf (e.uebersetzer or true) {
  environment.systemPackages = [ pkgs.crow-translate autostart markierung chat reparieren pkgs.foliate ];

  # Für Meta+Shift+Y: Tastendrücke simulieren (Strg+A/C/V), geht unter Wayland
  programs.ydotool.enable = true;
  users.users.${e.benutzername}.extraGroups = [ "ydotool" ];

  # Übersetzungs-Server prüfen: 1 Minute nach dem Login, dann jede Stunde
  systemd.user.services.uebersetzer-server = {
    description = "Übersetzer: funktionierenden Server wählen";
    after = [ "uebersetzer-vorlage.service" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${reparieren}/bin/translator-repair --quiet"; };
  };
  systemd.user.timers.uebersetzer-server = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnActiveSec = "1min"; OnUnitActiveSec = "1h"; };
  };

  # E-Books (EPUB, MOBI) öffnen mit Foliate. Wort markieren → "Übersetzen".
  xdg.mime.defaultApplications = lib.genAttrs [
    "application/epub+zip" "application/x-mobipocket-ebook" "application/vnd.amazon.mobi8-ebook"
  ] (_: "com.github.johnfactotum.Foliate.desktop");

  # Einmalig: ohne Fenster starten, nur Symbol unten rechts (deine Änderungen bleiben)
  systemd.user.services.uebersetzer-vorlage = {
    description = "Übersetzer: Start nur als Symbol";
    wantedBy = [ "default.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ziel="$HOME/.config/crow-translate/crow-translate.conf"
      [ -e "$ziel" ] && exit 0
      mkdir -p "$(dirname "$ziel")"
      printf '[General]\nStartMinimized=true\nTrayIconVisible=true\n' > "$ziel"
    '';
  };

  # Vorlesen: Crow nimmt sonst "Piper" und zeigt bei jedem Start die Meldung
  # "Piper Voice Models Not Found". Stattdessen Mozhi (online, ohne Download).
  # Nur wenn du noch nichts gewählt hast. Deine Wahl in Crow bleibt erhalten.
  systemd.user.services.uebersetzer-vorlesen = {
    description = "Übersetzer: Vorlesen ohne Piper-Meldung";
    wantedBy = [ "default.target" ];
    after = [ "uebersetzer-vorlage.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ziel="$HOME/.config/crow-translate/crow-translate.conf"
      mkdir -p "$(dirname "$ziel")"
      touch "$ziel"
      if ! ${pkgs.gawk}/bin/awk '/^\[/{t=($0=="[TTS]")} t&&/^Backend=/{f=1} END{exit !f}' "$ziel"; then
        if ${pkgs.gnugrep}/bin/grep -qx '\[TTS\]' "$ziel"; then
          ${pkgs.gnused}/bin/sed -i 's/^\[TTS\]$/[TTS]\nBackend=1/' "$ziel"
        else
          printf '\n[TTS]\nBackend=1\n' >> "$ziel"
        fi
      fi
      # Piper ohne Stimmen = nur Fehlermeldung → auf Mozhi umstellen
      if [ ! -d "$HOME/.local/share/piper-voices" ]; then
        ${pkgs.gnused}/bin/sed -i '/^\[TTS\]$/,/^\[/ s/^Backend=3$/Backend=1/' "$ziel"
      fi
    '';
  };
}
