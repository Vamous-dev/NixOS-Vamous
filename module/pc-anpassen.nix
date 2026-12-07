# ──────────────────────────────────────────────────────────────────────
# "PC anpassen (Claude)": KI-Chat, der dir kleine Programme schreibt und
# deinen PC personalisiert. Symbol auf dem Schreibtisch, im Startmenü
# und Befehl `pc-customize` (alt: `pc-anpassen`).
#   Claude startet im Ordner Dokumente/Mini-Programme und darf ganz
#   Dokumente lesen (dort liegen deine eigenen Skripte, z. B. das
#   Sortier-Skript). Die Anleitung für Claude steht in
#   Dokumente/Mini-Programme/CLAUDE.md, die darfst du selbst ändern.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";

  anleitung = pkgs.writeText "CLAUDE.md" ''
    # Mini-Programme: mein PC, meine kleinen Helfer

    Ich bin kein Programmierer. Antworte auf Deutsch, kurz und einfach.
    Erkläre in einem Satz, was ein Skript macht, bevor du es anlegst.

    ## Wo was liegt
    - Dieser Ordner (`Dokumente/Mini-Programme`) ist für meine kleinen
      Programme und Skripte. Neue Skripte bitte hier anlegen.
    - Eigene Skripte von früher können auch woanders in `Dokumente`
      liegen, z. B. mein Skript, das Dateien in Dokumente einsortiert.
      Wenn ich etwas ändern will, such es zuerst dort.
    - Das System ist NixOS mit KDE Plasma. Die System-Konfiguration liegt
      in `~/nixos-config` und wird NICHT hier geändert: die pflege ich
      mit einem anderen Claude. Programme installieren geht deshalb nicht
      mit apt/dnf; sag mir, was in die Konfiguration müsste.

    ## Regeln
    - Lösche oder überschreibe nichts, ohne mich zu fragen.
    - Bevor du eine bestehende Datei änderst: lege eine Kopie mit
      `.vorher` am Ende an.
    - Keine Passwörter, Zugangsdaten oder persönlichen Daten in Skripte.
    - Skripte sind am liebsten Bash oder Python 3 (beides ist da).
    - Sag mir am Ende, wie ich das Skript starte (genauer Befehl).
  '';

  pcAnpassen = pkgs.writeShellApplication {
    name = "pc-customize";
    runtimeInputs = with pkgs; [ coreutils xdg-user-dirs ];
    text = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      ordner="$dok/Mini-Programme"
      mkdir -p "$ordner"
      [ -e "$ordner/CLAUDE.md" ] || install -m 644 ${anleitung} "$ordner/CLAUDE.md"
      cd "$ordner"
      echo "PC anpassen mit Claude: Ordner $ordner"
      echo "Sag einfach, was du willst, z. B. \"Ändere mein Sortier-Skript so, dass ...\""
      echo
      if command -v claude >/dev/null; then
        claude --add-dir "$dok" "$@" || true
      else
        echo "Claude ist nicht installiert (claudeCode = false in einstellungen.nix)."
      fi
      # Fenster offen lassen, damit du die Skripte gleich ausprobieren kannst
      if [ -t 0 ]; then exec bash -l; fi
    '';
  };

  # "claude" im Terminal (Wave, Konsole ...) sieht nur Dokumente und den
  # Sierra-Chart-Ordner, nie den ganzen PC. Wird claude woanders gestartet
  # (z. B. im Home-Ordner), wechselt es von selbst nach Dokumente.
  claudeEingeschraenkt = lib.hiPrio (pkgs.writeShellApplication {
    name = "claude";
    runtimeInputs = with pkgs; [ coreutils xdg-user-dirs ];
    text = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      mkdir -p "$dok"
      dok="$(realpath "$dok")"
      sierra="$HOME/.local/share/wine-sierrachart/drive_c/SierraChart"
      hier="$(realpath "$PWD")"
      erlaubt=0
      case "$hier/" in "$dok"/*) erlaubt=1 ;; esac
      if [ -d "$sierra" ]; then
        sierra="$(realpath "$sierra")"
        case "$hier/" in "$sierra"/*) erlaubt=1 ;; esac
      fi
      if [ "$erlaubt" = 0 ]; then
        echo "Claude darf nur in Dokumente (und im Sierra-Chart-Ordner) arbeiten."
        echo "Wechsle nach: $dok"
        cd "$dok"
      fi
      extra=(--add-dir "$dok")
      [ -d "$sierra" ] && extra+=(--add-dir "$sierra")
      exec ${pkgs.claude-code}/bin/claude "''${extra[@]}" "$@"
    '';
  });
in
lib.mkIf e.claudeCode {
  environment.systemPackages = [
    claudeEingeschraenkt
    pcAnpassen
    (pkgs.makeDesktopItem {
      name = "pc-customize";
      desktopName = "PC anpassen (Claude)";
      genericName = "KI-Chat für Mini-Programme";
      comment = "Claude schreibt dir kleine Programme und passt deinen PC an";
      exec = if kde then "konsole -e pc-customize" else "pc-customize";
      terminal = !kde;
      icon = "preferences-desktop-personal";
      categories = [ "Utility" ];
      keywords = [ "Claude" "KI" "AI" "Chat" "anpassen" "Skript" "Mini-Programme" ];
    })
  ];
}
