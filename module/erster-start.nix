# ──────────────────────────────────────────────────────────────────────
# Erster Start: Programme vorab einstellen, damit du sie nicht einzeln
# durchklicken musst.
#  • Thunderbird: Deutsch, ohne Telemetrie, ohne Startseite
#  • VSCodium / Cursor: Telemetrie aus, Schrift, automatisch speichern
#  • Ghostty (Terminal): Schrift, Abstand, Kopieren beim Markieren
#  • Claude-App: wird beim ersten Anmelden automatisch installiert
#  • „Erste Schritte“: Checkliste mit den Klicks, die sich NICHT
#    vermeiden lassen (Anmeldungen). Öffnet sich beim ersten Anmelden.
#  • Meldung, sobald alle Programme (Flatpaks) fertig installiert sind
# Vorlagen werden NUR angelegt, wenn die Datei noch fehlt. Deine
# eigenen Änderungen werden nie überschrieben.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ config, pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  claude = import ../pakete/claude-desktop.nix { inherit pkgs; };
  marker = "$HOME/.local/state/nixos-config";

  editorEinstellungen = builtins.toJSON {
    "telemetry.telemetryLevel" = "off";
    "redhat.telemetry.enabled" = false;
    "update.mode" = "none"; # Updates kommen mit system-update
    "editor.fontFamily" = "'JetBrains Mono', monospace";
    "editor.fontSize" = 14;
    "editor.fontLigatures" = true;
    "editor.formatOnSave" = true;
    "editor.minimap.enabled" = false;
    "files.autoSave" = "afterDelay";
    "workbench.startupEditor" = "none";
    "window.autoDetectColorScheme" = true; # hell/dunkel wie der Desktop
    "git.autofetch" = true;
  };

  ghosttyEinstellungen = ''
    # Vorlage aus der NixOS-Konfiguration. Du darfst alles ändern.
    font-family = JetBrains Mono
    font-size = 12
    window-padding-x = 8
    window-padding-y = 8
    copy-on-select = clipboard
    window-save-state = always
  '';

  # Legt eine Datei nur an, wenn sie fehlt.
  vorlage = ziel: inhalt: ''
    if [[ ! -e "${ziel}" ]]; then
      mkdir -p "$(dirname "${ziel}")"
      cat > "${ziel}" <<'VORLAGE_ENDE'
    ${inhalt}
    VORLAGE_ENDE
      echo "angelegt: ${ziel}"
    fi
  '';

  vorlagenAnlegen = pkgs.writeShellApplication {
    name = "vorlagen-anlegen";
    runtimeInputs = [ pkgs.coreutils ];
    text =
      lib.optionalString e.vscodium (vorlage "$HOME/.config/VSCodium/User/settings.json" editorEinstellungen)
      + lib.optionalString e.cursor (vorlage "$HOME/.config/Cursor/User/settings.json" editorEinstellungen)
      + lib.optionalString e.terminalWerkzeuge (vorlage "$HOME/.config/ghostty/config" ghosttyEinstellungen)
      + "true\n";
  };

  # Die Checkliste als schöne Webseite (mit Haken zum Abhaken)
  ersteSchritteSeite = pkgs.runCommand "erste-schritte.html" { nativeBuildInputs = [ pkgs.cmark-gfm ]; } ''
    {
      echo '<!doctype html><html lang="${if lib.hasPrefix "de" (e.sprache or "de") then "de" else "en"}"><head><meta charset="utf-8"><title>Erste Schritte</title>'
      echo '<style>body{font:17px/1.6 system-ui,sans-serif;max-width:46em;margin:2em auto;padding:0 1em}'
      echo '@media(prefers-color-scheme:dark){body{background:#1e1e2e;color:#e0e0e0}a{color:#8ab4f8}}'
      echo 'li{margin:.3em 0}input{transform:scale(1.3);margin-right:.5em}code{background:#8882;padding:0 .3em}</style></head><body>'
      cmark-gfm --unsafe -e table -e tasklist -e autolink ${if lib.hasPrefix "de" (e.sprache or "de") then ../anleitung/13-erste-schritte.md else ../anleitung/13-first-steps.md} \
        | sed 's/ disabled="" / /g'
      echo '</body></html>'
    } > $out
  '';

  ersteSchritte = pkgs.writeShellApplication {
    name = "erste-schritte";
    runtimeInputs = [ pkgs.xdg-utils pkgs.coreutils ];
    text = ''
      # Kopie im Benutzerordner, damit die Haken im Browser gespeichert bleiben
      mkdir -p "${marker}"
      install -m 644 ${ersteSchritteSeite} "${marker}/erste-schritte.html"
      xdg-open "${marker}/erste-schritte.html"
    '';
  };

  # Meldet sich einmal, sobald alle Flatpak-Programme installiert sind.
  programmeFertig = pkgs.writeShellApplication {
    name = "programme-fertig-melden";
    runtimeInputs = with pkgs; [ coreutils systemd libnotify ];
    text = ''
      [[ -f "${marker}/programme-fertig" ]] && exit 0
      for _ in $(seq 1 240); do # höchstens 2 Stunden warten
        zustand="$(systemctl show -p ActiveState --value flatpak-managed-install.service)"
        ergebnis="$(systemctl show -p Result --value flatpak-managed-install.service)"
        if [[ "$zustand" != "activating" && "$zustand" != "reloading" ]]; then
          mkdir -p "${marker}"
          if [[ "$ergebnis" == "success" ]]; then
            notify-send -i emblem-default "Alle Programme sind installiert" \
              "Stufe 2 ist komplett. Alles ist bereit."
            touch "${marker}/programme-fertig"
          else
            notify-send -u critical -i dialog-warning "Einige Programme fehlen noch" \
              "Kein Internet? Beim nächsten Neustart wird es erneut versucht."
          fi
          exit 0
        fi
        sleep 30
      done
    '';
  };
in
{
  # ─── Thunderbird: fertig eingestellt ───
  programs.thunderbird = lib.mkIf e.thunderbird {
    enable = true;
    languagePacks = [ "de" "en-US" ];
    policies = {
      DisableTelemetry = true;
      DisableAppUpdate = true; # Updates kommen mit system-update
      # Mail-Passwörter merken: liegen im Thunderbird-Profil
      # ~/.thunderbird auf der verschlüsselten Platte, nie im Repo/auf GitHub
      OfferToSaveLogins = true;
      PasswordManagerEnabled = true;
      RequestedLocales = [ "de" ]; # Oberfläche auf Deutsch (Sprachpaket ist dabei)
    };
    preferencesStatus = "default"; # nur Startwerte, du kannst alles ändern
    preferences = {
      "mailnews.start_page.enabled" = false; # keine Werbe-Startseite
      "mail.shell.checkDefaultClient" = false;
      "privacy.donottrackheader.enabled" = true;
      "mailnews.message_display.disable_remote_image" = true; # keine Zählpixel
      "mail.collect_email_address_outgoing" = false;
      "intl.locale.requested" = "de";
      "signon.rememberSignons" = true; # Passwort beim ersten Abruf merken
    };
  };

  environment.systemPackages = [
    ersteSchritte
    (pkgs.makeDesktopItem {
      name = "erste-schritte";
      desktopName = "Erste Schritte";
      comment = "Checkliste: was du nach der Installation einmal anklicken musst";
      exec = "erste-schritte";
      icon = "help-about";
      categories = [ "System" ];
    })
  ];

  # ─── Beim Anmelden: Vorlagen anlegen (nur wenn sie fehlen) ───
  systemd.user.services.vorlagen-anlegen = {
    description = "Programm-Einstellungen vorab anlegen";
    wantedBy = [ "default.target" ];
    serviceConfig = { Type = "oneshot"; ExecStart = "${vorlagenAnlegen}/bin/vorlagen-anlegen"; };
  };

  # ─── Beim ERSTEN Anmelden: Checkliste öffnen ───
  systemd.user.services.erste-schritte = {
    description = "Erste Schritte einmal anzeigen";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "!%h/.local/state/nixos-config/erste-schritte.html";
    serviceConfig = { Type = "oneshot"; ExecStartPre = "${pkgs.coreutils}/bin/sleep 15"; ExecStart = "${ersteSchritte}/bin/erste-schritte"; };
  };

  # ─── Claude-App beim ersten Anmelden installieren, falls noch nicht da ───
  systemd.user.services.claude-desktop-erstinstallation = lib.mkIf e.claudeDesktop {
    description = "Claude Desktop beim ersten Anmelden installieren";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "!%h/.local/share/claude-desktop/VERSION";
    path = [ pkgs.libnotify ];
    script = ''
      ${claude.installieren}/bin/claude-desktop-install
      notify-send -i claude-desktop "Claude ist installiert" "Start über das Startmenü: Claude"
    '';
    serviceConfig = { Type = "oneshot"; Restart = "on-failure"; RestartSec = 60; };
    startLimitBurst = 10; # bei schlechtem Internet bis zu 10 Versuche
  };

  # ─── Meldung, wenn alle Programme installiert sind ───
  systemd.user.services.programme-fertig-melden = lib.mkIf (config.services.flatpak.packages != [ ]) {
    description = "Melden, wenn alle Programme installiert sind";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "!%h/.local/state/nixos-config/programme-fertig";
    serviceConfig = { Type = "oneshot"; ExecStart = "${programmeFertig}/bin/programme-fertig-melden"; TimeoutStartSec = "2h 10min"; };
  };
}
