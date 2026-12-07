# ──────────────────────────────────────────────────────────────────────
# Designs, Icons, Effekte, Hintergrund-Diashow, "Design wechseln".
# Keine fremden Distro-Logos: Ubuntu-"Yaru" ist absichtlich nicht dabei.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";

  gtkDesigns = with pkgs; [
    catppuccin-gtk nordic dracula-theme gruvbox-gtk-theme tokyonight-gtk-theme
    whitesur-gtk-theme colloid-gtk-theme orchis-theme qogir-theme graphite-gtk-theme
    pantheon.elementary-gtk-theme pop-gtk-theme adw-gtk3
  ];
  icons = with pkgs; [
    papirus-icon-theme tela-icon-theme tela-circle-icon-theme colloid-icon-theme
    whitesur-icon-theme qogir-icon-theme dracula-icon-theme gruvbox-plus-icons
    pantheon.elementary-icon-theme
  ];
  kdeDesigns = with pkgs; [
    catppuccin-kde whitesur-kde sweet-nova
    kdePackages.qtstyleplugin-kvantum
  ];
  zeiger = [ pkgs.bibata-cursors ];

  gnomeEffekte = with pkgs.gnomeExtensions; [
    blur-my-shell rounded-window-corners-reborn burn-my-windows just-perfection space-bar user-themes
  ];

  # "Design wechseln": Liste aller installierten Designs, Auswahl per Klick
  wechseln = pkgs.writeShellApplication {
    name = "theme-switch";
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused findutils glib ]
      ++ (if kde then [ pkgs.kdePackages.kdialog pkgs.kdePackages.plasma-workspace ] else [ pkgs.zenity ]);
    text = if kde then ''
      art="$(kdialog --title "Design wechseln" --menu "Was möchtest du ändern?" \
        farben "Farbschema (hell/dunkel, Catppuccin, Nord, ...)" \
        gesamt "Gesamtes Design (Leiste, Fenster, Farben)" \
        icons "Symbole (Papirus, Tela, WhiteSur, ...)" \
        zeiger "Mauszeiger")" || exit 0
      case "$art" in
        farben)
          mapfile -t liste < <(plasma-apply-colorscheme --list-schemes | sed -n 's/^ \* \([^ ]*\).*/\1/p')
          args=(); for x in "''${liste[@]}"; do args+=("$x" "$x"); done
          wahl="$(kdialog --title "Farbschema" --menu "Farbschema wählen" "''${args[@]}")" || exit 0
          plasma-apply-colorscheme "$wahl" ;;
        gesamt)
          mapfile -t liste < <(plasma-apply-lookandfeel --list)
          args=(); for x in "''${liste[@]}"; do args+=("$x" "$x"); done
          wahl="$(kdialog --title "Design" --menu "Gesamtes Design wählen" "''${args[@]}")" || exit 0
          plasma-apply-lookandfeel -a "$wahl" ;;
        icons)
          mapfile -t liste < <(find /run/current-system/sw/share/icons -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)
          args=(); for x in "''${liste[@]}"; do args+=("$x" "$x"); done
          wahl="$(kdialog --title "Symbole" --menu "Symbole wählen" "''${args[@]}")" || exit 0
          /run/current-system/sw/libexec/plasma-changeicons "$wahl" ;;
        zeiger)
          mapfile -t liste < <(plasma-apply-cursortheme --list-themes | sed -n 's/^ \* .*(\(.*\)).*/\1/p')
          args=(); for x in "''${liste[@]}"; do args+=("$x" "$x"); done
          wahl="$(kdialog --title "Mauszeiger" --menu "Mauszeiger wählen" "''${args[@]}")" || exit 0
          plasma-apply-cursortheme "$wahl" ;;
      esac
    '' else ''
      art="$(zenity --list --title "Design wechseln" --column Was --column Beschreibung \
        design "Fenster-Design (GTK)" icons "Symbole" zeiger "Mauszeiger" hell "Hell/Dunkel umschalten")" || exit 0
      waehle() { find /run/current-system/sw/share/"$1" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort | zenity --list --title "$2" --column Name; }
      case "$art" in
        design) w="$(waehle themes "Design")" && gsettings set org.gnome.desktop.interface gtk-theme "$w" \
                  && gsettings set org.gnome.shell.extensions.user-theme name "$w" ;;
        icons)  w="$(waehle icons "Symbole")" && gsettings set org.gnome.desktop.interface icon-theme "$w" ;;
        zeiger) w="$(waehle icons "Mauszeiger")" && gsettings set org.gnome.desktop.interface cursor-theme "$w" ;;
        hell)
          if [[ "$(gsettings get org.gnome.desktop.interface color-scheme)" == "'prefer-dark'" ]]; then
            gsettings set org.gnome.desktop.interface color-scheme default
          else gsettings set org.gnome.desktop.interface color-scheme prefer-dark; fi ;;
      esac
    '';
  };

  # Bei dynamischem Hintergrund keine Diashow (beides gleichzeitig geht nicht)
  diashow = e.hintergrundDiashowMinuten > 0 && e.hintergrundbilder && kde && e.dynamischerHintergrund == "";
in
{
  environment.systemPackages =
    [ pkgs.fastfetch ]
    ++ lib.optionals e.designs (gtkDesigns ++ icons ++ zeiger ++ [
      wechseln
      (pkgs.makeDesktopItem {
        name = "theme-switch";
        desktopName = "Design wechseln";
        exec = "theme-switch";
        icon = "preferences-desktop-theme";
        categories = [ "Settings" ];
      })
    ])
    ++ lib.optionals (e.designs && kde) kdeDesigns
    ++ lib.optionals (e.effekte && kde) [ pkgs.kde-rounded-corners ]
    ++ lib.optionals (e.effekte && gnome) gnomeEffekte;

  # KDE-Effekte (Grundeinstellung, in den Systemeinstellungen änderbar)
  environment.etc."xdg/kwinrc" = lib.mkIf (kde && e.effekte) {
    text = ''
      [Plugins]
      blurEnabled=true
      contrastEnabled=true
      magiclampEnabled=true
      squashEnabled=false
      cubeEnabled=true
      shakecursorEnabled=true
      kwin4_effect_shapecornersEnabled=true
      wobblywindowsEnabled=${lib.boolToString e.wackelndeFenster}
    '';
  };

  # Hintergrund-Diashow (KDE): einmalig nach dem Anmelden einstellen
  systemd.user.services.hintergrund-diashow = lib.mkIf diashow {
    description = "Hintergrund-Diashow einstellen";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 15";
      ExecStart = pkgs.writeShellScript "diashow" ''
        merker="$HOME/.local/state/nixos-config/diashow-gesetzt"
        [ -e "$merker" ] && exit 0   # nur einmal, danach entscheidest du selbst
        ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
          desktops().forEach(function (d) {
            d.wallpaperPlugin = "org.kde.slideshow";
            d.currentConfigGroup = ["Wallpaper", "org.kde.slideshow", "General"];
            d.writeConfig("SlidePaths", "/run/current-system/sw/share/wallpapers/");
            d.writeConfig("SlideInterval", ${toString (e.hintergrundDiashowMinuten * 60)});
            d.writeConfig("SlideshowMode", 0);
          });' && mkdir -p "$(dirname "$merker")" && touch "$merker"
      '';
    };
  };

  # Schöner Startbildschirm beim Hochfahren
  boot.plymouth.enable = true;
  boot.consoleLogLevel = 3;
  boot.kernelParams = [ "quiet" "splash" "udev.log_level=3" ];

  # fastfetch beim Öffnen des Terminals (mit NixOS-Logo)
  programs.bash.interactiveShellInit = lib.mkAfter ''
    [[ $- == *i* && -z "$FASTFETCH_GEZEIGT" ]] && export FASTFETCH_GEZEIGT=1 && fastfetch 2>/dev/null
  '';
}
