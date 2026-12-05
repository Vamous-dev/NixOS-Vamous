# ──────────────────────────────────────────────────────────────────────
# Mini-Übersetzer: Crow Translate, Symbol unten rechts im Systembereich.
# Meta+Y: markierten Text übersetzen (Fenster oben rechts, auch kopiert).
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

  # Markiertes Wort/Satz übersetzen: Taste drücken → kleines Fenster mit Übersetzung.
  # Funktioniert überall, wo man Text markieren kann (Okular-PDF, Brave, Foliate ...).
  markierung = pkgs.writeShellApplication {
    name = "markierung-uebersetzen";
    runtimeInputs = with pkgs; [ wl-clipboard crow-translate libnotify coreutils ];
    text = ''
      text="$(wl-paste --primary --no-newline 2>/dev/null || true)"
      [ -n "$text" ] || text="$(wl-paste --no-newline 2>/dev/null || true)"
      if [ -z "$text" ]; then
        notify-send -a Übersetzer "Nichts markiert" "Erst ein Wort oder einen Satz mit der Maus markieren."
        exit 0
      fi
      text="$(printf '%s' "$text" | head -c 2000)"
      ergebnis="$(QT_QPA_PLATFORM=offscreen timeout 20 crow -b -t de "$text" 2>/dev/null || true)"
      if [ -z "$ergebnis" ]; then
        notify-send -a Übersetzer "Keine Übersetzung" "Keine Antwort vom Übersetzungsdienst (Internet?)."
        exit 0
      fi
      printf '%s' "$ergebnis" | wl-copy 2>/dev/null || true
      notify-send -a Übersetzer -i org.kde.CrowTranslate -t 15000 "$(printf '%s' "$text" | head -c 80)" "$ergebnis"
    '';
  };
in
lib.mkIf (e.uebersetzer or true) {
  environment.systemPackages = [ pkgs.crow-translate autostart markierung pkgs.foliate ];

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
}
