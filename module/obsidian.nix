# ──────────────────────────────────────────────────────────────────────
# Alles von Claude an EINEM Ort: Dokumente/Claude
#   Chats/        alte Chats (eine Notiz pro Chat)
#   Projekte/     Projekte mit Anweisungen und Dateien
#   Gedächtnis/   feste Fakten und Entscheidungen
#   Artefakte/    Dokumente, Seiten, Bilder, die Claude für dich gemacht hat
#   Exporte/      die Original-ZIPs der Claude-Datenexporte
#   Mini-Programme → Verknüpfung zu Dokumente/Mini-Programme (pc-customize)
# Obsidian: Tresor Dokumente/Obsidian, darin "Claude" = Verknüpfung auf diesen Ordner.
#   claude-export-import            → nimmt die neueste ZIP aus Downloads
#   claude-export-import DATEI.zip  → nimmt genau diese ZIP
# Claude im Terminal liest den Ordner:  claude-memory
# Alles bleibt privat auf deinem PC (nichts davon geht auf GitHub).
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
    zentral="$dok/Claude"
    : "$tresor" "$zentral"
  '';

  # Anleitung für Claude im Tresor (nur anlegen, wenn sie fehlt)
  claudeMd = pkgs.writeText "CLAUDE.md" ''
    # Mein Claude-Ordner

    - `Gedächtnis/`: feste Fakten und Entscheidungen aus den Projekten. Zuerst lesen.
    - `Projekte/`: Projekte mit Anweisungen und Dateien.
    - `Chats/`: alte Chats, eine Notiz pro Chat (Dateiname beginnt mit dem Datum).
    - `Artefakte/`: Dokumente, Seiten und Bilder, die Claude gemacht hat.
    - `Exporte/`: Original-ZIPs der Claude-Datenexporte (nicht ändern).
    - `Mini-Programme/`: meine kleinen Skripte.

    Antworte auf Deutsch. Entscheidungen aus Gedächtnis nicht neu aufrollen.
    Neue wichtige Fakten darfst du als Notiz in Gedächtnis ergänzen.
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
      mkdir -p "$zentral/Exporte"
      cp -n "$datei" "$zentral/Exporte/" || true
      claude-export-umwandeln "$datei" "$zentral"
    '';
  };

  gedaechtnis = pkgs.writeShellApplication {
    name = "claude-memory";
    runtimeInputs = with pkgs; [ coreutils xdg-user-dirs ];
    text = ''
      ${tresorFinden}
      mkdir -p "$zentral"
      cd "$zentral"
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
    path = with pkgs; [ coreutils findutils gnugrep xdg-user-dirs ];
    script = ''
      ${tresorFinden}
      # Zentraler Claude-Ordner (nur anlegen, nie etwas überschreiben)
      for n in Chats Projekte Gedächtnis Artefakte Exporte; do mkdir -p "$zentral/$n"; done
      [ -e "$zentral/CLAUDE.md" ] || install -m 644 ${claudeMd} "$zentral/CLAUDE.md"
      mkdir -p "$dok/Mini-Programme"
      [ -e "$zentral/Mini-Programme" ] || ln -s ../Mini-Programme "$zentral/Mini-Programme"
      # Früher lagen Chats/Projekte/Gedächtnis im Obsidian-Tresor → einmal herüberholen
      # (vorhandene Dateien werden nie überschrieben), leere alte Ordner entfernen
      mkdir -p "$tresor"
      for n in Chats Projekte Gedächtnis; do
        alt="$tresor/Claude-$n"
        [ -d "$alt" ] && [ ! -L "$alt" ] || continue
        find "$alt" -mindepth 1 -maxdepth 1 -exec mv -n -t "$zentral/$n" {} + 2>/dev/null || true
        rmdir "$alt" 2>/dev/null || true
      done
      # In Obsidian sichtbar: Tresor/Claude zeigt auf Dokumente/Claude
      [ -e "$tresor/Claude" ] || ln -s ../Claude "$tresor/Claude"
      # alte Anleitung im Tresor nur entfernen, wenn sie unverändert von uns ist
      if [ -f "$tresor/CLAUDE.md" ] && grep -q '^# Mein Gedächtnis-Tresor (Obsidian)$' "$tresor/CLAUDE.md" \
         && [ "$(wc -l < "$tresor/CLAUDE.md")" -le 12 ]; then
        mv -f "$tresor/CLAUDE.md" "$tresor/CLAUDE.md.alt"
      fi
      konf="$HOME/.config/obsidian/obsidian.json"
      if [ ! -e "$konf" ]; then
        mkdir -p "$(dirname "$konf")"
        printf '{"vaults":{"a1b2c3d4e5f60718":{"path":"%s","ts":%s000,"open":true}}}\n' "$tresor" "$(date +%s)" > "$konf"
      fi
    '';
  };
}
