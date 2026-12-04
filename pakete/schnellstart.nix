# ──────────────────────────────────────────────────────────────────────
# Schnellstart = STUFE 1 der Einrichtung.
# Während einrichten.sh das große System baut (Stufe 2), sind diese
# Programme schon nach wenigen Minuten da und offen:
#   Claude, Bitwarden, Proton Pass, die Messenger und die Mail-Programme.
# Es sind exakt dieselben Programm-Versionen wie im fertigen System.
# Darum wird nichts doppelt geladen: Stufe 2 benutzt die Dateien weiter.
# Ausnahme: Bitwarden, Proton Pass, WhatsApp (ZapZap) und Threema laufen
# im fertigen System als Flatpak (Sandbox). Dort einmal neu anmelden.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen }:
let
  e = einstellungen;
  claude = import ./claude-desktop.nix { inherit pkgs; };
  wenn = bedingung: liste: if bedingung then liste else [ ];

  # Reihenfolge = Startreihenfolge: Bitwarden, dann Claude, dann der Rest
  zuerst = wenn e.bitwarden [ pkgs.bitwarden-desktop ];
  programme =
    wenn e.protonPass [ pkgs.proton-pass ]
    ++ wenn e.keepassxc [ pkgs.keepassxc ]
    ++ wenn e.signal [ pkgs.signal-desktop ]
    ++ wenn e.whatsapp [ pkgs.zapzap ]
    ++ wenn e.telegram [ pkgs.telegram-desktop ]
    ++ wenn e.threema [ pkgs.threema-desktop ]
    ++ wenn e.discord [ pkgs.discord ]
    ++ wenn e.vesktop [ pkgs.vesktop ]
    ++ wenn e.protonMail [ pkgs.protonmail-desktop ]
    ++ wenn e.thunderbird [ pkgs.thunderbird ];

  starte = p: ''starte "${lib.getExe p}"'';
in
pkgs.writeShellApplication {
  name = "schnellstart";
  runtimeInputs = with pkgs; [ coreutils util-linux libnotify xdg-utils ];
  passthru.programme = zuerst ++ programme;
  text = ''
    starte() { setsid -f "$@" >/dev/null 2>&1 </dev/null || true; sleep 2; }

    if [[ "''${1:-}" == "fertig" ]]; then
      notify-send -u critical -i system-reboot "NixOS ist fertig eingerichtet" \
        "Stufe 2 ist abgeschlossen. Bitte speichern und den PC neu starten."
      exit 0
    fi

    # 1. Bitwarden zuerst, damit du dich überall anmelden kannst
    ${lib.concatMapStringsSep "\n" starte zuerst}

    # 2. Claude: die echte App, sonst claude.ai im Browser
    ${lib.optionalString e.claudeDesktop ''
      if ${claude.installieren}/bin/claude-desktop-einrichten; then
        starte ${claude.starten}/bin/claude-desktop-starten
      else
        echo "Claude-App ging gerade nicht, ich öffne claude.ai im Browser."
        starte xdg-open https://claude.ai
      fi
    ''}
    ${lib.optionalString (!e.claudeDesktop) "starte xdg-open https://claude.ai"}

    # 3. Proton Pass, Messenger, Mail
    ${lib.concatMapStringsSep "\n" starte programme}

    notify-send -i dialog-information "Stufe 1 ist bereit" \
      "Claude, Passwörter und Messenger sind offen. Der Rest wird im Hintergrund gebaut."
  '';
}
