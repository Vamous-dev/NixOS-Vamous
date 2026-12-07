# ──────────────────────────────────────────────────────────────────────
# Proton-Apps schlank und getrennt von Brave (für das Proton-Menü und Startmenü):
#   Lumo          – echte Linux-App von Proton (Schalter lumoApp)
#   Mail          – offizielle Desktop-App, wenn protonMailApp = true,
#                   sonst das schlanke Proton-Fenster
#   Kalender, Drive, Docs, Sheets, Meet, Wallet – gibt es von Proton nur im Web.
#                   Sie öffnen sich im „Proton-Fenster“: ein kleines eigenes
#                   Fenster (WebKit, wie Safari) mit EIGENEM Profil. Kein Brave,
#                   kein Brave-Verlauf, ein Login für alle Proton-Apps.
# Befehl: proton-app mail|calendar|drive|docs|sheets|meet|lumo|wallet
# Inoffiziell, kein Produkt von Proton AG.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.protonMenue or true;
  lumo = pkgs.callPackage ../pakete/lumo { };

  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  protonFenster = pkgs.stdenv.mkDerivation {
    pname = "proton-fenster";
    version = "1";
    dontUnpack = true;
    nativeBuildInputs = with pkgs; [ wrapGAppsHook4 gobject-introspection ];
    buildInputs = with pkgs; [
      gtk4 webkitgtk_6_0 glib-networking libnotify
      # Ton/Video und Meet (WebRTC)
      gst_all_1.gstreamer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good
      gst_all_1.gst-plugins-bad gst_all_1.gst-libav
    ];
    installPhase = ''
      install -Dm755 ${../werkzeuge/proton-fenster.py} $out/bin/proton-fenster
      substituteInPlace $out/bin/proton-fenster --replace-fail "#!/usr/bin/env python3" "#!${python}/bin/python3"
    '';
    meta.mainProgram = "proton-fenster";
  };

  # Wählt pro App das Schlankste, was da ist
  protonApp = pkgs.writeShellApplication {
    name = "proton-app";
    runtimeInputs = [ protonFenster ];
    text = ''
      app="''${1:-mail}"
      case "$app" in
        lumo) if command -v lumo-desktop >/dev/null; then exec lumo-desktop; fi ;;
        mail) if command -v proton-mail >/dev/null; then exec proton-mail; fi ;;
      esac
      exec proton-fenster "$app"
    '';
  };

  # Eigene, schlichte Symbole (keine Proton-Logos): farbiges Feld mit Zeichen
  mailExtra = (e.protonMail or false) || (e.protonMailApp or false); # sonst doppelt im Startmenü (webapps.nix)
  apps = lib.optional (!mailExtra)
    { id = "mail";     name = "Proton Mail";     zeichen = "✉"; farbe = "#6D4AFF"; kat = "Network;Email;"; }
  ++ [
    { id = "calendar"; name = "Proton Calendar"; zeichen = "31"; farbe = "#5B7CFA"; kat = "Office;Calendar;"; }
    { id = "drive";    name = "Proton Drive";    zeichen = "▰"; farbe = "#C44DDB"; kat = "Network;FileTransfer;"; }
    { id = "docs";     name = "Proton Docs";     zeichen = "≡"; farbe = "#3D8BF2"; kat = "Office;WordProcessor;"; }
    { id = "sheets";   name = "Proton Sheets";   zeichen = "▦"; farbe = "#1EA672"; kat = "Office;Spreadsheet;"; }
    { id = "meet";     name = "Proton Meet";     zeichen = "▶"; farbe = "#7C6CF2"; kat = "Network;VideoConference;"; }
    { id = "wallet";   name = "Proton Wallet";   zeichen = "₿"; farbe = "#E0703C"; kat = "Office;Finance;"; }
  ] ++ lib.optional (!(e.lumoApp or true)) { id = "lumo"; name = "Lumo"; zeichen = "✦"; farbe = "#8A5CF6"; kat = "Office;"; };

  symbol = a: pkgs.writeText "proton-${a.id}.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
      <rect x="4" y="4" width="56" height="56" rx="16" fill="${a.farbe}"/>
      <text x="32" y="${if builtins.stringLength a.zeichen > 1 then "41" else "44"}" text-anchor="middle" fill="#FFFFFF"
        font-family="sans-serif" font-weight="bold" font-size="${if builtins.stringLength a.zeichen > 1 then "26" else "32"}">${a.zeichen}</text>
    </svg>
  '';
  eintraege = pkgs.runCommand "proton-apps-eintraege" { } (lib.concatMapStrings (a: ''
    install -Dm644 ${symbol a} $out/share/icons/hicolor/scalable/apps/nixos-proton-${a.id}.svg
    install -Dm644 /dev/stdin $out/share/applications/nixos-proton-${a.id}.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=${a.name}
    Comment=Slim window of its own, separate from Brave (unofficial)
    Keywords=proton;${a.id};${lib.optionalString (a.id == "calendar") "kalender;"}
    Exec=${protonApp}/bin/proton-app ${a.id}
    Icon=nixos-proton-${a.id}
    Categories=${a.kat}
    StartupWMClass=org.nixosconfig.ProtonFenster
    ENDE
  '') apps);
in
lib.mkIf an {
  environment.systemPackages = [ protonFenster protonApp eintraege ]
    ++ lib.optional (e.lumoApp or true) lumo
    ++ lib.optional (e.protonMailApp or false) pkgs.protonmail-desktop;
}
