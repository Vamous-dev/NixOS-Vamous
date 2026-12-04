# ──────────────────────────────────────────────────────────────────────
# Notizen im Terminal (Editor "micro", Tasten wie in VS Code) und
# Terminal im Dock mit zwei Reitern: links normal, rechts Claude.
#   notiz            → öffnet ~/Notizen/Notizen.md
#   notiz trading    → öffnet ~/Notizen/trading.md
# Tasten in micro: Strg+S speichern, Strg+Q schließen, Strg+Z rückgängig,
#   Strg+C/Strg+V kopieren/einfügen, Strg+F suchen. Maus geht auch.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";

  microEinstellungen = builtins.toJSON {
    mouse = true;
    clipboard = "external"; # gleiche Zwischenablage wie alle Programme
    softwrap = true; # lange Zeilen umbrechen
    wordwrap = true;
    autosave = 10; # alle 10 Sekunden automatisch speichern
    savecursor = true;
    saveundo = true; # Rückgängig geht auch nach dem Schließen noch
    colorscheme = "monokai";
    statusformatr = "Strg+S speichern | Strg+Q schließen | Strg+E Befehl";
  };

  notiz = pkgs.writeShellApplication {
    name = "notiz";
    runtimeInputs = with pkgs; [ micro coreutils ];
    text = ''
      mkdir -p "$HOME/Notizen"
      name="''${1:-Notizen}"
      name="''${name%.md}"
      exec micro "$HOME/Notizen/$name.md"
    '';
  };

  # Konsole mit zwei Reitern: links die normale Eingabe, rechts Claude
  reiter = pkgs.writeText "terminal-reiter" (''
    title: Terminal;; workdir: ~;; command: bash -l
  '' + lib.optionalString e.claudeCode ''
    title: Claude;; workdir: ~;; command: bash -lc "claude; exec bash -l"
  '');
  terminalStarten = pkgs.writeShellApplication {
    name = "terminal-mit-claude";
    runtimeInputs = [ pkgs.kdePackages.konsole ];
    text = ''exec konsole --tabs-from-file ${reiter}'';
  };
in
{
  environment.systemPackages = [ pkgs.micro pkgs.wl-clipboard notiz ]
    ++ lib.optionals kde [
      terminalStarten
      (pkgs.makeDesktopItem {
        name = "terminal-claude";
        desktopName = "Terminal + Claude";
        comment = "Terminal mit zwei Reitern: normal und Claude";
        exec = "terminal-mit-claude";
        icon = "utilities-terminal";
        categories = [ "System" "TerminalEmulator" ];
        startupWMClass = "konsole";
      })
    ];

  # micro auch für git & Co. als Standard-Editor (statt nano/vim)
  environment.variables.EDITOR = "micro";
  environment.variables.VISUAL = "micro";

  # Einstellungen für micro einmalig anlegen (deine Änderungen bleiben)
  systemd.user.services.micro-vorlage = {
    description = "micro: Einstellungen wie in VS Code";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "micro-vorlage" ''
        ziel="$HOME/.config/micro/settings.json"
        [ -e "$ziel" ] && exit 0
        mkdir -p "$(dirname "$ziel")"
        cat > "$ziel" <<'ENDE'
        ${microEinstellungen}
        ENDE
      '';
    };
  };
}
