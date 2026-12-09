# Builds the helper commands from the .sh files in this folder (English names;
# the old German names are aliases in module/alte-befehle.nix).
# HIER MUSST DU NICHTS ÄNDERN.
{ pkgs, einstellungen }:
let
  befehl = name: datei: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      # Gemeinsame Hilfsfunktionen (Farben, Protokoll, Rückfragen) vorab laden.
      text = ''
        AUFRAEUMEN_TAGE=${toString einstellungen.aufraeumenNachTagen}
        export AUFRAEUMEN_TAGE
        SIERRA_INSTANZEN=${toString (einstellungen.sierraInstanzen or 1)}
        export SIERRA_INSTANZEN
      '' + builtins.readFile ./gemeinsam.sh + "\n" + builtins.readFile datei;
    };

  basis = with pkgs; [ git gh coreutils gnugrep gnused gawk nix nixos-rebuild-ng util-linux nix-output-monitor nvd ];
  platte = with pkgs; [ coreutils gawk gnugrep util-linux cryptsetup systemd ];

  system = [
    (befehl "system-apply" ./system-apply.sh basis)
    (befehl "system-update" ./system-update.sh basis)
    (befehl "system-test" ./system-test.sh basis)
    (befehl "system-rollback" ./system-rollback.sh basis)
    (befehl "system-discard" ./system-discard.sh basis)
    (befehl "system-cleanup" ./system-cleanup.sh basis)
    (befehl "system-log" ./system-log.sh basis)
    (befehl "system-settings" ./system-settings.sh basis)
    (befehl "system-backup" ./system-backup.sh basis)
    (befehl "github-connect" ./github-connect.sh basis)
    (befehl "system-help" ./system-help.sh [ ])
    (befehl "disk-check" ./disk-check.sh platte)
    (befehl "emergency-access" ./emergency-access.sh basis)
    (befehl "rescue-usb-build" ./rescue-usb-build.sh (basis ++ (with pkgs; [ udisks findutils ])))
    (befehl "installer-usb-build" ./installer-usb-build.sh (basis ++ (with pkgs; [ udisks findutils xdg-user-dirs ])))
    (befehl "config-update" ./config-update.sh (basis ++ (with pkgs; [ unzip findutils xdg-user-dirs bash ])))
    (befehl "disk-recovery-key" ./disk-recovery-key.sh platte)
  ];

  wine = with pkgs; [ wineWow64Packages.stableFull winetricks coreutils findutils unzip gnugrep gnused xdg-utils curl libnotify icoutils desktop-file-utils procps util-linux imagemagick ];
  sierrachart = [
    (befehl "sierrachart-install" ./sierrachart-install.sh wine)
    (befehl "sierrachart-start" ./sierrachart-start.sh wine)
    (befehl "sierrachart-stop" ./sierrachart-stop.sh wine)
    (befehl "trading-icons" ./trading-icons.sh wine)
  ];
  # KI-Anbindung an Sierra Chart (Open-Source Sierra Chart MCP, nur lesen). Schalter sierraKiMcp.
  sierraMcp = [
    (befehl "sierra-mcp-install" ./sierra-mcp-install.sh (with pkgs; [ git nodejs zig jq coreutils gnugrep gnused findutils ]))
    (pkgs.writeShellScriptBin "sierra-mcp-server" ''
      # Startet den Sierra-Chart-MCP-Server für Claude (stdio). Eingerichtet von sierra-mcp-install.
      export SIERRA_MCP_ROOT="''${SIERRA_MCP_ROOT:-$HOME/.local/share/wine-sierrachart/drive_c/SierraChart/Data/SierraMCP}"
      export SIERRA_MCP_REQUEST_TIMEOUT_MS="''${SIERRA_MCP_REQUEST_TIMEOUT_MS:-120000}"
      server="$HOME/.local/share/sierra-mcp/src/server/dist/server.js"
      if [ ! -f "$server" ]; then
        echo "Sierra Chart MCP is not set up yet. Run: sierra-mcp-install" >&2
        exit 1
      fi
      exec ${pkgs.nodejs}/bin/node "$server"
    '')
  ];
  ironbeam = [
    (befehl "ironbeam-install" ./ironbeam-install.sh wine)
    (befehl "ironbeam-start" ./ironbeam-start.sh wine)
    (befehl "ironbeam-stop" ./ironbeam-stop.sh wine)
    (befehl "trading-log" ./trading-log.sh (wine ++ [ pkgs.xdg-user-dirs pkgs.wl-clipboard ]))
  ];

in
{
  inherit system sierrachart ironbeam sierraMcp;
  alle = system ++ sierrachart ++ ironbeam;
}
