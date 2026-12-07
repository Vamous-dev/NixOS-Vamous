# ──────────────────────────────────────────────────────────────────────
# CME Liquidity Tool als Mini-Programm (Schalter cmeLiquiditaet):
#   - Symbol neben der Uhr (KDE) bzw. oben rechts (GNOME). Ein Klick öffnet die
#     Webseite des CME Liquidity Tools in einem kleinen EIGENEN Fenster (WebKit,
#     eigenes Profil, kein Brave, kein Brave-Verlauf). Zweiter Klick: wegklappen.
#   - Menge (QTY / Lot Size) wird beim Öffnen auf cmeMenge gesetzt (Standard 100).
#   - Auch im Startmenü („CME Liquidity Tool“) und als Befehl: cme-liquidity
#   - Einmal mit dem (kostenlosen) CME-Konto anmelden, das Login bleibt gespeichert.
# Inoffiziell, kein Produkt von CME Group.
# HIER MUSST DU NICHTS ÄNDERN. Aus/an und Menge: einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.cmeLiquiditaet or true;
  menge = e.cmeMenge or 100;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";

  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  fenster = pkgs.stdenv.mkDerivation {
    pname = "cme-liquiditaet";
    version = "1";
    dontUnpack = true;
    nativeBuildInputs = with pkgs; [ wrapGAppsHook4 gobject-introspection ];
    buildInputs = with pkgs; [ gtk4 webkitgtk_6_0 glib-networking libnotify ];
    installPhase = ''
      install -Dm755 ${../werkzeuge/cme-liquiditaet.py} $out/libexec/cme-liquiditaet
      substituteInPlace $out/libexec/cme-liquiditaet --replace-fail "#!/usr/bin/env python3" "#!${python}/bin/python3"
      mkdir -p $out/bin
      cat > $out/bin/cme-liquidity <<ENDE
      #!${pkgs.runtimeShell}
      exec $out/libexec/cme-liquiditaet --menge ${toString menge} "\$@"
      ENDE
      chmod +x $out/bin/cme-liquidity
      ln -s cme-liquidity $out/bin/cme-liquiditaet
      install -Dm644 ${../pakete/cme-liquiditaet/ui/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-cme-liquiditaet.svg
      install -Dm644 /dev/stdin $out/share/applications/nixos-cme-liquiditaet.desktop <<'ENDE'
      [Desktop Entry]
      Type=Application
      Name=CME Liquidity Tool
      GenericName=Markttiefe / Liquidität
      Comment=Kleines eigenes Fenster, getrennt von Brave, Menge voreingestellt (inoffiziell)
      Exec=cme-liquidity
      Icon=nixos-cme-liquiditaet
      Categories=Office;Finance;
      Keywords=CME;Liquidity;Liquidität;Orderbuch;Markttiefe;Futures;
      StartupWMClass=org.nixosconfig.CmeLiquiditaet
      ENDE
    '';
    # Nur das Python-Programm in libexec bekommt die GTK/WebKit-Umgebung
    dontWrapGApps = true;
    postFixup = ''
      wrapGApp $out/libexec/cme-liquiditaet
    '';
    meta.mainProgram = "cme-liquidity";
  };

  plasmoid = pkgs.runCommand "cme-liquiditaet-widget" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.cme
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/cme-liquiditaet}/metadata.json $ziel/metadata.json
    cp ${../pakete/cme-liquiditaet}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/cme-liquiditaet}/config/main.xml $ziel/contents/config/main.xml
  '';
in
lib.mkIf an {
  environment.systemPackages = [ fenster ]
    ++ lib.optional kde plasmoid
    ++ lib.optional gnome (pkgs.callPackage ../pakete/cme-liquiditaet-gnome { });
}
