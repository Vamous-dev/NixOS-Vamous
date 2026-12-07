# Proton-Menü als GNOME-Shell-Erweiterung (Gegenstück zum KDE-Widget pakete/proton-menue).
# HIER MUSST DU NICHTS ÄNDERN. Eingeschaltet wird es in module/desktop.nix.
{ runCommand, glib }:
let uuid = "proton-menue@nixos-vamous";
in
runCommand "gnome-shell-extension-proton-menue"
  {
    nativeBuildInputs = [ glib ];
    passthru.extensionUuid = uuid;
  }
  ''
    ziel=$out/share/gnome-shell/extensions/${uuid}
    mkdir -p $ziel/schemas
    cp ${./metadata.json} $ziel/metadata.json
    cp ${./extension.js} $ziel/extension.js
    cp ${./stylesheet.css} $ziel/stylesheet.css
    cp ${../proton-menue/ui/symbol.svg} $ziel/symbol.svg
    cp ${./schemas}/*.gschema.xml $ziel/schemas/
    glib-compile-schemas --strict $ziel/schemas
  ''
