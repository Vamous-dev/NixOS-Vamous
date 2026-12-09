# ──────────────────────────────────────────────────────────────────────
# Installations-Stick für EIN Gerät (z.B. einen Freund), gebaut mit:
#   installer-usb-build <gerät>
# Grafischer Installer Calamares (derselbe wie bei Manjaro, KDE neon, Lubuntu),
# schon passend eingestellt:
#  • Sprache, Tastatur und Zeitzone aus geraete/<gerät>.nix
#  • KDE Plasma vorausgewählt
#  • Partitionen: „Neben Windows installieren“, Verschlüsselung angehakt, btrfs
#  • Nach der Installation liegt die Konfiguration schon im neuen System
#    (~/nixos-config, OHNE deine privaten Dateien) und beim ersten Anmelden
#    startet die Einrichtung (einrichten.sh <gerät>) von selbst.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, modulesPath, einstellungen, geraet, konfig, ... }:
let
  e = einstellungen;
  sprache = e.sprache or "en_US.UTF-8";
  tastatur = e.tastatur or "us";
  zone = e.zeitzone or "Europe/Berlin";
  konsolenTastatur = if tastatur == "de" then "de-latin1-nodeadkeys" else tastatur;

  # Läuft am Ende der Installation (als root, außerhalb des neuen Systems):
  # Konfiguration nach /home/<name>/nixos-config, Einrichtung beim ersten Anmelden.
  vorbereiten = pkgs.writeShellApplication {
    name = "nixos-config-vorbereiten";
    runtimeInputs = with pkgs; [ coreutils gawk ];
    text = ''
      ziel="$1"; name="$2"
      [[ -d "$ziel" && -n "$name" ]] || { echo "Ziel oder Benutzer fehlt" >&2; exit 1; }
      heim="$ziel/home/$name"
      mkdir -p "$heim/.config/autostart"
      kennung="$(awk -F: -v n="$name" '$1 == n { print $3 }' "$ziel/etc/passwd" 2>/dev/null || true)"
      rm -rf "$heim/nixos-config"
      cp -r ${konfig} "$heim/nixos-config"
      chmod -R u+w "$heim/nixos-config"
      chmod +x "$heim/nixos-config/einrichten.sh"
      # einrichten.sh: Updates nur von GitHub holen, nie hochladen
      touch "$heim/nixos-config/.nur-holen"
      cat > "$heim/.nixos-einrichten.sh" <<'SKRIPT'
      #!/usr/bin/env bash
      # Startet einmal beim ersten Anmelden die Einrichtung. Klappt sie, verschwindet der Start.
      if [ "''${1:-}" = "--fenster" ]; then
        if command -v konsole >/dev/null; then exec konsole --hold -e "$0"; fi
        exec kgx -- "$0"
      fi
      echo "=============================================================="
      echo " NixOS setup: this builds your system (30-60 minutes)."
      echo " Keep this window open and the PC connected to the internet."
      echo
      echo " When it asks for a password (\"[sudo] password\" or \"Passwort\"):"
      echo " type YOUR login password and press Enter. You will NOT see the"
      echo " letters while typing. That is normal."
      echo
      echo " Programs may open while it works (Bitwarden, Claude): you can"
      echo " log in there, but do not close this window."
      echo " Done when it says:  Fertig  (= finished). Then restart the PC."
      echo "=============================================================="
      echo
      cd "$HOME/nixos-config" || exit 1
      if nix-shell -p git --run './einrichten.sh ${geraet}'; then
        rm -f "$HOME/.config/autostart/nixos-einrichten.desktop"
      else
        echo
        echo "Something went wrong. Restart the PC, the setup starts again by itself."
      fi
      SKRIPT
      sed -i 's/^      //' "$heim/.nixos-einrichten.sh"
      chmod +x "$heim/.nixos-einrichten.sh"
      cat > "$heim/.config/autostart/nixos-einrichten.desktop" <<'START'
      [Desktop Entry]
      Type=Application
      Name=NixOS setup
      Exec=/home/NAME/.nixos-einrichten.sh --fenster
      X-KDE-autostart-phase=2
      START
      sed -i "s/^      //; s|/home/NAME/|/home/$name/|" "$heim/.config/autostart/nixos-einrichten.desktop"
      chown -R "''${kennung:-1000}:100" "$heim"
      echo "Konfiguration für ${geraet} vorbereitet: $heim/nixos-config"
    '';
  };

  # Calamares-Einstellungen von NixOS, nur angepasst (alles andere bleibt Original).
  # Absichtlich ohne Bezug auf die Konfiguration: so wird Calamares nur einmal gebaut.
  erweiterungen = alteErweiterungen: alteErweiterungen.overrideAttrs (alt: {
    postInstall = (alt.postInstall or "") + ''
      c=$out/etc/calamares
      # KDE Plasma vorausgewählt
      sed -i 's/^default: gnome$/default: plasma6/' $c/modules/packagechooser.conf
      grep -q '^default: plasma6$' $c/modules/packagechooser.conf
      # Partitionen: neben Windows, verschlüsselt, btrfs (für Schnappschüsse)
      sed -i 's/^defaultFileSystemType: "ext4"$/defaultFileSystemType: "btrfs"/' $c/modules/partition.conf
      grep -q '^defaultFileSystemType: "btrfs"$' $c/modules/partition.conf
      printf '%s\n' 'initialPartitioningChoice: alongside' 'preCheckEncryption: true' >> $c/modules/partition.conf
      # Nach "users": Konfiguration ins neue System legen
      sed -i 's/^instances:$/instances:\n- id:       einrichten\n  module:   shellprocess\n  config:   shellprocess_einrichten.conf/' $c/settings.conf
      sed -i '/^- exec:$/,/^- show:$/ s/^  - users$/  - users\n  - shellprocess@einrichten/' $c/settings.conf
      grep -q 'shellprocess@einrichten' $c/settings.conf
      cat > $c/modules/shellprocess_einrichten.conf <<'CONF'
      dontChroot: true
      timeout: 900
      script:
        - command: "pkexec /run/current-system/sw/bin/nixos-config-vorbereiten ''${ROOT} ''${USER}"
          timeout: 900
      i18n:
        name: "Copy the NixOS configuration"
      CONF
      sed -i 's/^      //' $c/modules/shellprocess_einrichten.conf
    '';
  });
in
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-graphical-calamares-plasma6.nix" ];

  # Calamares mit den angepassten Einstellungen (dasselbe Programm, nur andere Vorgaben)
  nixpkgs.overlays = [
    (final: prev: { calamares-nixos-extensions = erweiterungen prev.calamares-nixos-extensions; })
  ];

  image.baseName = lib.mkForce "NixOS-Install-${geraet}";
  isoImage.volumeID = lib.mkForce "NIXOS_INSTALL";

  # Sprache, Tastatur und Zeitzone: der Installer übernimmt sie als Vorschlag
  i18n.defaultLocale = sprache;
  time.timeZone = zone;
  console.keyMap = konsolenTastatur;
  services.xserver.xkb.layout = tastatur;

  # Für den Installer erlaubt: NVIDIA-Treiber usw. stehen im fertigen System
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = [ vorbereiten ];
}
