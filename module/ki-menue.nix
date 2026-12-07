# ──────────────────────────────────────────────────────────────────────
# KI-Menü: alle KI-Assistenten an einer Stelle (Dock-Symbol „KI“; GNOME: oben rechts).
#   Claude      – echte App (claudeDesktop)
#   Lumo        – echte App von Proton (lumoApp)
#   ChatGPT     – offizielle App von OpenAI (chatgptApp, braucht Konto).
#   ChatGPT „ohne Konto“ – dasselbe im KI-Fenster: Fragen ohne Anmeldung.
#   Perplexity, Grok, Z.ai – gibt es nicht als offizielle Linux-App. Sie öffnen
#                 sich im „KI-Fenster“: ein kleines eigenes Fenster (WebKit, wie
#                 Safari) mit EIGENEM Profil. Kein Brave, kein Brave-Verlauf,
#                 Logins bleiben gespeichert.
# Läuft nichts im Hintergrund, bevor du klickst. Befehl: ki-app open <name>
# HIER MUSST DU NICHTS ÄNDERN. Welche KIs: kiListe in einstellungen.nix.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  an = e.kiMenue or true;
  kde = e.desktop == "kde";
  gnome = e.desktop == "gnome";
  proton = e.protonMenue or true;
  lumoApp = proton && (e.lumoApp or true);
  chatgptApp = e.chatgptApp or true;

  # Bekannte KIs. Das Menü zeigt das echte Logo (Symbol der App bzw. Logo der
  # Seite, einmal geholt). Zeichen + Farbe sind nur der Ersatz, solange es fehlt.
  bekannt = {
    claude     = { name = "Claude";     url = "https://claude.ai/";             domains = [ "claude.ai" "anthropic.com" ];  zeichen = "✳"; farbe = "#D97757"; app = lib.optionalString (e.claudeDesktop or false) "claude-desktop-starten"; };
    lumo       = { name = "Lumo";       url = "https://lumo.proton.me/";        domains = [ "proton.me" ];                   zeichen = "✦"; farbe = "#8A5CF6"; app = if lumoApp then "lumo-desktop" else lib.optionalString proton "proton-app lumo"; };
    chatgpt    = { name = "ChatGPT";    url = "https://chatgpt.com/";           domains = [ "chatgpt.com" "openai.com" "oaistatic.com" "oaiusercontent.com" ]; zeichen = "◎"; farbe = "#10A37F"; app = lib.optionalString chatgptApp "chatgpt"; };
    chatgpt-gast = { name = "ChatGPT";  url = "https://chatgpt.com/";           domains = [ "chatgpt.com" "openai.com" "oaistatic.com" "oaiusercontent.com" ]; zeichen = "◎"; farbe = "#10A37F"; app = ""; hinweis = "ohne Konto"; symbolApp = "chatgpt"; };
    perplexity = { name = "Perplexity"; url = "https://www.perplexity.ai/";     domains = [ "perplexity.ai" ];               zeichen = "✲"; farbe = "#20808D"; app = ""; };
    grok       = { name = "Grok";       url = "https://grok.com/";              domains = [ "grok.com" "x.ai" "x.com" ];     zeichen = "Gk"; farbe = "#5A5F66"; app = ""; };
    zai        = { name = "Z.ai";       url = "https://chat.z.ai/";             domains = [ "z.ai" ];                        zeichen = "Z"; farbe = "#3B5BDB"; app = ""; };
    # Weitere, die du einfach in kiListe schreiben kannst:
    gemini     = { name = "Gemini";     url = "https://gemini.google.com/app";  domains = [ "gemini.google.com" "google.com" ]; zeichen = "◆"; farbe = "#4F7DF3"; app = ""; };
    mistral    = { name = "Le Chat";    url = "https://chat.mistral.ai/";       domains = [ "mistral.ai" ];                  zeichen = "M"; farbe = "#F26B1D"; app = ""; };
    deepseek   = { name = "DeepSeek";   url = "https://chat.deepseek.com/";     domains = [ "deepseek.com" ];                zeichen = "D"; farbe = "#4D6BFE"; app = ""; };
    copilot    = { name = "Copilot";    url = "https://copilot.microsoft.com/"; domains = [ "copilot.microsoft.com" "microsoft.com" "bing.com" ]; zeichen = "Co"; farbe = "#0F6CBD"; app = ""; };
  };

  # Echte Logos, fest mitgeliefert (pakete/ki-logos.nix): Symbolname nixos-ki-logo-<name>
  kiLogos = pkgs.callPackage ../pakete/ki-logos.nix { };
  logoFuer = id: let basis = lib.removeSuffix "-gast" id; in
    lib.optionalString (lib.elem basis kiLogos.namen) "nixos-ki-logo-${basis}";
  bekanntMitHinweis = lib.mapAttrs (id: k: { hinweis = ""; logo = logoFuer id; } // k) bekannt;

  # Eigener Eintrag: { name = "Mistral"; url = "https://chat.mistral.ai/"; }
  # (zeichen und farbe gehen auch, sonst Anfangsbuchstabe in Blau)
  klein = s: lib.toLower (lib.replaceStrings [ " " "." "_" ] [ "-" "" "-" ] s);
  eintragAus = x:
    if builtins.isString x then
      (if bekannt ? ${x} then bekanntMitHinweis.${x} // { id = x; }
       else throw "kiListe: \"${x}\" kenne ich nicht. Bekannt: ${lib.concatStringsSep ", " (lib.attrNames bekannt)}. Eigene so: { name = \"Name\"; url = \"https://...\"; }")
    else
      let
        h = lib.head (lib.splitString "/" (lib.removePrefix "https://" x.url));
        ohneWww = lib.removePrefix "www." h;
      in
      assert lib.assertMsg (x ? name && x ? url && lib.hasPrefix "https://" x.url)
        "kiListe: eigener Eintrag braucht name und url (mit https://), z. B. { name = \"Mistral\"; url = \"https://chat.mistral.ai/\"; }";
      {
        id = klein x.name;
        inherit (x) name url;
        domains = [ ohneWww ];
        zeichen = x.zeichen or (lib.toUpper (lib.substring 0 1 x.name));
        farbe = x.farbe or "#5B7CFA";
        app = "";
        hinweis = x.hinweis or "";
        logo = "";
      };
  # „ChatGPT ohne Konto“ nur zusätzlich zur App (ohne App ist ChatGPT schon das Fenster)
  kis = lib.filter (k: k.id != "chatgpt-gast" || chatgptApp)
    (map eintragAus (e.kiListe or [ "claude" "lumo" "chatgpt" "chatgpt-gast" "perplexity" "grok" "zai" ]));
  liste = pkgs.writeText "ki-liste.json" (builtins.toJSON { inherit kis; });

  # Das schlanke KI-Fenster (ein Programm für alle KIs, eigenes Profil)
  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  kiFenster = pkgs.stdenv.mkDerivation {
    pname = "ki-fenster";
    version = "1";
    dontUnpack = true;
    nativeBuildInputs = with pkgs; [ wrapGAppsHook4 gobject-introspection ];
    buildInputs = with pkgs; [
      gtk4 webkitgtk_6_0 glib-networking libnotify
      # Ton (Vorlesen) und Spracheingabe
      gst_all_1.gstreamer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good
      gst_all_1.gst-plugins-bad gst_all_1.gst-libav
    ];
    installPhase = ''
      install -Dm755 ${../werkzeuge/ki-fenster.py} $out/bin/ki-fenster
      substituteInPlace $out/bin/ki-fenster --replace-fail "#!/usr/bin/env python3" "#!${python}/bin/python3"
    '';
    meta.mainProgram = "ki-fenster";
  };

  kiApp = pkgs.runCommand "ki-app" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir -p $out/bin
    makeWrapper ${pkgs.python3}/bin/python3 $out/bin/ki-app \
      --add-flags "-I ${../pakete/ki-menue/ki-app.py}" \
      --set KI_LISTE ${liste} \
      --suffix PATH : ${lib.makeBinPath [ kiFenster pkgs.procps pkgs.libnotify ]}
  '';

  symbol = k: pkgs.writeText "ki-${k.id}.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
      <rect x="4" y="4" width="56" height="56" rx="16" fill="${k.farbe}"/>
      <text x="32" y="${if builtins.stringLength k.zeichen > 1 then "41" else "44"}" text-anchor="middle" fill="#FFFFFF"
        font-family="sans-serif" font-weight="bold" font-size="${if builtins.stringLength k.zeichen > 1 then "26" else "32"}">${k.zeichen}</text>
    </svg>
  '';
  # Startmenü-Einträge nur für die KIs im Fenster (echte Apps haben ihren eigenen)
  imFenster = lib.filter (k: k.app == "" && !(k.id == "lumo" && proton)) kis;
  eintraege = pkgs.runCommand "ki-eintraege" { } (''
    install -Dm644 ${../pakete/ki-menue/ui/symbol.svg} $out/share/icons/hicolor/scalable/apps/nixos-ki-menue-netz.svg
    # Dock-Symbol „KI“: öffnet das Menü als kleines Fenster (KDE), nochmal klicken schließt es
    install -Dm644 /dev/stdin $out/share/applications/ki-apps.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=KI
    GenericName=Alle KI-Assistenten
    Exec=${kiApp}/bin/ki-app menu
    Icon=nixos-ki-menue-netz
    Categories=Utility;
    Keywords=ki;ai;chat;claude;lumo;chatgpt;perplexity;grok;
    StartupWMClass=plasmawindowed
    ENDE
  '' + lib.concatMapStrings (k: ''
    install -Dm644 ${symbol k} $out/share/icons/hicolor/scalable/apps/nixos-ki-${k.id}.svg
    install -Dm644 /dev/stdin $out/share/applications/nixos-ki-${k.id}.desktop <<'ENDE'
    [Desktop Entry]
    Type=Application
    Name=${k.name}${lib.optionalString (k.hinweis != "") " (${k.hinweis})"}
    Comment=KI im eigenen schlanken Fenster, getrennt von Brave
    Exec=${kiApp}/bin/ki-app open ${k.id}
    Icon=${if k.logo != "" then k.logo else "nixos-ki-${k.id}"}
    Categories=Office;Utility;
    StartupWMClass=org.nixosconfig.KiFenster
    ENDE
  '') imFenster);

  plasmoid = pkgs.runCommand "ki-menue" { } ''
    ziel=$out/share/plasma/plasmoids/org.nixosconfig.ki
    mkdir -p $ziel/contents/ui $ziel/contents/config
    cp ${../pakete/ki-menue}/metadata.json $ziel/metadata.json
    cp ${../pakete/ki-menue}/ui/*.qml $ziel/contents/ui/
    cp ${../pakete/ki-menue}/config/main.xml $ziel/contents/config/main.xml
  '';
in
lib.mkIf an {
  environment.systemPackages = [ kiFenster kiApp eintraege kiLogos ]
    ++ lib.optional chatgptApp pkgs.chatgpt
    ++ lib.optional kde plasmoid
    ++ lib.optional gnome (pkgs.callPackage ../pakete/ki-menue-gnome { });
}
