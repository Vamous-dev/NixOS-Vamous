# ──────────────────────────────────────────────────────────────────────
# Helium-Browser (imputnet/helium-linux), automatisch installiert.
# Offizielles AppImage von GitHub, Prüfsumme fest eingetragen (Nix lädt
# nur genau diese Datei). Neue Version: version + hash anpassen, oder
# einfach Claude fragen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  pname = "helium";
  version = "0.22.6.1";
  src = pkgs.fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64.AppImage";
    hash = "sha256-igTIFI/5VN06p2iy7KFdnikytov88cV7QGQebXlBcM8=";
  };
  inhalt = pkgs.appimageTools.extractType2 { inherit pname version src; };
in
pkgs.appimageTools.wrapType2 {
  inherit pname version src;
  extraInstallCommands = ''
    # Startmenü-Eintrag und Symbol aus dem AppImage übernehmen
    desktop="$(find ${inhalt} -maxdepth 1 -name '*.desktop' | head -n 1)"
    if [ -n "$desktop" ]; then
      install -Dm644 "$desktop" $out/share/applications/helium.desktop
      sed -i 's|^Exec=[^ ]*|Exec=helium|; s|^Icon=.*|Icon=helium|' $out/share/applications/helium.desktop
    fi
    symbol="$(find ${inhalt} -maxdepth 1 \( -name '*.png' -o -name '*.svg' \) | head -n 1)"
    if [ -n "$symbol" ]; then
      endung="''${symbol##*.}"
      if [ "$endung" = svg ]; then ziel=scalable; else ziel=256x256; fi
      install -Dm644 "$symbol" "$out/share/icons/hicolor/$ziel/apps/helium.$endung"
    fi
  '';
  meta.mainProgram = "helium";
}
