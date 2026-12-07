# ╔══════════════════════════════════════════════════════════════════════╗
# ║  flake.nix – das "Inhaltsverzeichnis" des Systems.                   ║
# ║  HIER MUSST DU NICHTS ÄNDERN. Deine Einstellungen stehen in          ║
# ║  einstellungen.nix (alle Geräte) und geraete/<name>.nix (ein Gerät). ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  description = "Idiotensichere NixOS-Konfiguration (Deutsch, Trading, mehrere Geräte)";

  inputs = {
    # Stabile NixOS-Version. Wechsel nur bewusst: anleitung/04-neue-nixos-version.md
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Flatpak-Apps fest in der Konfiguration (z.B. FreeTube)
    nix-flatpak.url = "github:gmodena/nix-flatpak/v0.8.0";

    # CachyOS-Kernel. Absichtlich KEIN "follows": nur so passen die
    # fertig gebauten Kernel aus dem Zwischenspeicher.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    # Fertige Hardware-Profile (z.B. Microsoft Surface: Touch-Treiber wie bei Nobara)
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;
      pkgs = nixpkgs.legacyPackages.${system};

      # Alle Geräte. Ein neues Gerät = neue Datei in geraete/ + Eintrag hier.
      geraete = [ "pc" "laptop1" "laptop2" "tablet" ];

      # Private Daten (Lesezeichen ...). Fehlt die Datei, wird das Beispiel genommen.
      persoenlich =
        if builtins.pathExists ./persoenlich.nix then import ./persoenlich.nix
        else import ./persoenlich-beispiel.nix;

      # Gemeinsame Einstellungen + private Daten + Geräte-Einstellungen (Gerät gewinnt).
      einstellungenFuer =
        name:
        let
          e = (import ./einstellungen.nix) // persoenlich // (import ./geraete/${name}.nix) // { geraet = name; };
          # USB-Laufwerke liegen unter /run/media/<Anmeldename>/. Steht dort noch
          # "nutzer", obwohl du dich anders nennst, wird das hier automatisch korrigiert.
          eigenerPfad = builtins.replaceStrings [ "/run/media/nutzer/" ] [ "/run/media/${e.benutzername}/" ];
        in
        e // {
          # "plasma" ist dasselbe wie "kde" (KDE Plasma)
          desktop = if e.desktop == "plasma" then "kde" else e.desktop;
          sierraChartSicherung = eigenerPfad e.sierraChartSicherung;
          obsAufnahmeOrdner = eigenerPfad e.obsAufnahmeOrdner;
        };

      baueSystem =
        name: einstellungen:
        lib.nixosSystem {
          inherit system;
          specialArgs = { inherit einstellungen inputs; };
          modules = [
            ./module
            inputs.nix-flatpak.nixosModules.nix-flatpak
            # Microsoft Surface: Kernel mit Surface-Treibern (wie Nobara) + Touch-Dienst
            (if einstellungen.surface then {
              imports = [ inputs.nixos-hardware.nixosModules.microsoft-surface-common ];
              hardware.microsoft-surface.kernelVersion = "stable"; # immer der neueste Surface-Kernel
            } else { })
            ./hardware/${name}/hardware-configuration.nix
            ./hardware/${name}/zusatz.nix
            { system.configurationRevision = self.rev or self.dirtyRev or null; }
          ];
        };

      # Für die automatische Prüfung auf GitHub: jedes Gerät + Extrem-Kombinationen.
      testVarianten =
        (lib.genAttrs geraete (name: { inherit name; e = einstellungenFuer name; }))
        // {
          pc-gnome-lavd = {
            name = "pc";
            e = einstellungenFuer "pc" // { desktop = "gnome"; cpuScheduler = "lavd"; };
          };
          pc-zen = {
            name = "pc";
            e = einstellungenFuer "pc" // { kernel = "zen"; cpuScheduler = "lavd"; };
          };
          laptop1-kde-nvidia = {
            name = "laptop1";
            e = einstellungenFuer "laptop1" // { desktop = "kde"; grafikkarte = "nvidia"; kernel = "neu"; };
          };
          laptop2-alles-an = {
            name = "laptop2";
            e = einstellungenFuer "laptop2" // {
              gaming = true; spieleEmulatoren = true; sierraChart = true; discord = true; spotify = true;
              torBrowser = true; firefox = true; libreoffice = true;
              vscode = true; bildbearbeitung = true; protonMailBridge = true;
              programmFirewall = "portmaster"; headset = true; grafikkarte = "amd"; cpuScheduler = "bpfland";
              moneroGui = true; walletsAbschotten = false; razer = true;
              flatpakProgramme = [ "com.github.tchx84.Flatseal" ];
            };
          };
          laptop2-cosmic = {
            name = "laptop2";
            e = einstellungenFuer "laptop2" // { desktop = "cosmic"; };
          };
          laptop1-bios = {
            name = "laptop1";
            e = einstellungenFuer "laptop1" // { firmware = "bios"; bootFestplatte = "/dev/sda"; };
          };
          laptop1-heads = {
            name = "laptop1";
            e = einstellungenFuer "laptop1" // { firmware = "heads"; };
          };
          tablet-nvidia-neu = {
            name = "tablet";
            e = einstellungenFuer "tablet" // { grafikkarte = "nvidia"; desktop = "kde"; };
          };
          laptop2-alles-aus = {
            name = "laptop2";
            e = lib.mapAttrs (n: v: if builtins.isBool v then false else v) (einstellungenFuer "laptop2")
              // { weitereProgramme = [ ]; };
          };
        };
    in
    {
      # Deine Systeme. Angewendet wird automatisch das richtige mit:  system-apply
      nixosConfigurations = lib.genAttrs geraete (name: baueSystem name (einstellungenFuer name));

      # Stufe 1 der Einrichtung: Claude, Bitwarden, Messenger sofort starten,
      # während das große System gebaut wird. Benutzt von einrichten.sh.
      packages.${system} = lib.listToAttrs (map (name: lib.nameValuePair "schnellstart-${name}" (
        import ./pakete/schnellstart.nix {
          inherit lib;
          pkgs = self.nixosConfigurations.${name}.pkgs; # dieselben Versionen wie das System
          einstellungen = einstellungenFuer name;
        })) geraete)
        // {
          # Eigener Rettungs-Stick (ISO), gebaut mit:  rescue-usb-build
          rettungsstick = (lib.nixosSystem {
            inherit system;
            specialArgs = { einstellungen = einstellungenFuer "pc"; };
            modules = [ ./pakete/rettungsstick ];
          }).config.system.build.isoImage;
        };

      # Automatische Prüfungen. Sie prüfen nur, ob alles zusammenpasst –
      # es wird nichts installiert und kein Kernel gebaut.
      checks.${system} =
        (lib.mapAttrs' (
          v: t:
          lib.nameValuePair "variante-${v}" (
            let
              drv = builtins.unsafeDiscardStringContext
                (baueSystem t.name t.e).config.system.build.toplevel.drvPath;
            in
            pkgs.runCommand "pruefe-${v}" { } "echo '${drv}' > $out"
          )
        ) testVarianten)
        // {
          # Alle Hilfsbefehle werden mit "shellcheck" auf Skriptfehler geprüft.
          hilfsbefehle = pkgs.symlinkJoin {
            name = "hilfsbefehle";
            paths = (import ./werkzeuge { inherit pkgs; einstellungen = einstellungenFuer "pc"; }).alle;
          };
        };

      formatter.${system} = pkgs.nixfmt;
    };
}
