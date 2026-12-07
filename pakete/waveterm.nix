# ──────────────────────────────────────────────────────────────────────
# Wave Terminal: modernes Terminal (Reiter, geteilte Fenster, Dateivorschau).
# nixpkgs hat Wave entfernt, darum das offizielle AppImage von GitHub,
# Prüfsumme fest eingetragen. Neue Version: version + hash anpassen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  pname = "waveterm";
  version = "0.14.5";
  src = pkgs.fetchurl {
    url = "https://github.com/wavetermdev/waveterm/releases/download/v${version}/waveterm-linux-x86_64-${version}.AppImage";
    hash = "sha256-QcCL98gJ/w0tRn8eucdfjuyFfEkVdgJz0x9/+XTmNmY=";
  };
  inhalt = pkgs.appimageTools.extract { inherit pname version src; };
in
pkgs.appimageTools.wrapType2 {
  inherit pname version src;
  # Wayland, wenn verfügbar (scharfe Schrift), sonst X11
  extraInstallCommands = ''
    mv $out/bin/waveterm $out/bin/.waveterm-appimage
    cat > $out/bin/waveterm <<SKRIPT
    #!${pkgs.runtimeShell}
    exec $out/bin/.waveterm-appimage --enable-features=UseOzonePlatform --ozone-platform-hint=auto "\$@"
    SKRIPT
    chmod +x $out/bin/waveterm
    for g in 16x16 32x32 48x48 64x64 128x128 256x256 512x512; do
      if [ -f ${inhalt}/usr/share/icons/hicolor/$g/apps/waveterm.png ]; then
        install -Dm644 ${inhalt}/usr/share/icons/hicolor/$g/apps/waveterm.png $out/share/icons/hicolor/$g/apps/waveterm.png
      fi
    done
    [ -f $out/share/icons/hicolor/256x256/apps/waveterm.png ] \
      || install -Dm644 ${inhalt}/waveterm.png $out/share/icons/hicolor/256x256/apps/waveterm.png
  '';
  meta.mainProgram = "waveterm";
}
