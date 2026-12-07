# ──────────────────────────────────────────────────────────────────────
# Windows-Programme: Bottles (bequem, für alles) und Sierra Chart
# (eigene, getrennte Wine-Umgebung – stabil und unabhängig).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  werkzeuge = import ../werkzeuge { inherit pkgs einstellungen; };
  # Eigene Symbole für Dock/Startmenü. Beim ersten Start nach der Installation wird das
  # echte Programm-Symbol aus der .exe geholt (wie unter Windows) und ersetzt dieses.
  # Mehrere Sierra-Instanzen: Symbol mit Zahl (Ersatz, bis das echte aus der .exe da ist)
  anzahl = e.sierraInstanzen or 1;
  # Fest im Dock: Instanz 1 bis anzahl. Darüber (bis 20) gibt es versteckte Starter mit
  # Zahl, damit auch eine spontan geöffnete Instanz 10 im Dock ihr Symbol mit „10“ zeigt.
  hoechste = if anzahl > 1 then lib.max 20 anzahl else 1;
  nummern = lib.range 1 hoechste;
  # Name des Starters: angeheftete heißen sierrachart-N, versteckte heißen wie die
  # Fensterklasse (sierrachart_64_N.exe), so findet KDE sie auch ohne Startmenü-Eintrag.
  starterName = n: if n <= anzahl then "sierrachart-${toString n}" else "sierrachart_64_${toString n}.exe";
  nummerSvg = n: pkgs.writeText "nixos-sierrachart-${toString n}.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
      ${builtins.replaceStrings [ "<svg " ] [ "<svg width=\"64\" height=\"64\" " ] (builtins.readFile ../pakete/trading-symbole/nixos-sierrachart.svg)}
      <circle cx="47" cy="47" r="15" fill="#E53935" stroke="#FFFFFF" stroke-width="3"/>
      <text x="47" y="54" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="20" fill="#FFFFFF">${toString n}</text>
    </svg>
  '';
  symbole = pkgs.runCommand "trading-symbole" { } (''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/trading-symbole}/nixos-{sierrachart,ironbeam}.svg $out/share/icons/hicolor/scalable/apps/
  '' + lib.optionalString (anzahl > 1) (lib.concatMapStrings (n: ''
    cp ${nummerSvg n} $out/share/icons/hicolor/scalable/apps/nixos-sierrachart-${toString n}.svg
  '') nummern));
  # Starter für Instanz 2, 3 ... (Instanz 1 ist der normale Sierra-Chart-Starter)
  weitereInstanzen = map (n: pkgs.makeDesktopItem {
    name = starterName n;
    noDisplay = n > anzahl;
    desktopName = "Sierra Chart ${toString n}";
    comment = "Sierra Chart, Instanz ${toString n} (läuft über Wine)";
    exec = "sierrachart-start ${toString n}";
    icon = "nixos-sierrachart-${toString n}";
    categories = [ "Office" "Finance" ];
    startupWMClass = "sierrachart_64_${toString n}.exe";
  }) (lib.drop 1 nummern);
in
{
  environment.systemPackages =
    lib.optionals e.bottles [ pkgs.bottles ]
    ++ lib.optionals (e.sierraChart || e.ironbeam || e.gaming) [
      pkgs.wineWow64Packages.stableFull
      pkgs.winetricks
      symbole
    ]
    ++ lib.optionals e.sierraChart (werkzeuge.sierrachart ++ [
      # Startmenü/Dock: von Anfang an da. Beim ersten Klick installiert es sich selbst.
      (pkgs.makeDesktopItem {
        name = "sierrachart";
        desktopName = if anzahl > 1 then "Sierra Chart 1" else "Sierra Chart";
        comment = "Trading-Plattform (läuft über Wine)";
        exec = "sierrachart-start";
        icon = if anzahl > 1 then "nixos-sierrachart-1" else "nixos-sierrachart";
        categories = [ "Office" "Finance" ];
        startupWMClass = "sierrachart_64.exe";
        # Rechtsklick auf das Sierra-Symbol: weitere Instanzen starten
        actions = lib.optionalAttrs (anzahl > 1) (lib.listToAttrs (map (n: {
          name = "instanz-${lib.fixedWidthNumber 2 n}"; # zweistellig, damit 10 nach 9 kommt
          value = { name = "Instanz ${toString n} starten"; exec = "sierrachart-start ${toString n}"; };
        }) (lib.range (anzahl + 1) (lib.max 10 anzahl))));
      })
    ] ++ weitereInstanzen)
    ++ lib.optionals e.ironbeam (werkzeuge.ironbeam ++ [
      (pkgs.makeDesktopItem {
        name = "ironbeam";
        desktopName = "Ironbeam";
        comment = "Ironbeam Trading (läuft über Wine)";
        exec = "ironbeam-start";
        icon = "nixos-ironbeam";
        categories = [ "Office" "Finance" ];
      })
    ])
    ++ lib.optionals e.ferdium [ pkgs.ferdium ];
}
