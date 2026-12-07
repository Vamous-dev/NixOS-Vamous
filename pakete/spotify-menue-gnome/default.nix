# Spotify-Menü als GNOME-Shell-Erweiterung (Gegenstück zum KDE-Widget pakete/spotify-menue).
# HIER MUSST DU NICHTS ÄNDERN. Eingeschaltet wird es in module/desktop.nix.
{ runCommand }:
let uuid = "spotify-menue@nixos-vamous";
in
runCommand "gnome-shell-extension-spotify-menue"
  {
    passthru.extensionUuid = uuid;
  }
  ''
    ziel=$out/share/gnome-shell/extensions/${uuid}
    mkdir -p $ziel
    cp ${./metadata.json} $ziel/metadata.json
    cp ${./extension.js} $ziel/extension.js
    cp ${./stylesheet.css} $ziel/stylesheet.css
    cp ${../spotify-menue/ui/symbol.svg} $ziel/symbol.svg
  ''
