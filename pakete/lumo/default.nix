# ──────────────────────────────────────────────────────────────────────
# Lumo (Proton-KI) als echte Linux-App, aus dem offiziellen Quellcode gebaut
# (github.com/ProtonLumo/lumo-desktop, Tauri = schlankes Systemfenster statt
# eigenem Chrome). Proton bietet nur .deb/.rpm an, darum wird es hier gebaut.
# Mit „Quick ask“: eine Tastenkombination öffnet ein kleines Suchfenster.
# Neue Version: rev + Hashes anpassen, oder einfach Claude fragen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, rustPlatform, fetchgit, fetchNpmDeps, cargo-tauri, nodejs, npmHooks
, pkg-config, wrapGAppsHook3, openssl, webkitgtk_4_1, glib-networking, libsoup_3
, librsvg, dbus, aws-lc, libayatana-appindicator }:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lumo";
  version = "0.5.11";

  src = fetchgit {
    url = "https://github.com/ProtonLumo/lumo-desktop";
    rev = "8009991dd07446206fbd65e101406c4b9d1a22b7";
    hash = "sha256-hDtRhM712sTNyReJXSZRFOc92Zhzn6bn6H+JQG1hSFk=";
  };

  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;
  cargoLock.lockFile = ./Cargo.lock; # Kopie aus dem Quellcode, enthält alle Prüfsummen

  npmDeps = fetchNpmDeps {
    name = "lumo-${finalAttrs.version}-npm-deps";
    inherit (finalAttrs) src;
    hash = "sha256-7rG2tsf8McHaytY2Kj78UpCH7G+GuIw3ouTBWKbmj4U=";
  };

  nativeBuildInputs = [ cargo-tauri.hook nodejs npmHooks.npmConfigHook pkg-config wrapGAppsHook3 ];
  # aws-lc: die Krypto-Bibliothek, die nixpkgs für aws-lc-sys vorgibt
  buildInputs = [ openssl aws-lc webkitgtk_4_1 glib-networking libsoup_3 librsvg dbus libayatana-appindicator ];
  env.AWS_LC_SYS_USE_SYSTEM = "1";

  # Nur das Programm bauen, kein .deb/.rpm; Updates kommen über die Config
  tauriBuildFlags = [ "--config" ''{"bundle":{"createUpdaterArtifacts":false},"plugins":{"updater":{"endpoints":[]}}}'' ];
  doCheck = false;

  # Das Tray-Symbol lädt die Bibliothek erst beim Start nach
  preFixup = ''
    gappsWrapperArgs+=(--prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libayatana-appindicator ]})
  '';

  meta = {
    description = "Lumo Desktop, Protons KI-Assistent (inoffiziell gebaut)";
    homepage = "https://github.com/ProtonLumo/lumo-desktop";
    license = lib.licenses.gpl3Plus;
    mainProgram = "lumo-desktop";
    platforms = [ "x86_64-linux" ];
  };
})
