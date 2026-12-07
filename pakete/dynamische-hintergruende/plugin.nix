# ──────────────────────────────────────────────────────────────────────
# KDE-Plugin "Dynamisch": Hintergrundbilder, die dem Sonnenstand folgen
# (morgens hell, abends dunkel, dazwischen fließende Übergänge).
# Quelle: https://github.com/zzag/plasma5-wallpapers-dynamic (GPL-3.0),
# geschrieben von einem KDE-Entwickler. nixpkgs hat es nicht, darum hier
# fest auf einen geprüften Stand gepinnt.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  kde = pkgs.kdePackages;
in
pkgs.stdenv.mkDerivation {
  pname = "plasma-wallpapers-dynamic";
  version = "5.0.1-unstable-2026-08-31";

  src = pkgs.fetchFromGitHub {
    owner = "zzag";
    repo = "plasma5-wallpapers-dynamic";
    rev = "620321122323c94990d044c810038f38521e619e";
    hash = "sha256-D67V+Vg+ms9GHWkml9Z8YrL3b0X5n2ysFu89fWCzjn0=";
  };

  nativeBuildInputs = [
    pkgs.cmake
    pkgs.pkg-config
    kde.extra-cmake-modules
    kde.wrapQtAppsHook
  ];

  buildInputs = [
    pkgs.libavif
    pkgs.libexif
    kde.qtbase
    kde.qtdeclarative
    kde.qtpositioning
    kde.kconfig
    kde.ki18n
    kde.kpackage
    kde.libplasma
  ];

  meta = {
    description = "Dynamische Hintergrundbilder (Sonnenstand) für KDE Plasma 6";
    homepage = "https://github.com/zzag/plasma5-wallpapers-dynamic";
    license = pkgs.lib.licenses.gpl3Plus;
    platforms = pkgs.lib.platforms.linux;
  };
}
