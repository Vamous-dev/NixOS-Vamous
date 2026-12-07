# ──────────────────────────────────────────────────────────────────────
# Echte Logos fürs KI-Menü (ChatGPT, Perplexity, Grok, Z.ai ...).
# Die Bilder liegen NICHT in diesem Repo: sie werden beim Bauen aus der
# Symbol-Sammlung „dashboard-icons“ (github.com/homarr-labs/dashboard-icons,
# feste Version, per Prüfsumme gesichert) geladen und als PNG ins System
# gelegt (Symbolname nixos-ki-logo-<name>). Die Logos gehören ihren Firmen.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, fetchurl, runCommand, librsvg, imagemagick }:
let
  version = "a3b1928ca23eb004d33577c7473474aeb0d58bef";
  # name im KI-Menü = { datei aus der Sammlung; Prüfsumme; kachel = Hintergrund (sonst keiner) }
  logos = {
    claude     = { datei = "claude-ai";         hash = "sha256-nmYj6cA0YsUfDPcfJOOL7I5uG5MJI2PmPfWApvCk2+A="; };
    lumo       = { datei = "proton-lumo";       hash = "sha256-s5OZlFQ80WpX1o9cPQfC/7CsMNR18ei6mGT5+pmpE1U="; };
    chatgpt    = { datei = "chatgpt";           hash = "sha256-Wo2tKGTMHIEJ6650vqRH3y8wuXi9rVZ0kkfEBuHLIic="; };
    perplexity = { datei = "perplexity";        hash = "sha256-g1PzqyCCLxqTMiSw6jLMOfDDLVdA9K+MJUsPQY4KOnA="; };
    grok       = { datei = "grok-dark";         hash = "sha256-gFZ/7+jwo4vhsXivRzS53BgEfO2B5Pgecg3ufbhOxEM="; kachel = "#000000"; };
    zai        = { datei = "z-ai";              hash = "sha256-nNcDPbZ24k8t1wa9FFITZ7C7aDf5tV5P6BBnAwBWCaQ="; };
    gemini     = { datei = "google-gemini";     hash = "sha256-zaLfZjHV+iJ94/oE7XjPNU+RC6kqnwhudFVlXBCtnQk="; };
    mistral    = { datei = "mistral-ai";        hash = "sha256-3JaKCraQqMBlvc3Dtsx+Ct9Rxc48j2f9J1x3fcQAkRc="; };
    deepseek   = { datei = "deepseek";          hash = "sha256-5VY3Pz1APOyQxWsZJApX4n1Qby570CT7GtZTVDNisbc="; };
    copilot    = { datei = "microsoft-copilot"; hash = "sha256-HNcnaDsmiH7AJH8XH1PnPGbp63gUyaSgWaro0kUwf5U="; };
  };
  quelle = l: fetchurl {
    url = "https://raw.githubusercontent.com/homarr-labs/dashboard-icons/${version}/svg/${l.datei}.svg";
    inherit (l) hash;
  };
in
(runCommand "ki-logos" { nativeBuildInputs = [ librsvg imagemagick ]; } (''
  ziel=$out/share/icons/hicolor/256x256/apps
  mkdir -p $ziel
'' + lib.concatStrings (lib.mapAttrsToList (name: l:
  if l ? kachel then ''
    rsvg-convert -w 176 -h 176 -a ${quelle l} -o logo.png
    magick -size 256x256 xc:none -fill '${l.kachel}' -draw "roundrectangle 8,8 247,247 56,56" kachel.png
    magick kachel.png logo.png -gravity center -composite $ziel/nixos-ki-logo-${name}.png
  '' else ''
    rsvg-convert -w 256 -h 256 -a ${quelle l} -o logo.png
    magick logo.png -background none -gravity center -extent 256x256 $ziel/nixos-ki-logo-${name}.png
  '') logos))) // { namen = lib.attrNames logos; }
