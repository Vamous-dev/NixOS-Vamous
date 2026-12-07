# ──────────────────────────────────────────────────────────────────────
# Helfer: Sierra Chart mit Absturz-Neustart + tägliche Sicherung,
# Tastenkürzel, Notfall-Taste, Arbeitsflächen,
# Textbausteine, Fokus-Timer, Aufgaben, Netz-Test, WLAN ohne Energiesparen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";
  sierraOrdner = "%h/.local/share/wine-sierrachart/drive_c/SierraChart";

  # Notfall-Taste: alle Fenster außer Sierra Chart minimieren (KWin-Skript)
  nurSierraJs = pkgs.writeText "sierrachart-only.js" ''
    workspace.windowList().forEach(function (w) {
      if (w.normalWindow && w.resourceClass.toLowerCase().indexOf("sierrachart") < 0) {
        w.minimized = true;
      }
    });
  '';
  nurSierra = pkgs.writeShellApplication {
    name = "sierrachart-only";
    runtimeInputs = [ pkgs.kdePackages.qttools ];
    text = ''
      qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript sierrachart-only >/dev/null 2>&1 || true
      qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript ${nurSierraJs} sierrachart-only >/dev/null
      qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null
    '';
  };

  # Tastenkürzel als Startmenü-Einträge (KDE liest X-KDE-Shortcuts)
  kuerzelEintrag = t: pkgs.makeDesktopItem {
    name = "kuerzel-" + lib.toLower (lib.replaceStrings [ " " "+" ] [ "-" "-" ] t.taste);
    desktopName = t.name;
    exec = t.befehl;
    noDisplay = true;
    extraConfig."X-KDE-Shortcuts" = t.taste;
  };
  # "Meta+S" → "<Super>s" für GNOME
  gnomeTaste = taste:
    let teile = lib.splitString "+" taste;
        mod = m: { Meta = "<Super>"; Ctrl = "<Control>"; Alt = "<Alt>"; Shift = "<Shift>"; }.${m} or "";
        taste1 = lib.last teile;
        t = if taste1 == "Esc" then "Escape" else lib.toLower taste1;
    in lib.concatMapStrings mod (lib.init teile) + t;

  # Alt+S: Bildschirmfoto von einem Bereich (Bereich mit der Maus aufziehen)
  istFoto = t: t.befehl == "screenshot" || t.befehl == "bildschirmfoto";
  gnomeKuerzel = builtins.filter (t: !(istFoto t)) e.tastenkuerzel;
  fotoTasten = map (t: gnomeTaste t.taste) (builtins.filter istFoto e.tastenkuerzel);
  bildschirmfoto = pkgs.writeShellApplication {
    name = "screenshot";
    runtimeInputs = [ pkgs.libnotify ];
    text = ''
      case "''${XDG_CURRENT_DESKTOP:-}" in
        *KDE*) exec spectacle --region ;;
        *COSMIC*) exec cosmic-screenshot --interactive ;;
        *) notify-send "Bildschirmfoto" "Unter GNOME: Alt+S oder die Druck-Taste drücken." ;;
      esac
    '';
  };

  sicherung = pkgs.writeShellApplication {
    name = "sierrachart-backup";
    runtimeInputs = with pkgs; [ rsync coreutils libnotify util-linux ];
    text = ''
      quelle="$HOME/.local/share/wine-sierrachart/drive_c/SierraChart/"
      ziel=${lib.escapeShellArg e.sierraChartSicherung}
      basis="$(dirname "$ziel")"
      [[ -d "$quelle" ]] || exit 0
      if ! mountpoint -q "$basis" 2>/dev/null && [[ ! -d "$basis" ]]; then
        echo "Sicherungsplatte nicht angeschlossen – übersprungen."; exit 0
      fi
      mkdir -p "$ziel"
      rsync -a --delete "$quelle" "$ziel/aktuell/"
      notify-send -a "Sicherung" "Sierra Chart gesichert" "$ziel"
    '';
  };

  espansoVorlage = pkgs.writeText "trading.yml" ''
    # Textbausteine. Eigene einfach hier ergänzen.
    matches:
      - trigger: ";trade"
        replace: |
          Datum: {{datum}}
          Markt: ES
          Setup:
          Einstieg:        Stopp:        Ziel:
          Ergebnis (Ticks):
          Was lief gut:
          Was mache ich nächstes Mal besser:
        vars:
          - name: datum
            type: date
            params:
              format: "%d.%m.%Y %H:%M"
  '';
in
{
  # WLAN ohne Energiesparen (keine Aussetzer). Kabel hat sowieso Vorrang.
  networking.networkmanager.wifi.powersave = false;
  # Virtuelle Netzwerke (Kindle/Waydroid, Docker, VMs) nicht als "Kabelgebundene
  # Verbindung" behandeln, sonst kommt ständig "wurde deaktiviert". Echtes LAN bleibt.
  networking.networkmanager.unmanaged = [
    "interface-name:veth*" "interface-name:waydroid*" "interface-name:docker*"
    "interface-name:virbr*" "interface-name:vnet*" "interface-name:br-*"
  ];

  environment.systemPackages =
    lib.optional kde nurSierra
    ++ map kuerzelEintrag e.tastenkuerzel
    ++ [ bildschirmfoto ]
    ++ lib.optional (e.sierraChartSicherung != "") sicherung
    ++ lib.optionals e.fokusTimer [ pkgs.solanum ]
    ++ lib.optionals e.aufgaben [ pkgs.planify ]
    ++ lib.optionals e.netzTest (with pkgs; [ librespeed-cli gping mtr ])
    ++ lib.optionals gnome [ pkgs.ulauncher ];

  # Sierra Chart als Dienst: startet einmal nach dem Anmelden.
  # KEIN automatischer Neustart: unter Wine meldet Sierra Chart auch beim normalen
  # Schließen (oder nach sierrachart-stop) oft einen Fehlercode, dann ging es in einer
  # Schleife immer wieder auf. Bei einem Absturz meldet sich der PC-Wächter.
  systemd.user.services.sierrachart = lib.mkIf (e.sierraChart && lib.elem "sierrachart" e.autostart) {
    description = "Sierra Chart";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = sierraOrdner;
    serviceConfig = {
      ExecStart = "/run/current-system/sw/bin/sierrachart-start";
      Restart = "no";
    };
  };

  systemd.user.services.sierrachart-backup = lib.mkIf (e.sierraChartSicherung != "") {
    description = "Sierra Chart sichern";
    serviceConfig = { Type = "oneshot"; ExecStart = "${sicherung}/bin/sierrachart-backup"; };
  };
  systemd.user.timers.sierrachart-backup = lib.mkIf (e.sierraChartSicherung != "") {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "*-*-* 23:30"; Persistent = true; };
  };

  # Espanso: offizieller NixOS-Dienst (mit Tastatur-Zugriff unter Wayland).
  # Vorher einmalig Vorlage und deutsches Tastaturlayout anlegen
  # (sonst tippt Espanso unter Wayland y und z vertauscht).
  services.espanso = lib.mkIf e.textbausteine {
    enable = true;
    package = pkgs.espanso-wayland;
  };
  systemd.user.services.espanso.serviceConfig.ExecStartPre = lib.mkIf e.textbausteine (
    pkgs.writeShellScript "espanso-vorlage" ''
      mkdir -p "$HOME/.config/espanso/match" "$HOME/.config/espanso/config"
      [ -e "$HOME/.config/espanso/match/trading.yml" ] || cp ${espansoVorlage} "$HOME/.config/espanso/match/trading.yml"
      chmod u+w "$HOME/.config/espanso/match/trading.yml"
      [ -e "$HOME/.config/espanso/config/default.yml" ] || printf 'keyboard_layout:\n  layout: "${e.tastatur}"\n' >"$HOME/.config/espanso/config/default.yml"
      # Keine Meldung "Espanso is running!" bei jeder Anmeldung
      ${pkgs.gnugrep}/bin/grep -q '^show_notifications:' "$HOME/.config/espanso/config/default.yml" \
        || printf 'show_notifications: false\n' >>"$HOME/.config/espanso/config/default.yml"
    ''
  );

  # Arbeitsflächen
  environment.etc."xdg/kwinrc" = lib.mkIf kde {
    text = ''
      [Desktops]
      Number=${toString (builtins.length e.arbeitsflaechen)}
      Rows=1
    '' + lib.concatStrings (lib.imap1 (i: n: "Name_${toString i}=${n}\n") e.arbeitsflaechen);
  };
  programs.dconf.profiles.user.databases = lib.mkIf gnome [
    {
      settings = {
        "org/gnome/mutter".dynamic-workspaces = false;
        "org/gnome/desktop/wm/preferences" = {
          num-workspaces = lib.gvariant.mkInt32 (builtins.length e.arbeitsflaechen);
          workspace-names = e.arbeitsflaechen;
        };
        "org/gnome/settings-daemon/plugins/media-keys".custom-keybindings =
          lib.imap0 (i: _: "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/k${toString i}/") gnomeKuerzel;
        # GNOME hat ein eingebautes Bildschirmfoto-Werkzeug: es startet direkt mit Bereich-Auswahl
        "org/gnome/shell/keybindings".show-screenshot-ui = [ "Print" ] ++ fotoTasten;
      } // lib.listToAttrs (lib.imap0 (i: t: lib.nameValuePair
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/k${toString i}" {
          name = t.name; command = t.befehl; binding = gnomeTaste t.taste;
        }) gnomeKuerzel);
    }
  ];
}
