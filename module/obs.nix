# ──────────────────────────────────────────────────────────────────────
# OBS fertig eingerichtet: Szene "Trading" (Hauptbildschirm, eingepasst,
# Desktop-Ton + Mikrofon), Szene "Capture-Karte" (Elgato), verlustfreie
# Aufnahme in den Ordner aus einstellungen.nix.
# Wird nur beim allerersten Start angelegt. Danach gehören die
# Einstellungen dir, OBS überschreibt nichts.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  breite = 2560; # ASUS VG27AQL5A (Hauptbildschirm)
  hoehe = 1440;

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
    name = "Trading";
    current_scene = "Trading";
    current_program_scene = "Trading";
    scene_order = [ { name = "Trading"; } { name = "Capture-Karte"; } ];
    DesktopAudioDevice1 = quelle "pulse_output_capture" "Desktop-Ton" { device_id = "default"; };
    AuxAudioDevice1 = quelle "pulse_input_capture" "Mikrofon" { device_id = "default"; };
    sources = [
      (szene "Trading" [ ((element 1 "Hauptbildschirm") // { id = 1; }) ])
      (szene "Capture-Karte" [ ((element 1 "Elgato Capture-Karte") // { id = 1; }) ])
      (quelle "pipewire-screen-capture-source" "Hauptbildschirm" { ShowCursor = true; })
      (quelle "v4l2_input" "Elgato Capture-Karte" { })
    ];
    groups = [ ];
    transitions = [ ];
  };

  profil = ''
    [General]
    Name=Trading

    [Video]
    BaseCX=${toString breite}
    BaseCY=${toString hoehe}
    OutputCX=${toString breite}
    OutputCY=${toString hoehe}
    FPSCommon=60

    [Output]
    Mode=Simple

    [SimpleOutput]
    FilePath=ORDNER
    RecQuality=Lossless
    RecFormat2=mkv
    StreamEncoder=obs_vaapi
    RecEncoder=obs_vaapi

    [Audio]
    SampleRate=48000
    ChannelSetup=Stereo
  '';

  global = ''
    [General]
    FirstRun=true

    [Basic]
    Profile=Trading
    ProfileDir=Trading
    SceneCollection=Trading
    SceneCollectionFile=Trading
  '';

  einrichten = pkgs.writeShellApplication {
    name = "obs-einrichten";
    runtimeInputs = with pkgs; [ coreutils gnused ];
    text = ''
      cfg="$HOME/.config/obs-studio"
      if [[ -e "$cfg/basic/scenes/Trading.json" ]]; then exit 0; fi   # nie überschreiben
      # shellcheck disable=SC2088
      ordner=${lib.escapeShellArg e.obsAufnahmeOrdner}
      ordner="''${ordner/#\~/$HOME}"
      mkdir -p "$cfg/basic/scenes" "$cfg/basic/profiles/Trading" "$HOME/Videos/OBS"
      mkdir -p "$ordner" 2>/dev/null || ordner="$HOME/Videos/OBS"
      cat > "$cfg/basic/scenes/Trading.json" <<'JSON'
      ${szenen}
      JSON
      sed 's|^FilePath=ORDNER$|FilePath='"$ordner"'|' > "$cfg/basic/profiles/Trading/basic.ini" <<'INI'
      ${profil}
      INI
      [[ -e "$cfg/global.ini" ]] || cat > "$cfg/global.ini" <<'INI'
      ${global}
      INI
      sed -i 's/^ *//' "$cfg/basic/profiles/Trading/basic.ini" "$cfg/global.ini"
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
