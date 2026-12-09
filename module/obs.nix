# ──────────────────────────────────────────────────────────────────────
# OBS fertig eingerichtet: Szene "Trading" (Hauptbildschirm, eingepasst,
# Desktop-Ton + Mikrofon), Szene "Capture-Karte" (Elgato), verlustfreie
# Aufnahme in den Ordner aus einstellungen.nix. Auf einem PC ohne Sierra Chart
# heißt die Szene "Screen", Aufnahme in hoher Qualität statt verlustfrei.
# Wird nur beim allerersten Start angelegt. Danach gehören die
# Einstellungen dir, OBS überschreibt nichts.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  handel = e.sierraChart or false;
  # Trading-PC: wie bisher 2560×1440, Szene "Trading". Andere PCs: Größe des Hauptmonitors
  # (prioritaet = 1), sehr große Monitore werden halb so groß aufgenommen.
  haupt = lib.findFirst (m: (m.prioritaet or 0) == 1) null (e.monitore or [ ]);
  masse = if handel || haupt == null then [ 2560 1440 ]
    else map lib.toInt (lib.splitString "x" haupt.aufloesung);
  breite = builtins.elemAt masse 0;
  hoehe = builtins.elemAt masse 1;
  halb = !handel && breite > 2560;
  ausBreite = if halb then breite / 2 else breite;
  ausHoehe = if halb then hoehe / 2 else hoehe;
  name = if handel then "Trading" else "Screen";
  # Szene für die Elgato-Capture-Karte nur, wenn es eine gibt
  capture = (e.elgato or false) || (e.tradeAufnahmeEmpfaenger or false);
  # VAAPI (Intel/AMD). NVIDIA: x264 (läuft immer, NVENC bräuchte ein eigenes OBS mit CUDA)
  encoder = if lib.hasPrefix "nvidia" (e.grafikkarte or "") then "x264" else "obs_vaapi";

  quelle = id: name: settings: { inherit id name settings; uuid = ""; enabled = true; volume = 1.0; muted = false; flags = 0; };
  element = id: name: {
    inherit name id;
    visible = true; locked = false;
    pos = { x = 0.0; y = 0.0; }; scale = { x = 1.0; y = 1.0; }; rot = 0.0; align = 5;
    bounds_type = 2; # "In Rahmen einpassen": alles sichtbar, nichts abgeschnitten
    bounds_align = 0;
    bounds = { x = 1.0 * breite; y = 1.0 * hoehe; };
  };
  szene = name: elemente: quelle "scene" name { id_counter = builtins.length elemente; items = elemente; custom_size = false; };

  szenen = builtins.toJSON {
    inherit name;
    current_scene = name;
    current_program_scene = name;
    scene_order = [ { inherit name; } ] ++ lib.optional capture { name = "Capture-Karte"; };
    DesktopAudioDevice1 = quelle "pulse_output_capture" "Desktop-Ton" { device_id = "default"; };
    AuxAudioDevice1 = quelle "pulse_input_capture" "Mikrofon" { device_id = "default"; };
    sources = [ (szene name [ ((element 1 "Hauptbildschirm") // { id = 1; }) ]) ]
      ++ lib.optional capture (szene "Capture-Karte" [ ((element 1 "Elgato Capture-Karte") // { id = 1; }) ])
      ++ [ (quelle "pipewire-screen-capture-source" "Hauptbildschirm" { ShowCursor = true; }) ]
      ++ lib.optional capture (quelle "v4l2_input" "Elgato Capture-Karte" { });
    groups = [ ];
    transitions = [ ];
  };

  profil = ''
    [General]
    Name=${name}

    [Video]
    BaseCX=${toString breite}
    BaseCY=${toString hoehe}
    OutputCX=${toString ausBreite}
    OutputCY=${toString ausHoehe}
    FPSCommon=60

    [Output]
    Mode=Simple

    [SimpleOutput]
    FilePath=ORDNER
    RecQuality=${if handel then "Lossless" else "HQ"}
    RecFormat2=mkv
    StreamEncoder=${encoder}
    RecEncoder=${encoder}

    [Audio]
    SampleRate=48000
    ChannelSetup=Stereo
  '';

  global = ''
    [General]
    FirstRun=true

    [Basic]
    Profile=${name}
    ProfileDir=${name}
    SceneCollection=${name}
    SceneCollectionFile=${name}
  '';

  einrichten = pkgs.writeShellApplication {
    name = "obs-einrichten";
    runtimeInputs = with pkgs; [ coreutils gnused ];
    text = ''
      cfg="$HOME/.config/obs-studio"
      if [[ -e "$cfg/basic/scenes/${name}.json" ]]; then exit 0; fi   # nie überschreiben
      # shellcheck disable=SC2088
      ordner=${lib.escapeShellArg e.obsAufnahmeOrdner}
      ordner="''${ordner/#\~/$HOME}"
      mkdir -p "$cfg/basic/scenes" "$cfg/basic/profiles/${name}" "$HOME/Videos/OBS"
      mkdir -p "$ordner" 2>/dev/null || ordner="$HOME/Videos/OBS"
      cat > "$cfg/basic/scenes/${name}.json" <<'JSON'
      ${szenen}
      JSON
      sed 's|^FilePath=ORDNER$|FilePath='"$ordner"'|' > "$cfg/basic/profiles/${name}/basic.ini" <<'INI'
      ${profil}
      INI
      [[ -e "$cfg/global.ini" ]] || cat > "$cfg/global.ini" <<'INI'
      ${global}
      INI
      sed -i 's/^ *//' "$cfg/basic/profiles/${name}/basic.ini" "$cfg/global.ini"
    '';
  };
in
lib.mkIf e.aufnahme {
  environment.systemPackages = [ einrichten ];
  systemd.user.services.obs-einrichten = {
    description = "OBS beim ersten Mal fertig einrichten";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${einrichten}/bin/obs-einrichten";
    };
  };
}
