# ──────────────────────────────────────────────────────────────────────
# Claude Desktop – die OFFIZIELLE Linux-App von Anthropic, direkt im System
# (ohne Distrobox). Anthropic liefert sie nur als Debian-Paket (.deb).
# Darum: Das Paket wird von downloads.claude.ai geladen, auf die
# Signatur geprüft, entpackt und in einer passenden Laufzeit-Umgebung
# (FHS) gestartet. Updates holt es jeden Montag selbst (oder per Befehl).
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  ordner = "$HOME/.local/share/claude-desktop";

  # Laufzeit-Umgebung mit den Bibliotheken, die Electron-Apps wie Claude brauchen
  umgebung = pkgs.buildFHSEnv {
    name = "claude-umgebung";
    targetPkgs = p: with p; [
      alsa-lib at-spi2-atk at-spi2-core atk cairo cups dbus expat glib gtk3 libdrm
      libgbm libnotify libpulseaudio libsecret libuuid libxkbcommon mesa nspr nss pango
      systemd libglvnd vulkan-loader wayland xdg-utils libappindicator-gtk3
      xorg.libX11 xorg.libXcomposite xorg.libXdamage xorg.libXext xorg.libXfixes
      xorg.libXrandr xorg.libxcb xorg.libxshmfence xorg.libXScrnSaver xorg.libXtst
      # für "Cowork" (virtuelle Maschine)
      qemu OVMF virtiofsd
    ];
    runScript = "bash";
  };

  installieren = pkgs.writeShellApplication {
    name = "claude-desktop-einrichten";
    runtimeInputs = with pkgs; [ curl gnupg dpkg coreutils gnugrep gnused findutils ];
    text = ''
      ordner="${ordner}"
      repo="https://downloads.claude.ai/claude-desktop/apt/stable"
      fingerabdruck="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT

      echo "Prüfe die neueste Claude-Version ..."
      curl -fsSL "$repo/dists/stable/InRelease" -o "$tmp/InRelease"
      curl -fsSL https://downloads.claude.ai/claude-desktop/key.asc -o "$tmp/key.asc"
      export GNUPGHOME="$tmp/gpg"; mkdir -m 700 "$GNUPGHOME"
      gpg -q --import "$tmp/key.asc"
      gpg --with-colons --fingerprint | grep -q "$fingerabdruck" || { echo "❌ Falscher Schlüssel – Abbruch."; exit 1; }
      gpg -q --verify "$tmp/InRelease" 2>/dev/null || { echo "❌ Signatur ungültig – Abbruch."; exit 1; }

      curl -fsSL "$repo/dists/stable/main/binary-amd64/Packages" -o "$tmp/Packages"
      # Prüfsumme der Paketliste gegen die signierte Liste prüfen
      soll="$(grep -A50 '^SHA256:' "$tmp/InRelease" | grep ' main/binary-amd64/Packages$' | awk '{print $1}' | head -n 1)"
      ist="$(sha256sum "$tmp/Packages" | awk '{print $1}')"
      [[ "$soll" == "$ist" ]] || { echo "❌ Paketliste manipuliert? Abbruch."; exit 1; }

      eintrag="$(awk '/^Package: claude-desktop$/{p=1} p&&/^$/{exit} p' "$tmp/Packages")"
      datei="$(echo "$eintrag" | sed -n 's/^Filename: //p' | sort -V | tail -n 1)"
      version="$(echo "$eintrag" | sed -n 's/^Version: //p' | sort -V | tail -n 1)"
      sha="$(awk -v f="$datei" '/^Filename: /{cur=$2} /^SHA256: /{if(cur==f) print $2}' "$tmp/Packages" | head -n 1)"

      if [[ -f "$ordner/VERSION" && "$(cat "$ordner/VERSION")" == "$version" ]]; then
        echo "✅ Claude ist aktuell ($version)."; exit 0
      fi

      echo "Lade Claude $version ..."
      curl -fL --progress-bar "$repo/$datei" -o "$tmp/claude.deb"
      echo "$sha  $tmp/claude.deb" | sha256sum -c --quiet || { echo "❌ Download beschädigt – Abbruch."; exit 1; }

      rm -rf "$ordner.neu"; mkdir -p "$ordner.neu"
      dpkg-deb -x "$tmp/claude.deb" "$ordner.neu"
      echo "$version" > "$ordner.neu/VERSION"
      rm -rf "$ordner.alt"; [[ -d "$ordner" ]] && mv "$ordner" "$ordner.alt"
      mv "$ordner.neu" "$ordner"; rm -rf "$ordner.alt"

      # Symbol für das Startmenü
      symbol="$(find "$ordner/usr/share/icons" -name '*.png' -path '*256*' 2>/dev/null | head -n 1 || true)"
      if [[ -n "$symbol" ]]; then
        mkdir -p "$HOME/.local/share/icons/hicolor/256x256/apps"
        cp "$symbol" "$HOME/.local/share/icons/hicolor/256x256/apps/claude-desktop.png"
      fi
      echo "✅ Claude $version ist installiert. Start über das Startmenü: Claude"
    '';
  };

  starten = pkgs.writeShellApplication {
    name = "claude-desktop-starten";
    runtimeInputs = with pkgs; [ coreutils findutils libnotify ];
    text = ''
      ordner="${ordner}"
      programm="$(find "$ordner/usr/bin" "$ordner/usr/lib" "$ordner/opt" -maxdepth 3 -type f -name 'claude-desktop' -perm -u+x 2>/dev/null | head -n 1 || true)"
      if [[ -z "$programm" ]]; then
        notify-send "Claude ist noch nicht installiert" "Einmal im Terminal:  claude-desktop-einrichten"
        exit 0
      fi
      exec ${umgebung}/bin/claude-umgebung -c "exec \"$programm\" --ozone-platform-hint=auto \"\$@\"" claude "$@"
    '';
  };
in
lib.mkIf e.claudeDesktop {
  environment.systemPackages = [
    installieren
    starten
    (pkgs.makeDesktopItem {
      name = "claude-desktop";
      desktopName = "Claude";
      exec = "claude-desktop-starten %U";
      icon = "claude-desktop";
      categories = [ "Office" "Utility" ];
      mimeTypes = [ "x-scheme-handler/claude" ]; # Login-Rückleitung aus dem Browser
    })
  ];
  # Cowork braucht Zugriff auf die Virtualisierung
  users.users.${e.benutzername}.extraGroups = [ "kvm" ];

  # Jeden Montag 10 Uhr nach Updates schauen (still, nur Protokoll)
  systemd.user.services.claude-desktop-update = {
    description = "Claude Desktop aktualisieren";
    serviceConfig = { Type = "oneshot"; ExecStart = "${installieren}/bin/claude-desktop-einrichten"; };
  };
  systemd.user.timers.claude-desktop-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "Mon 10:00"; Persistent = true; };
  };
}
