# ──────────────────────────────────────────────────────────────────────
# Ordner  Dokumente/Skripte : alle Skripte dieser Config an einem Ort, nach Thema
# sortiert, jedes in einem eigenen Ordner mit README.md (was es macht, wann es läuft,
# wie du es startest, wo das Original liegt). Oben liegt README.md als Gesamtübersicht.
#
#   - Die Dateien sind KOPIEN ZUM LESEN. Die echten Skripte stecken in der Config
#     (~/nixos-config) und laufen von dort. Änderst du hier etwas, passiert nichts,
#     und beim nächsten Update wird der Ordner wieder frisch geschrieben.
#   - Eigene Dateien, die du in Dokumente/Skripte ablegst, bleiben liegen.
#   - Erneuert wird er beim Anmelden und nach jedem system-apply / config-update.
#     Von Hand: scripts-folder
#   - Die Liste mit allen Beschreibungen steht in werkzeuge/skripte-liste.nix.
#   - Ausschalten: skripteOrdner = false; in einstellungen.nix
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  liste = import ../werkzeuge/skripte-liste.nix;
  gruppen = liste.gruppen;
  skripte = map (s: { art = "befehl"; start = null; datei = null; modul = null; } // s) liste.skripte;
  gruppenNamen = lib.attrNames gruppen; # alphabetisch: Reihenfolge kommt aus "ordner" (01-, 02- ...)
  sortiert = lib.sort (a: b: gruppen.${a}.ordner < gruppen.${b}.ordner) gruppenNamen;
  github = "${e.githubSeite or "https://github.com/Vamous-dev/NixOS-Vamous"}/blob/main";

  artText = {
    befehl = "Befehl (tippst du ein, oder Knopf/Taste ruft ihn auf)";
    hintergrund = "läuft von selbst im Hintergrund";
    windows = "für den Windows-PC (läuft nicht unter NixOS)";
    intern = "Baustein, den andere Skripte benutzen";
  };
  artKurz = { befehl = "Befehl"; hintergrund = "Hintergrund"; windows = "Windows"; intern = "Baustein"; };

  original = s: if s.datei != null then s.datei else s.modul;

  readme = s: ''
    # ${s.n}

    **Was es macht:** ${s.was}

    **Wann es läuft:** ${s.wann}

    **Art:** ${artText.${s.art}}
  '' + lib.optionalString (s.art == "befehl" || s.start != null) ''

    **So startest du es** (im Terminal):

    ```
    ${if s.start != null then s.start else s.n}
    ```
  '' + ''

    **Original in der Config:** `~/nixos-config/${original s}`
    (auf GitHub: ${github}/${original s})
    ${lib.optionalString (s.modul != null) "\nDas Skript steht direkt in dieser .nix-Datei; suche dort nach \"${s.n}\"."}

    ---
    Die Datei(en) in diesem Ordner sind nur eine **Kopie zum Lesen**. Ändern bringt nichts:
    der Ordner wird bei jedem Update neu geschrieben. Eigene Skripte gehören nach
    `Dokumente/Mini-Programme` (Symbol „PC anpassen (Claude)“).
  '';

  zeile = s: "| [${s.n}](${gruppen.${s.g}.ordner}/${s.n}/README.md) | ${artKurz.${s.art}} | ${s.was} |";

  uebersicht = ''
    # Skripte: was läuft auf diesem PC?

    Hier liegen **alle Skripte deiner NixOS-Config**, nach Thema sortiert. Jedes hat einen
    eigenen Ordner mit einer `README.md`: was es macht, wann es läuft, wie du es startest.

    - **Befehl** = tippst du im Terminal ein (oder ein Knopf/eine Taste ruft ihn auf)
    - **Hintergrund** = läuft von selbst
    - **Baustein** = wird von anderen Skripten benutzt, startest du nicht selbst
    - **Windows** = gehört auf den Windows-PC

    Alles hier sind **Kopien zum Lesen**. Die echten Skripte stecken in `~/nixos-config`
    und werden mit `system-apply` gebaut. Dieser Ordner wird beim Anmelden und nach jedem
    Update frisch geschrieben (von Hand: `scripts-folder`). Eigene Dateien, die du hier
    ablegst, bleiben liegen. Deine eigenen kleinen Programme liegen in
    `Dokumente/Mini-Programme`.

    Alle Befehle mit Tastenkürzeln: `system-help` oder `~/nixos-config/COMMANDS.md`.
  '' + lib.concatMapStrings (g: ''

    ## ${gruppen.${g}.titel}

    | Skript | Art | Was es macht |
    |---|---|---|
    ${lib.concatMapStringsSep "\n" zeile (lib.filter (s: s.g == g) skripte)}
  '') sortiert;

  # Fertiger Ordner-Baum (READMEs + Kopien der Skript-Dateien aus der Config)
  baum = pkgs.runCommand "skripte-ordner" { } (''
    mkdir -p "$out"
    cp ${pkgs.writeText "README.md" uebersicht} "$out/README.md"
  '' + lib.concatMapStrings (s:
    let
      ordner = "$out/${gruppen.${s.g}.ordner}/${s.n}";
    in ''
      mkdir -p "${ordner}"
      touch "$out/${gruppen.${s.g}.ordner}/.automatisch"
      cp ${pkgs.writeText "README.md" (readme s)} "${ordner}/README.md"
    '' + (if s.datei != null then ''
      cp ${../. + "/${s.datei}"} "${ordner}/${baseNameOf s.datei}"
    '' else lib.optionalString (s.art == "befehl") ''
      echo ${lib.escapeShellArg s.n} > "${ordner}/.befehl"
    '')) skripte);

  aktualisieren = pkgs.writeShellApplication {
    name = "scripts-folder";
    runtimeInputs = with pkgs; [ coreutils findutils gnugrep xdg-user-dirs ];
    text = ''
      dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
      [ -n "$dok" ] && [ "$dok" != "$HOME" ] || dok="$HOME/Dokumente"
      ziel="$dok/Skripte"
      mkdir -p "$ziel"

      # Alte, automatisch angelegte Themen-Ordner weg (nur die mit Markierung;
      # was du selbst hier ablegst, bleibt)
      for d in "$ziel"/[0-9][0-9]-*/; do
        [ -e "$d.automatisch" ] || continue
        chmod -R u+w "$d" 2>/dev/null || true
        rm -rf "$d"
      done
      [ -e "$ziel/README.md" ] && chmod u+w "$ziel/README.md" && rm -f "$ziel/README.md"

      cp -r --no-preserve=mode,ownership ${baum}/. "$ziel/"

      # Befehle, die direkt in einer .nix-Datei stehen: fertige Fassung von diesem PC
      find "$ziel" -name .befehl -type f | while read -r marke; do
        ordner="$(dirname "$marke")"
        name="$(cat "$marke")"
        rm -f "$marke"
        pfad="$(command -v "$name" 2>/dev/null || true)"
        if [ -z "$pfad" ]; then
          printf '\n> Auf diesem PC ist das gerade nicht eingeschaltet (Schalter in einstellungen.nix).\n' >> "$ordner/README.md"
          continue
        fi
        echt="$(readlink -f "$pfad")"
        grep -Iq . "$echt" 2>/dev/null || continue # nur lesbare Skripte, keine Programme
        endung=""
        case "$(head -c 200 "$echt")" in
          *python*) endung=".py" ;;
          *bash*|*/sh*) endung=".sh" ;;
        esac
        cp "$echt" "$ordner/$name$endung"
      done

      # Nur zum Lesen
      find "$ziel"/[0-9][0-9]-* -type f -exec chmod 444 {} + 2>/dev/null || true
      chmod 444 "$ziel/README.md"
      echo "Skripte-Übersicht aktualisiert: $ziel"
    '';
  };

  # Hinweis beim Bauen, wenn ein Skript in werkzeuge/ nicht in der Liste steht
  bekannt = map (s: s.datei) (lib.filter (s: s.datei != null) skripte);
  inWerkzeuge = map (n: "werkzeuge/${n}") (lib.attrNames (lib.filterAttrs
    (n: t: t == "regular" && (lib.hasSuffix ".sh" n || lib.hasSuffix ".py" n))
    (builtins.readDir ../werkzeuge)));
  fehlend = lib.filter (d: !(lib.elem d bekannt)) inWerkzeuge;
in
lib.mkIf (e.skripteOrdner or true) {
  environment.systemPackages = [ aktualisieren ];

  warnings = lib.optional (fehlend != [ ])
    "Skripte-Ordner: diese Skripte fehlen in werkzeuge/skripte-liste.nix: ${lib.concatStringsSep ", " fehlend}";

  systemd.user.services.skripte-ordner = {
    description = "Dokumente/Skripte mit README je Skript aktualisieren";
    wantedBy = [ "default.target" ];
    after = [ "ordner-anlegen.service" ];
    serviceConfig.Type = "oneshot";
    # Damit command -v alle Befehle dieses PCs findet
    path = [ "/run/current-system/sw" ];
    script = "${aktualisieren}/bin/scripts-folder";
  };
}
