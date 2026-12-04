# ──────────────────────────────────────────────────────────────────────
# Arbeitsfenster: EIN Brave-Fenster mit vier Tabs
#   1 Terminal · 2 Claude · 3 Notizen · 4 X
# Wechseln mit Strg+1 bis Strg+4 (oder Strg+Tab).
# Das Terminal im Browser kommt von "ttyd". Sicherheit:
#   - nur auf diesem PC erreichbar (127.0.0.1), nicht im Netzwerk
#   - mit zufälligem Passwort, nur für deinen Benutzer lesbar
#   - fremde Webseiten dürfen sich nicht verbinden (Herkunfts-Prüfung)
#   - läuft erst, wenn du das Arbeitsfenster öffnest
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  port = "7681";
  pwDatei = "$HOME/.local/state/nixos-config/arbeitsfenster-passwort";

  passwortSicherstellen = ''
    pwdatei="${pwDatei}"
    if [ ! -s "$pwdatei" ]; then
      mkdir -p "$(dirname "$pwdatei")"
      ( umask 077; head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' > "$pwdatei" )
    fi
    pw="$(cat "$pwdatei")"
  '';

  # Was in welchem Tab läuft. Andere Werte aus der Adresse werden ignoriert.
  tabStart = pkgs.writeShellScript "arbeitsfenster-tab" ''
    titel() { printf '\033]0;%s\007' "$1"; }
    case "''${1:-}" in
      claude) titel Claude; exec bash -lc 'claude; exec bash -l' ;;
      notiz)  titel Notizen; exec bash -lc 'notiz; exec bash -l' ;;
      *)      titel Terminal; exec bash -l ;;
    esac
  '';

  dienst = pkgs.writeShellScript "arbeitsfenster-terminal" ''
    export PATH=${lib.makeBinPath [ pkgs.coreutils ]}:$PATH
    ${passwortSicherstellen}
    cd "$HOME"
    exec ${pkgs.ttyd}/bin/ttyd \
      --interface 127.0.0.1 --port ${port} \
      --writable --check-origin --url-arg \
      --credential "arbeit:$pw" \
      -t fontSize=15 -t disableLeaveAlert=false \
      ${tabStart}
  '';

  oeffnen = pkgs.writeShellApplication {
    name = "arbeitsfenster";
    runtimeInputs = with pkgs; [ coreutils curl systemd ];
    text = ''
      ${passwortSicherstellen}
      systemctl --user start arbeitsfenster-terminal.service
      for _ in $(seq 1 50); do
        curl -s -o /dev/null "http://127.0.0.1:${port}/" && break
        sleep 0.1
      done
      basis="http://arbeit:$pw@127.0.0.1:${port}/"
      exec brave --new-window \
        "''${basis}?arg=terminal" "''${basis}?arg=claude" "''${basis}?arg=notiz" \
        "https://x.com/home"
    '';
  };
in
lib.mkIf e.brave {
  environment.systemPackages = [
    oeffnen
    (pkgs.makeDesktopItem {
      name = "arbeitsfenster";
      desktopName = "Arbeitsfenster";
      comment = "Terminal, Claude, Notizen und X in einem Fenster";
      exec = "arbeitsfenster";
      icon = "utilities-terminal";
      categories = [ "Utility" ];
    })
  ];

  systemd.user.services.arbeitsfenster-terminal = {
    description = "Arbeitsfenster: Terminal im Browser (nur lokal, mit Passwort)";
    serviceConfig = {
      ExecStart = dienst;
      Restart = "on-failure";
    };
  };
}
