# ──────────────────────────────────────────────────────────────────────
# Mini-Übersetzer: Crow Translate, Symbol unten rechts im Systembereich.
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
in
lib.mkIf (e.uebersetzer or true) {
  environment.systemPackages = [ pkgs.crow-translate autostart ];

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
