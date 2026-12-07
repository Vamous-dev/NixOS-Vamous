# ──────────────────────────────────────────────────────────────────────
# Dynamische Hintergrundbilder (folgen dem Sonnenstand bzw. der Uhrzeit) für KDE.
#   plugin  = das KDE-Plugin "Dynamisch" (plugin.nix)
#   bilder  = alle Bilder als KDE-Pakete unter share/wallpapers/<Name>
#   namen   = Liste aller Namen (namen.nix, für einstellungen.nix → dynamischerHintergrund)
# Jedes Bild ist ein eigenes kleines Paket: kommt ein neues dazu, wird nur das gebaut.
# Quellen & Lizenzen: anleitung/10-hintergrundbilder.md
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  lib = pkgs.lib;
  plugin = import ./plugin.nix { inherit pkgs; };

  # Baut aus Einzelbildern ein dynamisches Bild.
  #   art   = "day-night" (2 Bilder: Tag/Nacht, Wechsel bei Sonnenauf-/-untergang)
  #           oder "solar" (mehrere Bilder mit Uhrzeit, fließende Übergänge)
  #   teile = [ { quelle; zeit ? ; tag ? } ]
  baue = { name, art, teile }:
    let
      eintrag = i: t:
        if art == "day-night" then
          { TimeOfDay = if t.tag then "day" else "night"; FileName = "${toString i}.png"; }
        else
          { Time = t.zeit; CrossFade = true; FileName = "${toString i}.png"; };
      manifest = builtins.toJSON {
        Type = art;
        Meta = lib.imap0 eintrag teile;
      };
    in
    pkgs.runCommand "dynamisch-${name}" {
      nativeBuildInputs = [ plugin pkgs.libjxl pkgs.librsvg pkgs.imagemagick ];
      LANG = "C.UTF-8";
      inherit manifest;
      passAsFile = [ "manifest" ];
    } ''
      arbeit=$(mktemp -d)
      ${lib.concatImapStrings (i: t: ''
        ziel="$arbeit/${toString (i - 1)}.png"
        case "${t.quelle}" in
          *.jxl) djxl "${t.quelle}" "$arbeit/roh.png" --quiet ;;
          *.svg) rsvg-convert -w 3840 "${t.quelle}" -o "$arbeit/roh.png" ;;
          *) cp "${t.quelle}" "$arbeit/roh.png" ;;
        esac
        # alle Teile gleich groß (4K, mittig zugeschnitten): reicht für 1440p-Monitore
        # und das Plugin verlangt gleiche Größen
        magick "$arbeit/roh.png[0]" -resize '3840x2160^' -gravity center -extent 3840x2160 -strip -colorspace sRGB -depth 8 -alpha off -type TrueColor "PNG24:$ziel"
        rm "$arbeit/roh.png"
      '') teile}
      cp "$manifestPath" "$arbeit/manifest.json"
      d=$out/share/wallpapers/${name}
      mkdir -p $d/contents/images
      kdynamicwallpaperbuilder --speed 8 --output $d/contents/images/dynamic.avif "$arbeit/manifest.json"
      printf '[Desktop Entry]\nName=%s\nX-KDE-PluginInfo-Name=%s\n' ${lib.escapeShellArg name} ${lib.escapeShellArg name} > $d/metadata.desktop
      rm -rf "$arbeit"
    '';

  # Fertige .avif-Dateien (schon dynamisch) einfach als Paket verpacken
  verpacke = { name, avif }:
    pkgs.runCommand "dynamisch-${name}" { } ''
      d=$out/share/wallpapers/${name}
      mkdir -p $d/contents/images
      cp ${avif} $d/contents/images/dynamic.avif
      printf '[Desktop Entry]\nName=%s\nX-KDE-PluginInfo-Name=%s\n' ${lib.escapeShellArg name} ${lib.escapeShellArg name} > $d/metadata.desktop
    '';

  # ── 1. Fertige Sonnenstand-Bilder aus der Sammlung von mrsizo (fest gepinnt) ──
  # Rechte bei den Künstlern (Apple, Max Kulakov, Bhumil, Copycatken), nur privat.
  mrsizoStand = "bdee691734ff59328c0936d92141cf70611ba16e";
  mrsizo = map (b: verpacke {
    inherit (b) name;
    avif = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/mrsizo/plasma5-wallpapers-dynamic-collection/${mrsizoStand}/Wallpapers/${b.datei}";
      inherit (b) hash;
    };
  }) [
    { name = "Mojave"; datei = "Mojave.avif"; hash = "sha256-BIIWnA5xlOKcg3XHCb1b22qbBKed8wtUGyi9ySqgO+s="; }
    { name = "BigSur"; datei = "BigSur.avif"; hash = "sha256-ES9SeS9Ob9OWacKenZEJcmc15BtofHOVSgk7uxyl+uA="; }
    { name = "BigSur-Grafik"; datei = "BigSurGraphic.avif"; hash = "sha256-5OI/Ad7MN69UegooDyYD8H3ltQhwdnyYxPsY4hlewCg="; }
    { name = "Fuji"; datei = "Fuji.avif"; hash = "sha256-40a6Ag7/LkWgAOyLbmkuBEd8a238gXX6GDRtT6lAmRw="; }
    { name = "Pangong-See"; datei = "Pangong-Tso.avif"; hash = "sha256-gGu1PzCsXyipn/66ClS4KtMtdG9brhfEyrYR9LT0w10="; }
    { name = "Restaurant"; datei = "Restaurant.avif"; hash = "sha256-8ICw93rTJVrywEDY13annVQAGOwvOWROqwXFFDlEyWE="; }
    { name = "Haus"; datei = "House.avif"; hash = "sha256-LfiIuljt0IsbqydCfW4+KEMIzTjicTH+rEHDaAXskTc="; }
  ];

  # ── 2. Große Sammlung saint-13/Linux_Dynamic_Wallpapers (fest gepinnt) ──
  # Bilder mit Logos/Maskottchen anderer Systeme sind aussortiert, Namen neutral.
  # Rechte bei den Künstlern bzw. Herstellern, nur privat.
  saintStand = "45128514ae51c6647ab3e427dda2de40c74a40e5";
  saint = map (w:
    baue {
      inherit (w) name;
      art = if builtins.length w.bilder == 2 then "day-night" else "solar";
      teile = map (b: {
        quelle = pkgs.fetchurl {
          url = "https://raw.githubusercontent.com/saint-13/Linux_Dynamic_Wallpapers/${saintStand}/Dynamic_Wallpapers/${lib.escapeURL b.datei}";
          name = lib.replaceStrings [ " " ] [ "-" ] (baseNameOf b.datei);
          inherit (b) hash;
        };
        inherit (b) zeit;
        tag = let h = lib.toInt (lib.removePrefix "0" (lib.substring 0 2 b.zeit)); in h >= 4 && h < 16;
      }) w.bilder;
    }) (import ./sammlung.nix);

  # ── 3. Tag/Nacht-Paare, die schon in NixOS stecken (kein eigener Download) ──
  paar = name: hell: dunkel: baue {
    inherit name;
    art = "day-night";
    teile = [ { quelle = hell; tag = true; } { quelle = dunkel; tag = false; } ];
  };
  # Fedora-Illustrationen (CC BY-SA 4.0), Bilder aus der normalen Sammlung
  liste = import ../../module/hintergrundbilder-liste.nix;
  hole = n: let b = lib.findFirst (x: x.name == n) null liste; in pkgs.fetchurl { inherit (b) url hash; };
  fedora = map (v: paar "Illustration-${v}" (hole "Illustration-${v}-Tag") (hole "Illustration-${v}-Nacht"))
    [ "38" "40" "42" "43" ];
  # GNOME-Hintergründe (CC BY-SA)
  gnomeOrdner = "${pkgs.gnome-backgrounds}/share/backgrounds/gnome";
  gnome = map (g: let e = g.endung or "jxl"; in paar g.name "${gnomeOrdner}/${g.datei}-l.${e}" "${gnomeOrdner}/${g.datei}-d.${e}") [
    { name = "Adwaita"; datei = "adwaita"; }
    { name = "Amber"; datei = "amber"; }
    { name = "Balls"; datei = "balls"; }
    { name = "Blendpills"; datei = "blendpills"; }
    { name = "Blobs"; datei = "blobs"; endung = "svg"; }
    { name = "Curvaturingster"; datei = "curvaturingster"; }
    { name = "Curvy"; datei = "curvy"; }
    { name = "Dithered-Sun"; datei = "dithered-sun"; }
    { name = "Drool"; datei = "drool"; endung = "svg"; }
    { name = "Fold"; datei = "fold"; }
    { name = "Glass-Chip"; datei = "glass-chip"; }
    { name = "Glass-Stripes"; datei = "glass-stripes"; }
    { name = "LCD-Rainbow"; datei = "lcd-rainbow"; }
    { name = "Map"; datei = "map"; endung = "svg"; }
    { name = "Morphogenesis"; datei = "morphogenesis"; endung = "svg"; }
    { name = "Pills"; datei = "pills"; }
    { name = "Pixel-Pusher"; datei = "pixel-pusher"; }
    { name = "Pixels"; datei = "pixels"; }
    { name = "Progress"; datei = "progress"; }
    { name = "Sheet"; datei = "sheet"; }
    { name = "Tarka"; datei = "tarka"; }
    { name = "Tarkov-Pills"; datei = "tarkov-pills"; }
    { name = "Tubes"; datei = "tubes"; }
  ];
  # KDE-Hintergründe mit heller und dunkler Variante (LGPL/CC)
  kdeOrdner = "${pkgs.kdePackages.plasma-workspace-wallpapers}/share/wallpapers";
  kde = map (k: let e = k.endung or "png"; in paar k.name
    "${kdeOrdner}/${k.name}/contents/images/5120x2880.${e}"
    "${kdeOrdner}/${k.name}/contents/images_dark/${k.dunkel or "5120x2880"}.${e}") [
    { name = "Flow"; endung = "jpg"; }
    { name = "Kay"; }
    { name = "Nexus"; }
    { name = "Orionids"; }
    { name = "Patak"; dunkel = "3840x2160"; }
    { name = "Sub-Arctic"; }
    { name = "Coast"; }
    { name = "Waterfall"; }
    { name = "ScarletTree"; }
    { name = "Nuvole"; }
  ];

  alle = mrsizo ++ saint ++ fedora ++ gnome ++ kde;
  alleNamen = map (p: lib.removePrefix "dynamisch-" p.name) alle ++ [ "Dynamic" ];

  bilder = pkgs.symlinkJoin { name = "dynamische-hintergruende"; paths = alle; };

  # Sicherheitsnetz: namen.nix und die Bilder hier müssen zusammenpassen
  fehlt = lib.subtractLists (import ./namen.nix) alleNamen ++ lib.subtractLists alleNamen (import ./namen.nix);
in
{
  inherit plugin;
  bilder = assert lib.assertMsg (fehlt == [ ]) "namen.nix passt nicht zu den Bildern in default.nix: ${toString fehlt}"; bilder;
  namen = import ./namen.nix;
}
