# ╔══════════════════════════════════════════════════════════════════════╗
# ║  flake.nix – das "Inhaltsverzeichnis" des Systems.                   ║
# ║  HIER MUSST DU NICHTS ÄNDERN. Deine Einstellungen stehen in          ║
# ║  einstellungen.nix (alle Geräte) und geraete/<name>.nix (ein Gerät,  ║
# ║  privat). Vorlagen für neue Geräte: vorlagen/geraete/.               ║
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

      # Deine Geräte stehen PRIVAT in geraete/<name>.nix und hardware/<name>/ (wie
      # persoenlich.nix: nur auf deinem PC und in deiner ZIP, nie auf GitHub).
      # Ein neues Gerät = neue Datei in geraete/ (Vorlage aus vorlagen/geraete/).
      # Ohne eigene Geräte (z.B. die Prüfung auf GitHub) gelten die Vorlagen.
      vorlagen = map (lib.removeSuffix ".nix") (builtins.attrNames (builtins.readDir ./vorlagen/geraete));
      eigene =
        if builtins.pathExists ./geraete
        then map (lib.removeSuffix ".nix") (lib.filter (lib.hasSuffix ".nix") (builtins.attrNames (builtins.readDir ./geraete)))
        else [ ];
      geraete = if eigene != [ ] then eigene else vorlagen;
      geraetDatei = name:
        if builtins.pathExists (./geraete + "/${name}.nix") then ./geraete + "/${name}.nix"
        else ./vorlagen/geraete + "/${name}.nix";
      hardwareOrdner = name:
        if builtins.pathExists (./hardware + "/${name}/hardware-configuration.nix") then ./hardware + "/${name}"
        else ./vorlagen/hardware;

      # Private Daten (Lesezeichen ...). Fehlt die Datei, wird das Beispiel genommen.
      # Was in deiner persoenlich.nix (noch) fehlt, kommt aus der Beispiel-Datei.
      # So baut ein Update von GitHub auch dann, wenn eine Version eine neue
      # persönliche Einstellung einführt und deine private Datei sie noch nicht hat.
      persoenlich =
        (import ./persoenlich-beispiel.nix)
        // (if builtins.pathExists ./persoenlich.nix then import ./persoenlich.nix else { });

      # Gemeinsame Einstellungen + private Daten + Geräte-Einstellungen (Gerät gewinnt).
      einstellungenFuer =
        name:
        let
          e = (import ./einstellungen.nix) // persoenlich // (import (geraetDatei name)) // { geraet = name; };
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
            (hardwareOrdner name + "/hardware-configuration.nix")
            (hardwareOrdner name + "/zusatz.nix")
            { system.configurationRevision = self.rev or self.dirtyRev or null; }
          ];
        };

      # Die Konfiguration für den Installations-Stick eines Geräts: alles Öffentliche,
      # dazu NUR geraete/<gerät>.nix. Nie dabei: persoenlich.nix, andere Geräte,
      # hardware/, ZIPs, Verlauf, Notizen, Claude-Gedächtnis.
      konfigFuer = name: lib.cleanSourceWith {
        name = "nixos-config";
        src = ./.;
        filter = pfad: typ:
          let
            rel = lib.removePrefix (toString ./. + "/") (toString pfad);
            teile = lib.splitString "/" rel;
            oben = builtins.head teile;
            datei = baseNameOf rel;
          in
          !(builtins.elem oben [ ".git" "hardware" "Notizen" "Obsidian" "persoenlich.nix" ])
          && !(lib.hasPrefix "result" oben)
          && !(lib.hasSuffix ".zip" datei || lib.hasSuffix ".bundle" datei)
          && !(lib.hasInfix "gedaechtnis" datei || lib.hasInfix "memory" (lib.toLower datei))
          && (oben != "geraete" || rel == "geraete" || rel == "geraete/${name}.nix");
      };

      # Für die automatische Prüfung auf GitHub: jedes Gerät + Extrem-Kombinationen.
      testVarianten =
        (lib.genAttrs vorlagen (name: { inherit name; e = einstellungenFuer name; }))
        // {
          pc-gnome-lavd = {
            name = "pc";
            e = einstellungenFuer "pc" // { desktop = "gnome"; cpuScheduler = "lavd"; };
          };
          pc-zen = {
            name = "pc";
            e = einstellungenFuer "pc" // { kernel = "zen"; cpuScheduler = "lavd"; };
          };
          laptop-kde-nvidia = {
            name = "laptop";
            e = einstellungenFuer "laptop" // { desktop = "kde"; grafikkarte = "nvidia"; kernel = "neu"; };
          };
          laptop-alles-an = {
            name = "laptop";
            e = einstellungenFuer "laptop" // {
              gaming = true; spieleEmulatoren = true; sierraChart = true; discord = true; spotify = true;
              torBrowser = true; firefox = true; libreoffice = true;
              vscode = true; bildbearbeitung = true; protonMailBridge = true;
              programmFirewall = "portmaster"; headset = true; grafikkarte = "amd"; cpuScheduler = "bpfland";
              moneroGui = true; walletsAbschotten = false; razer = true;
              flatpakProgramme = [ "com.github.tchx84.Flatseal" ];
            };
          };
          laptop-cosmic = {
            name = "laptop";
            e = einstellungenFuer "laptop" // { desktop = "cosmic"; };
          };
          laptop-bios = {
            name = "laptop";
            e = einstellungenFuer "laptop" // { firmware = "bios"; bootFestplatte = "/dev/sda"; };
          };
          laptop-heads = {
            name = "laptop";
            e = einstellungenFuer "laptop" // { firmware = "heads"; };
          };
          tablet-nvidia-neu = {
            name = "tablet";
            e = einstellungenFuer "tablet" // { grafikkarte = "nvidia"; desktop = "kde"; };
          };
          laptop-alles-aus = {
            name = "laptop";
            e = lib.mapAttrs (n: v: if builtins.isBool v then false else v) (einstellungenFuer "laptop")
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
        // lib.listToAttrs (map (name: lib.nameValuePair "installer-${name}" (
          # Installations-Stick für ein Gerät (z.B. einen Freund), gebaut mit:  installer-usb-build <gerät>
          (lib.nixosSystem {
            inherit system;
            specialArgs = {
              einstellungen = einstellungenFuer name;
              geraet = name;
              konfig = konfigFuer name;
            };
            modules = [ ./pakete/installer ];
          }).config.system.build.isoImage)) geraete)
        // {
          # Eigener Rettungs-Stick (ISO), gebaut mit:  rescue-usb-build
          rettungsstick = (lib.nixosSystem {
            inherit system;
            specialArgs = { einstellungen = einstellungenFuer (builtins.head geraete); };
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
            paths = (import ./werkzeuge { inherit pkgs; einstellungen = einstellungenFuer (builtins.head geraete); }).alle;
          };
        };

      # Tiefere Tests, die NICHT bei jeder Änderung laufen (dauern lange):
      #   sicherheitsregeln – feste Sicherheitsregeln je Variante (.github/workflows/sicherheit.yml)
      #   nutzertest        – virtueller PC mit Anmeldung, Gast und Angreifer (.github/workflows/nutzertest.yml)
      legacyPackages.${system} = {
        sicherheitsregeln = lib.mapAttrs (v: t: import ./tests/sicherheitsregeln.nix {
          inherit lib;
          system = baueSystem t.name t.e;
        }) testVarianten;
        nutzertest = import ./tests/nutzertest.nix {
          inherit pkgs lib inputs;
          einstellungen = einstellungenFuer "pc";
        };
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
