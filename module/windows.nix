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
  # Höchste Sierra-Instanznummer mit eigenem Dock-Symbol (Weltkugel mit Zahl). Fest im
  # Dock ist nur Sierra Chart (Weltkugel ohne Zahl); Instanz 2, 3 ... erscheint nur,
  # solange sie läuft.
  anzahl = e.sierraInstanzen or 1;
  nummern = lib.range 1 anzahl;
  # Versteckte Starter heißen wie die Fensterklasse (sierrachart_64_N.exe): So findet KDE
  # zu einem laufenden Fenster das passende Symbol, ohne Eintrag im Startmenü.
  starterName = n: "sierrachart_64_${toString n}.exe";
  # Weltkugel mit roter Zahl. Bewusst EIN svg (kein verschachteltes): KDE zeichnet
  # verschachtelte svg nicht, dann war nur der rote Kreis zu sehen.
  nummerSvg = n: pkgs.writeText "nixos-sierrachart-${toString n}.svg"
    (builtins.replaceStrings [ "</svg>" ] [ ''
      <circle cx="47" cy="47" r="15" fill="#E53935" stroke="#FFFFFF" stroke-width="3"/>
      <text x="47" y="54" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="${if n > 9 then "16" else "20"}" fill="#FFFFFF">${toString n}</text>
    </svg>
    '' ] (builtins.readFile ../pakete/trading-symbole/nixos-sierrachart.svg));
  symbole = pkgs.runCommand "trading-symbole" { } (''
    mkdir -p $out/share/icons/hicolor/scalable/apps
    cp ${../pakete/trading-symbole}/nixos-{sierrachart,ironbeam}.svg $out/share/icons/hicolor/scalable/apps/
  '' + lib.optionalString (anzahl > 1) (lib.concatMapStrings (n: ''
    cp ${nummerSvg n} $out/share/icons/hicolor/scalable/apps/nixos-sierrachart-${toString n}.svg
  '') nummern));
  # Starter für Instanz 2, 3 ... (Instanz 1 ist der normale Sierra-Chart-Starter)
  weitereInstanzen = map (n: pkgs.makeDesktopItem {
    name = starterName n;
    noDisplay = true;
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
        desktopName = "Sierra Chart";
        comment = "Trading-Plattform (läuft über Wine)";
        exec = "sierrachart-start";
        icon = "nixos-sierrachart";
        categories = [ "Office" "Finance" ];
        startupWMClass = "sierrachart_64.exe";
        # Rechtsklick auf Sierra Chart → „Weitere Instanz öffnen“ (die nächste, die es gibt)
        actions = lib.optionalAttrs (anzahl > 1) {
          weitere = { name = "Weitere Instanz öffnen"; exec = "sierrachart-start next"; };
        };
      })
    ] ++ weitereInstanzen)
    ++ lib.optionals (e.sierraChart && (e.sierraKiMcp or false)) werkzeuge.sierraMcp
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
