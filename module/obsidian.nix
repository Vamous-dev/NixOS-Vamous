# ──────────────────────────────────────────────────────────────────────
# Obsidian mit deinem Tresor "Obsidian" in Dokumente = ALLES von Claude an einem Ort:
#   Claude-Gedächtnis/  feste Fakten und Entscheidungen
#   Claude-Chats/       alte Chats (eine Notiz pro Chat)
#   Claude-Projekte/    Projekte mit Anweisungen und Dateien
#   Claude-Artefakte/   Dokumente, Seiten, Bilder, die Claude gemacht hat
#   Claude-Exporte/     Original-ZIPs der Claude-Datenexporte
#   Mini-Programme      Verknüpfung zu Dokumente/Mini-Programme (pc-customize)
# Alles bleibt privat auf deinem PC (nichts davon geht auf GitHub).
#   claude-export-import            → nimmt die neueste ZIP aus Downloads
#   claude-export-import DATEI.zip  → nimmt genau diese ZIP
# Claude im Terminal liest den Tresor:  claude-memory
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
    - `Claude-Artefakte/`: Dokumente, Seiten und Bilder, die Claude gemacht hat.
    - `Claude-Exporte/`: Original-ZIPs der Claude-Datenexporte (nicht ändern).
    - `Mini-Programme/`: meine kleinen Skripte.
    - Alles andere sind meine eigenen Notizen.

    Antworte auf Deutsch. Entscheidungen aus Claude-Gedächtnis nicht neu aufrollen.
    Neue wichtige Fakten darfst du als Notiz in Claude-Gedächtnis ergänzen.
  '';

  uebernehmen = pkgs.writeShellApplication {
    name = "claude-export-import";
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
      mkdir -p "$tresor/Claude-Exporte"
      cp -n "$datei" "$tresor/Claude-Exporte/" || true
      claude-export-umwandeln "$datei" "$tresor"
    '';
  };

  gedaechtnis = pkgs.writeShellApplication {
    name = "claude-memory";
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
      # nur anlegen, nie etwas überschreiben
      for n in Gedächtnis Chats Projekte Artefakte Exporte; do mkdir -p "$tresor/Claude-$n"; done
      mkdir -p "$dok/Mini-Programme"
      [ -e "$tresor/Mini-Programme" ] || ln -s ../Mini-Programme "$tresor/Mini-Programme"
      [ -e "$tresor/CLAUDE.md" ] || install -m 644 ${claudeMd} "$tresor/CLAUDE.md"
      konf="$HOME/.config/obsidian/obsidian.json"
      if [ ! -e "$konf" ]; then
        mkdir -p "$(dirname "$konf")"
        printf '{"vaults":{"a1b2c3d4e5f60718":{"path":"%s","ts":%s000,"open":true}}}\n' "$tresor" "$(date +%s)" > "$konf"
      fi
    '';
  };
}
