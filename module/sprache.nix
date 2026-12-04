# ──────────────────────────────────────────────────────────────────────
# Sprache: Deutsch und Englisch, umschaltbar per Klick.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  kurz = l: builtins.head (lib.splitString "." l); # "de_DE.UTF-8" → "de_DE"

  umschalten = pkgs.writeShellApplication {
    name = "sprache-umschalten";
    runtimeInputs = with pkgs; [ coreutils glib systemd libnotify ];
    text = ''
      # sprache-umschalten de|en
      case "''${1:-}" in
        de) LOC="${e.sprache}"; TXT="Deutsch – bitte ab- und wieder anmelden." ;;
        en) LOC="${e.zweitsprache}"; TXT="English – please log out and back in." ;;
        *) echo "Benutzung: sprache-umschalten de|en"; exit 1 ;;
      esac
      SPR="$(echo "$LOC" | cut -d. -f1)"
      # Für alle Desktops: Umgebung der nächsten Anmeldung
      mkdir -p "$HOME/.config/environment.d"
      printf 'LANG=%s\nLANGUAGE=%s\n' "$LOC" "$SPR" >"$HOME/.config/environment.d/50-sprache.conf"
      # KDE Plasma
      mkdir -p "$HOME/.config"
      printf '[Formats]\nLANG=%s\n\n[Translations]\nLANGUAGE=%s\n' "${e.sprache}" "$SPR" >"$HOME/.config/plasma-localerc"
      # GNOME (Anmeldebildschirm und Sitzung)
      gdbus call --system --dest org.freedesktop.Accounts \
        --object-path "/org/freedesktop/Accounts/User$(id -u)" \
        --method org.freedesktop.Accounts.User.SetLanguage "$LOC" >/dev/null 2>&1 || true
      notify-send -i preferences-desktop-locale "Sprache / Language" "$TXT" || echo "$TXT"
    '';
  };

  eintrag = code: titel: pkgs.makeDesktopItem {
    name = "sprache-${code}";
    desktopName = titel;
    exec = "sprache-umschalten ${code}";
    icon = "preferences-desktop-locale";
    categories = [ "Settings" ];
  };
in
{
  i18n.defaultLocale = e.sprache;
  i18n.supportedLocales = lib.unique [
    "${e.sprache}/UTF-8"
    "${e.zweitsprache}/UTF-8"
    "C.UTF-8/UTF-8"
  ];
  # Zahlen, Datum, Währung, Papierformat immer deutsch – egal welche Sprache.
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS" "LC_IDENTIFICATION" "LC_MEASUREMENT" "LC_MONETARY" "LC_NAME"
    "LC_NUMERIC" "LC_PAPER" "LC_TELEPHONE" "LC_TIME"
  ] (_: e.sprache);

  console.keyMap = if e.tastatur == "de" then "de-latin1-nodeadkeys" else e.tastatur;
  services.xserver.xkb.layout = e.tastatur;

  environment.systemPackages = [
    umschalten
    (eintrag "de" "Sprache: Deutsch")
    (eintrag "en" "Sprache: English")
  ];

  # Zusätzliche Sprachpakete für Rechtschreibung
  environment.variables.DICPATH = lib.mkDefault "/run/current-system/sw/share/hunspell";
}
