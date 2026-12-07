# ──────────────────────────────────────────────────────────────────────
# Claude Desktop: Laufzeit-Umgebung, Installer und Starter.
# Wird vom System (module/claude-desktop.nix) UND vom Schnellstart
# (pakete/schnellstart.nix, Stufe 1 der Einrichtung) benutzt.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs }:
let
  ordner = "$HOME/.local/share/claude-desktop";

  # Laufzeit-Umgebung mit den Bibliotheken, die Electron-Apps wie Claude brauchen
  umgebung = pkgs.buildFHSEnv {
    name = "claude-umgebung";
    targetPkgs = p: with p; [
      alsa-lib at-spi2-atk at-spi2-core atk cairo cups dbus expat glib gtk3 libdrm
      libgbm libnotify libpulseaudio libsecret libuuid libxkbcommon mesa nspr nss pango
      systemd libglvnd vulkan-loader wayland xdg-utils libappindicator-gtk3
      libx11 libxcomposite libxdamage libxext libxfixes
      libxrandr libxcb libxshmfence libxscrnsaver libxtst
      # für "Cowork" (virtuelle Maschine)
      qemu OVMF virtiofsd
    ];
    runScript = "bash";
  };

  installieren = pkgs.writeShellApplication {
    name = "claude-desktop-install";
    runtimeInputs = with pkgs; [ curl gnupg dpkg coreutils gnugrep gnused gawk gzip findutils ];
    text = ''
      ordner="${ordner}"
      repo="https://downloads.claude.ai/claude-desktop/apt/stable"
      fingerabdruck="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT

      symbol_setzen() {
        # Symbol für das Startmenü: das größte Bild aus dem Paket nehmen
        symbole="$HOME/.local/share/icons/hicolor"
        png="$(find "$ordner" \( -path '*/icons/*' -o -path '*/pixmaps/*' -o -path '*/resources/*' \) -iname '*claude*.png' -printf '%s %p\n' 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2- || true)"
        [[ -n "$png" ]] || png="$(find "$ordner" \( -path '*/icons/*' -o -path '*/pixmaps/*' \) -iname '*.png' -printf '%s %p\n' 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2- || true)"
        svg="$(find "$ordner" -path '*/icons/*' -iname '*claude*.svg' 2>/dev/null | head -n 1 || true)"
        if [[ -n "$png" ]]; then
          mkdir -p "$symbole/256x256/apps"; cp "$png" "$symbole/256x256/apps/claude-desktop.png"
        fi
        if [[ -n "$svg" ]]; then
          mkdir -p "$symbole/scalable/apps"; cp "$svg" "$symbole/scalable/apps/claude-desktop.svg"
        fi
        [[ -d "$symbole" ]] && touch "$symbole" # Startmenü merkt das neue Symbol
        command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
      }

      hole() { curl -fsSL --retry 3 --max-time 120 "$1" -o "$2"; }
      echo "Prüfe die neueste Claude-Version ..."

      # 1. Signatur der Paketliste prüfen (wenn Anthropic eine anbietet)
      release=""
      if hole https://downloads.claude.ai/claude-desktop/key.asc "$tmp/key.asc"; then
        export GNUPGHOME="$tmp/gpg"; mkdir -m 700 "$GNUPGHOME"
        gpg -q --import "$tmp/key.asc" 2>/dev/null || true
        if gpg --with-colons --fingerprint | grep -q "$fingerabdruck"; then
          if hole "$repo/dists/stable/InRelease" "$tmp/InRelease"; then
            gpg -q --verify "$tmp/InRelease" 2>/dev/null || { echo "❌ Signatur ungültig – Abbruch."; exit 1; }
            release="$tmp/InRelease"
          elif hole "$repo/dists/stable/Release" "$tmp/Release" && hole "$repo/dists/stable/Release.gpg" "$tmp/Release.gpg"; then
            gpg -q --verify "$tmp/Release.gpg" "$tmp/Release" 2>/dev/null || { echo "❌ Signatur ungültig – Abbruch."; exit 1; }
            release="$tmp/Release"
          fi
        else
          echo "❌ Falscher Schlüssel – Abbruch."; exit 1
        fi
      fi

      # 2. Paketliste holen (unkomprimiert oder als .gz)
      liste="$repo/dists/stable/main/binary-amd64/Packages"
      if ! hole "$liste" "$tmp/Packages"; then
        hole "$liste.gz" "$tmp/Packages.gz" || { echo "❌ Paketliste nicht erreichbar: $liste"; exit 1; }
        gzip -dc "$tmp/Packages.gz" > "$tmp/Packages"
      fi
      if [[ -n "$release" ]]; then
        # Prüfsumme der Paketliste gegen die signierte Liste prüfen
        soll="$(grep -A200 '^SHA256:' "$release" | grep ' main/binary-amd64/Packages$' | awk '{print $1}' | head -n 1)"
        ist="$(sha256sum "$tmp/Packages" | awk '{print $1}')"
        [[ -z "$soll" || "$soll" == "$ist" ]] || { echo "❌ Paketliste manipuliert? Abbruch."; exit 1; }
        echo "Paketliste: Signatur von Anthropic geprüft ✓"
      else
        echo "Hinweis: Keine signierte Liste gefunden. Geprüft wird über HTTPS und die Prüfsumme,"
        echo "         genau wie in der offiziellen Anleitung von Anthropic."
      fi

      # Alle Einträge "claude-desktop" als Zeilen: Version Datei Prüfsumme → die neueste nehmen
      neueste="$(awk '
        /^Package: /{pkg=$2; v=""; f=""; h=""}
        /^Version: /{v=$2} /^Filename: /{f=$2} /^SHA256: /{h=$2}
        /^$/{if(pkg=="claude-desktop" && f!="") print v, f, h; pkg=""}
        END{if(pkg=="claude-desktop" && f!="") print v, f, h}
      ' "$tmp/Packages" | sort -V -k1,1 | tail -n 1)"
      read -r version datei sha <<<"$neueste"
      [[ -n "''${datei:-}" && -n "''${sha:-}" ]] || { echo "❌ Claude nicht in der Paketliste gefunden."; exit 1; }

      if [[ -f "$ordner/VERSION" && "$(cat "$ordner/VERSION")" == "$version" ]]; then
        symbol_setzen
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

      symbol_setzen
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
        notify-send "Claude ist noch nicht installiert" "Einmal im Terminal:  claude-desktop-install"
        exit 0
      fi
      # Fenster-Kennung = Name des Starters, damit das Dock das laufende Fenster
      # dem Claude-Symbol zuordnet (sonst zweites Claude-Symbol ganz rechts)
      export CHROME_DESKTOP=claude-desktop.desktop
      exec ${umgebung}/bin/claude-umgebung -c "exec \"$programm\" --ozone-platform-hint=auto \"\$@\"" claude "$@"
    '';
  };
in
{ inherit umgebung installieren starten; }
