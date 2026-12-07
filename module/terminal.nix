# ──────────────────────────────────────────────────────────────────────
# Terminal: Python, nützliche Werkzeuge, schöner Prompt.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: terminalWerkzeuge
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
in
lib.mkIf e.terminalWerkzeuge {
  environment.systemPackages = with pkgs; [
    # Python: "python3", "pip" (in einer venv) und "uv" (schneller Paketmanager)
    (python3.withPackages (ps: with ps; [ pip virtualenv requests ]))
    uv
    nodejs
    # Werkzeuge
    gh # GitHub im Terminal
    ripgrep # rg: Text in Dateien suchen
    fd # Dateien finden
    bat # Dateien mit Farben anzeigen
    eza # schöneres ls
    fzf # Suchen mit Strg+R
    zoxide # "z ordner" springt in oft benutzte Ordner
    tldr # Kurzhilfe: tldr tar
    jq # JSON lesen
    tree
    ghostty # schnelles, modernes Terminal
  ];

  programs.starship.enable = true; # schöner Prompt mit Git-Infos
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
  programs.fzf.keybindings = true;
  programs.zoxide.enable = true;

  # Kurze Befehle für den Alltag
  programs.bash.shellAliases = {
    ls = "eza --icons=auto";
    ll = "eza -l --icons=auto --git";
    cat = "bat --paging=never";
  };
}
