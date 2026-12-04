# ──────────────────────────────────────────────────────────────────────
# Blockstream App (früher "Green"): BTC, Liquid, Lightning, Jade.
# Offizielles AppImage von GitHub, Prüfsumme fest eingetragen.
# Neue Version: version + hash anpassen, oder einfach Claude fragen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  pname = "blockstream";
  version = "3.7.0";
  src = pkgs.fetchurl {
    url = "https://github.com/Blockstream/green_qt/releases/download/release_${version}/Blockstream-x86_64.AppImage";
    hash = "sha256-LNrUIP9x8yuCagQ8OpV3qRdWyq+gpexSswbvSjonl6M=";
  };
  inhalt = pkgs.appimageTools.extractType2 { inherit pname version src; };
in
pkgs.appimageTools.wrapType2 {
  inherit pname version src;
  extraInstallCommands = ''
    # Startmenü-Eintrag und Symbol aus dem AppImage übernehmen
    desktop="$(find ${inhalt} -maxdepth 1 -name '*.desktop' | head -n 1)"
    if [ -n "$desktop" ]; then
      install -Dm644 "$desktop" $out/share/applications/blockstream.desktop
      sed -i 's|^Exec=[^ ]*|Exec=blockstream|; s|^Icon=.*|Icon=blockstream|' $out/share/applications/blockstream.desktop
    fi
    symbol="$(find ${inhalt} -maxdepth 1 \( -name '*.png' -o -name '*.svg' \) | head -n 1)"
    if [ -n "$symbol" ]; then
      endung="''${symbol##*.}"
      if [ "$endung" = svg ]; then ziel=scalable; else ziel=256x256; fi
      install -Dm644 "$symbol" "$out/share/icons/hicolor/$ziel/apps/blockstream.$endung"
    fi
  '';
  meta.mainProgram = "blockstream";
}
