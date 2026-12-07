# ──────────────────────────────────────────────────────────────────────
# Wave Terminal: modernes Terminal (Reiter, geteilte Fenster, Dateivorschau).
# nixpkgs hat Wave entfernt, darum das offizielle AppImage von GitHub,
# Prüfsumme fest eingetragen. Neue Version: version + hash anpassen.
# Das AppImage wird ausgepackt und direkt an die NixOS-Bibliotheken
# angepasst (keine abgeschottete Umgebung). Nur so sehen Befehle in Wave
# das echte System (/etc) und sudo funktioniert (system-apply, Updates).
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
pkgs.stdenv.mkDerivation {
  inherit pname version;
  src = inhalt;

  nativeBuildInputs = with pkgs; [ autoPatchelfHook makeWrapper wrapGAppsHook3 ];
  buildInputs = with pkgs; [
    alsa-lib at-spi2-atk at-spi2-core cairo cups dbus expat gdk-pixbuf glib gtk3
    libdrm libgbm libxkbcommon nspr nss pango systemd libGL
    libx11 libxcb libxcomposite libxdamage libxext libxfixes libxrandr libxscrnsaver libxshmfence libxtst
    stdenv.cc.cc.lib
  ];
  runtimeDependencies = with pkgs; [ (lib.getLib systemd) libGL libnotify libappindicator-gtk3 ];

  dontBuild = true;
  dontConfigure = true;
  dontStrip = true;
  dontWrapGApps = true;
  # Nur die Linux-x86-Programme anpassen, die anderen (Mac/Windows/ARM) bleiben, wie sie sind
  autoPatchelfIgnoreMissingDeps = [ "*" ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/waveterm $out/bin
    cp -r ./* $out/lib/waveterm/
    chmod -R u+w $out/lib/waveterm
    rm -f $out/lib/waveterm/AppRun $out/lib/waveterm/chrome-sandbox
    # Fremde Programme (Mac, Windows, ARM, MIPS) nicht anfassen lassen
    chmod -x $out/lib/waveterm/resources/app.asar.unpacked/dist/bin/wsh-*-{darwin,windows}* \
      $out/lib/waveterm/resources/app.asar.unpacked/dist/bin/wsh-*-linux.{arm64,mips,mips64}* 2>/dev/null || true
    for g in 16x16 32x32 48x48 64x64 128x128 256x256 512x512; do
      if [ -f usr/share/icons/hicolor/$g/apps/waveterm.png ]; then
        install -Dm644 usr/share/icons/hicolor/$g/apps/waveterm.png $out/share/icons/hicolor/$g/apps/waveterm.png
      fi
    done
    [ -f $out/share/icons/hicolor/256x256/apps/waveterm.png ] \
      || install -Dm644 waveterm.png $out/share/icons/hicolor/256x256/apps/waveterm.png
    runHook postInstall
  '';

  # Wayland, wenn verfügbar (scharfe Schrift), sonst X11
  postFixup = ''
    makeWrapper $out/lib/waveterm/waveterm $out/bin/waveterm \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.libGL pkgs.systemd ]} \
      --add-flags "--enable-features=UseOzonePlatform --ozone-platform-hint=auto --no-sandbox"
  '';

  meta.mainProgram = "waveterm";
}
