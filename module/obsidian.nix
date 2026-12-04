# ──────────────────────────────────────────────────────────────────────
# Obsidian mit deinem Tresor "Obsidian" in Dokumente.
# Darin: Claude-Gedächtnis, Claude-Chats, Claude-Projekte.
#   claude-export-uebernehmen            → nimmt die neueste ZIP aus Downloads
#   claude-export-uebernehmen DATEI.zip  → nimmt genau diese ZIP
# Claude im Terminal liest den Tresor:  claude-gedaechtnis
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  umwandeln = pkgs.writers.writePython3Bin "claude-export-umwandeln" { flakeIgnore = [ "E501" ]; }
    (builtins.readFile ../werkzeuge/claude-export.py);

  tresorFinden = ''
    dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
    [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
    tresor="$dok/Obsidian"
  '';

  # Anleitung für Claude im Tresor (nur anlegen, wenn sie fehlt)
  claudeMd = pkgs.writeText "CLAUDE.md" ''
    # Mein Gedächtnis-Tresor (Obsidian)

    - `Claude-Gedächtnis/`: feste Fakten und Entscheidungen aus den Projekten. Zuerst lesen.
    - `Claude-Projekte/`: Projekte mit Anweisungen und Dateien.
    - `Claude-Chats/`: alte Chats, eine Notiz pro Chat (Dateiname beginnt mit dem Datum).
    - Alles andere sind meine eigenen Notizen.

    Antworte auf Deutsch. Entscheidungen aus Claude-Gedächtnis nicht neu aufrollen.
    Neue wichtige Fakten darfst du als Notiz in Claude-Gedächtnis ergänzen.
  '';

  uebernehmen = pkgs.writeShellApplication {
    name = "claude-export-uebernehmen";
    runtimeInputs = with pkgs; [ coreutils findutils xdg-user-dirs umwandeln ];
    text = ''
      ${tresorFinden}
      datei="''${1:-}"
      if [ -z "$datei" ]; then
        dl="$(xdg-user-dir DOWNLOAD 2>/dev/null || true)"
        [ -n "$dl" ] && [ "$dl" != "$HOME" ] || dl="$HOME/Downloads"
        datei="$(find "$dl" -maxdepth 1 -iname '*.zip' ! -name 'nixos-config.zip' -printf '%T@ %p\n' | sort -rn | head -1 | cut -d' ' -f2-)"
      fi
      if [ -z "$datei" ] || [ ! -f "$datei" ]; then
        echo "Keine ZIP gefunden. Lade den Claude-Export in Downloads und versuche es nochmal."
        exit 1
      fi
      echo "Nehme: $datei"
      mkdir -p "$tresor"
      claude-export-umwandeln "$datei" "$tresor"
    '';
  };

  gedaechtnis = pkgs.writeShellApplication {
    name = "claude-gedaechtnis";
    runtimeInputs = with pkgs; [ coreutils xdg-user-dirs ];
    text = ''
      ${tresorFinden}
      mkdir -p "$tresor"
      cd "$tresor"
      exec claude "$@"
    '';
  };
in
lib.mkIf (e.obsidian or true) {
  environment.systemPackages = [ pkgs.obsidian uebernehmen gedaechtnis ];

  # Tresor anlegen und in Obsidian eintragen (nur einmal, nichts wird überschrieben)
  systemd.user.services.obsidian-tresor = {
    description = "Obsidian-Tresor anlegen";
    wantedBy = [ "default.target" ];
    serviceConfig.Type = "oneshot";
    path = with pkgs; [ coreutils xdg-user-dirs ];
    script = ''
      ${tresorFinden}
      mkdir -p "$tresor/Claude-Gedächtnis" "$tresor/Claude-Chats" "$tresor/Claude-Projekte"
      [ -e "$tresor/CLAUDE.md" ] || install -m 644 ${claudeMd} "$tresor/CLAUDE.md"
      konf="$HOME/.config/obsidian/obsidian.json"
      if [ ! -e "$konf" ]; then
        mkdir -p "$(dirname "$konf")"
        printf '{"vaults":{"a1b2c3d4e5f60718":{"path":"%s","ts":%s000,"open":true}}}\n' "$tresor" "$(date +%s)" > "$konf"
      fi
    '';
  };
}
