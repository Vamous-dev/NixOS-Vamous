# ──────────────────────────────────────────────────────────────────────
# Dynamische Hintergrundbilder (folgen dem Sonnenstand) für KDE.
#   plugin  = das KDE-Plugin "Dynamisch" (plugin.nix)
#   bilder  = alle Bilder als KDE-Pakete unter share/wallpapers/<Name>
#   namen   = Liste aller Namen (namen.nix, für einstellungen.nix → dynamischerHintergrund)
# Quellen & Lizenzen: anleitung/10-hintergrundbilder.md
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  lib = pkgs.lib;
  plugin = import ./plugin.nix { inherit pkgs; };

  # Fertige Sonnenstand-Bilder aus der Sammlung von mrsizo (fest gepinnt).
  # Die Rechte liegen bei den Künstlern (Apple, Max Kulakov, Bhumil, Copycatken),
  # darum werden sie nur beim Bauen geladen und nicht im Repository verteilt.
  sammlungStand = "bdee691734ff59328c0936d92141cf70611ba16e";
  fertig = [
    { name = "Mojave"; datei = "Mojave.avif"; hash = "sha256-BIIWnA5xlOKcg3XHCb1b22qbBKed8wtUGyi9ySqgO+s="; }
    { name = "BigSur"; datei = "BigSur.avif"; hash = "sha256-ES9SeS9Ob9OWacKenZEJcmc15BtofHOVSgk7uxyl+uA="; }
    { name = "BigSur-Grafik"; datei = "BigSurGraphic.avif"; hash = "sha256-5OI/Ad7MN69UegooDyYD8H3ltQhwdnyYxPsY4hlewCg="; }
    { name = "Fuji"; datei = "Fuji.avif"; hash = "sha256-40a6Ag7/LkWgAOyLbmkuBEd8a238gXX6GDRtT6lAmRw="; }
    { name = "Pangong-See"; datei = "Pangong-Tso.avif"; hash = "sha256-gGu1PzCsXyipn/66ClS4KtMtdG9brhfEyrYR9LT0w10="; }
    { name = "Restaurant"; datei = "Restaurant.avif"; hash = "sha256-8ICw93rTJVrywEDY13annVQAGOwvOWROqwXFFDlEyWE="; }
    { name = "Haus"; datei = "House.avif"; hash = "sha256-LfiIuljt0IsbqydCfW4+KEMIzTjicTH+rEHDaAXskTc="; }
  ];

  # Tag/Nacht-Paare der Fedora-Illustrationen (CC BY-SA 4.0), werden hier
  # zu einem Tag/Nacht-Bild zusammengebaut. Wechsel bei Sonnenauf-/-untergang.
  liste = import ../../module/hintergrundbilder-liste.nix;
  hole = n: let b = lib.findFirst (x: x.name == n) null liste; in pkgs.fetchurl { inherit (b) url hash; };
  tagNacht = map (v: {
    name = "Illustration-${v}";
    tag = hole "Illustration-${v}-Tag";
    nacht = hole "Illustration-${v}-Nacht";
  }) [ "38" "40" "42" "43" ];

  metadaten = name: ''
    [Desktop Entry]
    Name=${name}
    X-KDE-PluginInfo-Name=${name}
  '';

  bilder = pkgs.runCommand "dynamische-hintergruende" {
    nativeBuildInputs = [ plugin pkgs.libjxl ];
    LANG = "C.UTF-8";
  } ''
    ${lib.concatMapStrings (b: ''
      d=$out/share/wallpapers/${b.name}
      mkdir -p $d/contents/images
      # kopieren statt verlinken: KDE lehnt Dateien außerhalb des Pakets ab
      cp ${pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/mrsizo/plasma5-wallpapers-dynamic-collection/${sammlungStand}/Wallpapers/${b.datei}";
        inherit (b) hash;
      }} $d/contents/images/dynamic.avif
      printf '%s\n' ${lib.escapeShellArg (metadaten b.name)} > $d/metadata.desktop
    '') fertig}

    ${lib.concatMapStrings (b: ''
      arbeit=$(mktemp -d)
      for teil in tag:${b.tag} nacht:${b.nacht}; do
        art=''${teil%%:*}; quelle=''${teil#*:}
        case "$quelle" in
          *.jxl) djxl "$quelle" "$arbeit/$art.png" --quiet ;;
          *) cp "$quelle" "$arbeit/$art.png" ;;
        esac
      done
      cat > "$arbeit/manifest.json" <<'EOF'
      { "Type": "day-night", "Meta": [
        { "TimeOfDay": "day", "FileName": "tag.png" },
        { "TimeOfDay": "night", "FileName": "nacht.png" } ] }
    EOF
      d=$out/share/wallpapers/${b.name}
      mkdir -p $d/contents/images
      kdynamicwallpaperbuilder --speed 8 --output $d/contents/images/dynamic.avif "$arbeit/manifest.json"
      printf '%s\n' ${lib.escapeShellArg (metadaten b.name)} > $d/metadata.desktop
      rm -rf "$arbeit"
    '') tagNacht}
  '';
  # Sicherheitsnetz: namen.nix und die Bilder hier müssen zusammenpassen
  stimmt = lib.sort lib.lessThan (import ./namen.nix)
    == lib.sort lib.lessThan (map (b: b.name) fertig ++ map (b: b.name) tagNacht ++ [ "Dynamic" ]);
in
{
  inherit plugin;
  bilder = assert lib.assertMsg stimmt "namen.nix passt nicht zu den Bildern in default.nix"; bilder;
  namen = import ./namen.nix;
}
