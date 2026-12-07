# ──────────────────────────────────────────────────────────────────────
# Webseiten als Apps (Liste "webApps" in persoenlich.nix).
# Öffnet Brave im App-Modus (eigenes Fenster, mit deinen Logins).
# Ist Brave ausgeschaltet, öffnet sich die Seite im Standard-Browser.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  webApp = pkgs.writeShellApplication {
    name = "web-app";
    runtimeInputs = with pkgs; [ coreutils xdg-utils ];
    text = ''
      url="$1"
      if command -v brave >/dev/null; then
        exec brave --app="$url"
      fi
      exec xdg-open "$url"
    '';
  };

  # Proton Mail als Web-App (die offizielle Desktop-App kommt mit protonMailApp = true).
  # Mit dem Proton-Menü öffnet sie sich im schlanken Proton-Fenster (eigenes Profil,
  # nicht im Brave-Verlauf), siehe module/proton-apps.nix.
  protonFenster = einstellungen.protonMenue or true;
  alle = lib.optional ((einstellungen.protonMail or false) && !(einstellungen.protonMailApp or false)) ({
    name = "Proton Mail"; url = "https://mail.proton.me"; id = "proton-mail";
  } // lib.optionalAttrs protonFenster {
    exec = "proton-app mail"; iconName = "nixos-proton-mail"; wmClass = "org.nixosconfig.ProtonFenster";
  })
  # Spotify-Mini: nur der Web-Player im kleinen Fenster statt der ganzen App
  ++ lib.optional (einstellungen.spotifyMini or false) {
    name = "Spotify Mini"; url = "https://open.spotify.com"; id = "spotify-mini";
  }
  # Lumo kommt als echte App (lumoApp, module/proton-apps.nix), dann ohne Brave-Web-App
  ++ lib.filter (a: !(protonFenster && (einstellungen.lumoApp or true) && lib.hasPrefix "https://lumo.proton.me" a.url)) einstellungen.webApps;

  # Fensterklasse, die Brave im App-Modus vergibt (damit Dock-Symbol und Fenster zusammengehören)
  fensterKlasse = app:
    let
      ohneSchema = lib.last (lib.splitString "://" app.url);
      teile = lib.splitString "/" ohneSchema;
      host = builtins.head teile;
      pfad = "/" + lib.concatStringsSep "/" (builtins.tail teile);
    in
    "brave-${host}_${lib.replaceStrings [ "/" ] [ "_" ] pfad}-Default";

  kurz = app: app.id or ("webapp-" + lib.toLower (lib.replaceStrings [ " " "(" ")" "." ] [ "-" "" "" "-" ] app.name));

  # Holt einmalig das Logo jeder Seite (beim Anmelden, nur wenn es noch fehlt).
  # Erst das offizielle App-Symbol der Seite, sonst das kleine Seiten-Symbol.
  symbole = pkgs.writeShellApplication {
    name = "web-app-symbole";
    runtimeInputs = with pkgs; [ curl imagemagick coreutils gnugrep ];
    text = ''
      ziel="$HOME/.local/share/icons/hicolor/256x256/apps"
      mkdir -p "$ziel"
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT
      hole() {
        local name="$1" url="$2" host
        [[ -s "$ziel/$name.png" ]] && return 0
        host="$(echo "$url" | sed -E 's#^https?://([^/]+).*#\1#')"
        for quelle in "https://$host/apple-touch-icon.png" "https://$host/favicon.ico" "https://icons.duckduckgo.com/ip3/$host.ico"; do
          if curl -fsSL --max-time 15 -o "$tmp/bild" "$quelle" \
            && magick "$tmp/bild[0]" -resize 256x256 "$ziel/$name.png" 2>/dev/null; then
            return 0
          fi
        done
        return 0
      }
      ${lib.concatMapStrings (app: "hole ${lib.escapeShellArg (kurz app)} ${lib.escapeShellArg (app.icon or app.url)}\n") (lib.filter (a: !(a ? iconName)) alle)}
      touch "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
    '';
  };

  eintrag = app:
    pkgs.makeDesktopItem {
      name = kurz app;
      desktopName = app.name;
      exec = app.exec or "web-app ${app.url}";
      icon = app.iconName or (kurz app); # Logo der Seite (wird beim Anmelden geladen)
      startupWMClass = app.wmClass or (fensterKlasse app);
      categories = [ "Network" ];
    };
in
{
  environment.systemPackages = lib.optionals (alle != [ ]) (
    [ webApp symbole ] ++ map eintrag alle
  );

  systemd.user.services.web-app-symbole = lib.mkIf (alle != [ ]) {
    description = "Logos für Web-Apps laden";
    wantedBy = [ "graphical-session.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 20"; # warten, bis das Internet da ist
      ExecStart = "${symbole}/bin/web-app-symbole";
    };
  };
}
