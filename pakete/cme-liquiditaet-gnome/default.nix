# CME Liquidity Tool als GNOME-Shell-Erweiterung (Gegenstück zum KDE-Widget pakete/cme-liquiditaet).
# HIER MUSST DU NICHTS ÄNDERN. Eingeschaltet wird es in module/desktop.nix.
{ runCommand }:
let uuid = "cme-liquiditaet@nixos-vamous";
in
runCommand "gnome-shell-extension-cme-liquiditaet"
  {
    passthru.extensionUuid = uuid;
  }
  ''
    ziel=$out/share/gnome-shell/extensions/${uuid}
    mkdir -p $ziel
    cp ${./metadata.json} $ziel/metadata.json
    cp ${./extension.js} $ziel/extension.js
    cp ${../cme-liquiditaet/ui/symbol.svg} $ziel/symbol.svg
  ''
