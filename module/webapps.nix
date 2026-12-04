# ──────────────────────────────────────────────────────────────────────
# Webseiten als Apps (Liste "webApps" in persoenlich.nix).
# Öffnet Helium im App-Modus. Ist Helium (noch) nicht installiert,
# öffnet sich die Seite im Standard-Browser.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  webApp = pkgs.writeShellApplication {
    name = "web-app";
    runtimeInputs = with pkgs; [ coreutils findutils xdg-utils ];
    text = ''
      url="$1"
      # Helium finden: als Befehl oder als AppImage (Helium wird normal als Paket installiert)
      helium=""
      for b in helium helium-browser; do
        if command -v "$b" >/dev/null; then helium="$b"; break; fi
      done
      if [[ -z "$helium" ]]; then
        helium="$(find "$HOME/AppImages" "$HOME/Applications" -maxdepth 1 -iname 'helium*.appimage' 2>/dev/null | head -n 1 || true)"
      fi
      if [[ -n "$helium" ]]; then
        exec "$helium" --app="$url"
      fi
      exec xdg-open "$url"
    '';
  };

  kurz = app: "webapp-" + lib.toLower (lib.replaceStrings [ " " "(" ")" "." ] [ "-" "" "" "-" ] app.name);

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
      ${lib.concatMapStrings (app: "hole ${lib.escapeShellArg (kurz app)} ${lib.escapeShellArg (app.icon or app.url)}\n") einstellungen.webApps}
      touch "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
    '';
  };

  eintrag = app:
    pkgs.makeDesktopItem {
      name = kurz app;
      desktopName = app.name;
      exec = "web-app ${app.url}";
      icon = kurz app; # Logo der Seite (wird beim Anmelden geladen)
      categories = [ "Network" ];
    };
in
{
  environment.systemPackages = lib.optionals (einstellungen.webApps != [ ]) (
    [ webApp symbole ] ++ map eintrag einstellungen.webApps
  );

  systemd.user.services.web-app-symbole = lib.mkIf (einstellungen.webApps != [ ]) {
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
