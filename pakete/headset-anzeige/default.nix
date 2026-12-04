# Eigenes kleines Programm: Headset-Symbol im Systembereich (KDE).
# Zeigt Akku und Chatmix, Menü für Mithören, Klang, Lichter, Auto-Aus.
{ stdenvNoCC, python3, qt6, headsetcontrol, makeDesktopItem }:
let
  py = python3.withPackages (ps: [ ps.pyqt6 ]);
  desktop = makeDesktopItem {
    name = "headset-anzeige";
    desktopName = "Headset (Astro A50)";
    comment = "Akku, Mithören, Klang und Lichter vom Headset";
    exec = "headset-anzeige";
    icon = "audio-headset";
    categories = [ "AudioVideo" "Audio" ];
  };
in
stdenvNoCC.mkDerivation {
  pname = "headset-anzeige";
  version = "1.0";
  src = ./headset-anzeige.py;
  dontUnpack = true;
  nativeBuildInputs = [ qt6.wrapQtAppsHook ];
  buildInputs = [ qt6.qtbase qt6.qtwayland ];
  installPhase = ''
    install -Dm755 $src $out/libexec/headset-anzeige.py
    mkdir -p $out/bin
    cat > $out/bin/headset-anzeige <<SKRIPT
    #!/bin/sh
    export HEADSETCONTROL=${headsetcontrol}/bin/headsetcontrol
    exec ${py}/bin/python3 $out/libexec/headset-anzeige.py "\$@"
    SKRIPT
    chmod +x $out/bin/headset-anzeige
    cp -r ${desktop}/share $out/
  '';
  postFixup = "wrapQtApp $out/bin/headset-anzeige";
}
