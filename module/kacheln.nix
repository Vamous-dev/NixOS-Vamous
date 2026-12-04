# ──────────────────────────────────────────────────────────────────────
# Fenster automatisch kacheln (wie COSMIC): neue Fenster teilen sich den
# Bildschirm von selbst, ohne Überlappen.
#   KDE:    Krohnkite (KWin-Skript für Plasma 6)
#   GNOME:  Pop Shell (von System76, dem Hersteller von COSMIC)
#   COSMIC: eingebaut
# Tasten auf allen drei so gleich wie möglich (siehe anleitung/15-kacheln.md).
# Sierra Chart, Ironbeam und alle Windows-Programme (Wine) sowie Dialoge
# bleiben frei schwebend.
# HIER MUSST DU NICHTS ÄNDERN. Ein/aus: fensterKacheln
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.fensterKacheln;
  kde = an && e.desktop == "kde";
  gnome = an && e.desktop == "gnome";
  cosmic = an && e.desktop == "cosmic";

  # Windows-Programme (Wine) heißen "<name>.exe". [..] = "enthält".
  # Krohnkites eigene Ausnahmen (KRunner, Bildschirmfoto, Abmelden ...) zuerst,
  # sonst würden die mitgekachelt. Danach unsere.
  schwebend = [
    "krunner" "yakuake" "spectacle" "kded5" "xwaylandvideobridge" "plasmashell" "ksplashqml"
    "org.kde.plasmashell" "org.kde.kruler" "kruler" "kwin_wayland" "ksmserver-logout-greeter"
  ] ++ [ "[.exe]" "[sierra]" "[ironbeam]" "steam" "steamwebhelper" "org.kde.kcalc" "org.kde.polkit-kde-authentication-agent-1" ];

  # KDE-Tasten: [Name in KWin] [Taste] [Beschreibung]
  kdeTasten = [
    [ "KrohnkiteFocusLeft" "Meta+Left" "Krohnkite: Focus Left" ]
    [ "KrohnkiteFocusRight" "Meta+Right" "Krohnkite: Focus Right" ]
    [ "KrohnkiteFocusUp" "Meta+Up" "Krohnkite: Focus Up" ]
    [ "KrohnkiteFocusDown" "Meta+Down" "Krohnkite: Focus Down" ]
    [ "KrohnkiteShiftLeft" "Meta+Shift+Left" "Krohnkite: Move Left" ]
    [ "KrohnkiteShiftRight" "Meta+Shift+Right" "Krohnkite: Move Right" ]
    [ "KrohnkiteShiftUp" "Meta+Shift+Up" "Krohnkite: Move Up/Prev" ]
    [ "KrohnkiteShiftDown" "Meta+Shift+Down" "Krohnkite: Move Down/Next" ]
    [ "KrohnkiteToggleFloat" "Meta+G" "Krohnkite: Toggle Float" ]
    [ "KrohnkiteFloatAll" "Meta+Y" "Krohnkite: Toggle Float All" ]
    [ "KrohnkiteRotate" "Meta+O" "Krohnkite: Rotate" ]
    [ "KrohnkiteSetMaster" "Meta+Return" "Krohnkite: Set master" ]
    [ "KrohnkiteNextLayout" "Meta+\\\\" "Krohnkite: Next Layout" ]
    [ "KrohnkiteShrinkWidth" "Meta+Ctrl+Left" "Krohnkite: Shrink Width" ]
    [ "KrohnkitegrowWidth" "Meta+Ctrl+Right" "Krohnkite: Grow Width" ]
    [ "KrohnkiteShrinkHeight" "Meta+Ctrl+Up" "Krohnkite: Shrink Height" ]
    [ "KrohnkiteGrowHeight" "Meta+Ctrl+Down" "Krohnkite: Grow Height" ]
    # Doppelt belegte Krohnkite-Tasten freigeben (Meta+L bleibt "Bildschirm sperren")
    [ "KrohnkiteTileLayout" "none" "Krohnkite: Select Layout - Tile" ]
    [ "KrohnkiteMonocleLayout" "none" "Krohnkite: Select Layout - Monocle" ]
    [ "KrohnkiteIncrease" "none" "Krohnkite: Increase" ]
    [ "KrohnkiteDecrease" "none" "Krohnkite: Decrease" ]
  ];
  # KDE-eigene Belegungen, die sonst mit den Kachel-Tasten kollidieren
  kwinFrei = [
    [ "Window Quick Tile Left" "Quick Tile Window to the Left" ]
    [ "Window Quick Tile Right" "Quick Tile Window to the Right" ]
    [ "Window Quick Tile Top" "Quick Tile Window to the Top" ]
    [ "Window Quick Tile Bottom" "Quick Tile Window to the Bottom" ]
    [ "Window to Next Screen" "Move Window to Next Screen" ]
    [ "Window to Previous Screen" "Move Window to Previous Screen" ]
  ];

  # GNOME (Pop Shell): diese Programme nie kacheln
  popAusnahmen = builtins.toJSON {
    float = map (c: { class = c; }) [ "sierrachart_64.exe" "sierrachart.exe" "ironbeam.exe" "explorer.exe" "steam" "Steam" ];
    log_on_focus = false;
  };
  popVorlage = pkgs.writeShellScript "pop-shell-ausnahmen" ''
    ziel="$HOME/.config/pop-shell/config.json"
    [ -e "$ziel" ] && exit 0
    mkdir -p "$(dirname "$ziel")"
    cat > "$ziel" <<'ENDE'
    ${popAusnahmen}
    ENDE
  '';

  # COSMIC: automatisches Kacheln einschalten (nur wenn du es noch nie umgestellt hast)
  cosmicVorlage = pkgs.writeShellScript "cosmic-kacheln" ''
    ziel="$HOME/.config/cosmic/com.system76.CosmicComp/v1/autotile"
    [ -e "$ziel" ] && exit 0
    mkdir -p "$(dirname "$ziel")"
    printf 'true' > "$ziel"
  '';
in
lib.mkMerge [
  # ─── KDE ───
  (lib.mkIf kde {
    environment.systemPackages = [ pkgs.kdePackages.krohnkite ];
    environment.etc."xdg/kwinrc".text = ''
      [Plugins]
      krohnkiteEnabled=true

      [Script-krohnkite]
      ignoreClass=${lib.concatStringsSep "," schwebend}
      floatUtility=true
      screenGapBetween=8
      screenGapLeft=8
      screenGapRight=8
      screenGapTop=8
      screenGapBottom=8
      layoutPerDesktop=true
    '';
    environment.etc."xdg/kglobalshortcutsrc".text =
      "[kwin]\n"
      + lib.concatMapStrings (t: "${builtins.elemAt t 0}=${builtins.elemAt t 1},${builtins.elemAt t 1},${builtins.elemAt t 2}\n") kdeTasten
      + lib.concatMapStrings (t: "${builtins.elemAt t 0}=none,none,${builtins.elemAt t 1}\n") kwinFrei;
  })

  # ─── GNOME ───
  (lib.mkIf gnome {
    environment.systemPackages = [ pkgs.gnomeExtensions.pop-shell ];
    programs.dconf.profiles.user.databases = [
      {
        settings."org/gnome/shell/extensions/pop-shell" = {
          tile-by-default = true;
          gap-inner = lib.gvariant.mkUint32 8;
          gap-outer = lib.gvariant.mkUint32 8;
          active-hint = true; # Rahmen um das aktive Fenster
          smart-gaps = true;
        };
      }
    ];
    systemd.user.services.pop-shell-ausnahmen = {
      description = "Pop Shell: Sierra Chart & Co. nicht kacheln";
      wantedBy = [ "default.target" ];
      serviceConfig = { Type = "oneshot"; ExecStart = popVorlage; };
    };
  })

  # ─── COSMIC ───
  (lib.mkIf cosmic {
    systemd.user.services.cosmic-kacheln = {
      description = "COSMIC: automatisch kacheln";
      wantedBy = [ "default.target" ];
      serviceConfig = { Type = "oneshot"; ExecStart = cosmicVorlage; };
    };
  })
]
