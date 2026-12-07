# ╔══════════════════════════════════════════════════════════════════════╗
# ║  GERÄT: Intel NUC 13 (i7-1360P, Iris Xe) – Trading- und Gaming-PC   ║
# ║  Alles hier gilt NUR für dieses Gerät.                               ║
# ║  Jeden Schalter aus einstellungen.nix kannst du hier überschreiben,  ║
# ║  z.B.  discord = true;                                               ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "pc"; # neutral, im Netzwerk/Bluetooth sichtbar

  # ─── Desktop ─── "kde" (wie Windows) oder "gnome" (wie macOS/Tablet)
  desktop = "kde";

  # ─── Hardware ───
  surface = false; # Microsoft Surface? (Touch-Treiber)
  intelKuehlung = true; # gegen Überhitzung (der NUC wird sehr heiß)
  bluetooth = true; # Kopfhörer usw. (BlueBuilt-Maus läuft per USB-Empfänger/Kabel, ohne Koppeln)
  logitech = true; # MX Keys Mini (Solaar)
  nitrokey = true; # Nitrokey App 2 + pynitrokey
  drucker = true;
  razer = false; # Razer-Maus/Tastatur gekauft? Dann auf true (OpenRazer + Polychromatic)

  # ─── Geschwindigkeit (CachyOS) ───
  # kernel:  "cachyos" = schnellster Kernel von CachyOS
  #          "zen"     = Plan B: fast genauso schnell, kommt direkt von NixOS.
  #                      (Fehlt der CachyOS-Kernel einmal, wird Zen automatisch genommen.)
  #          "neu"     = neuester normaler Linux-Kernel
  #          "lts"     = Langzeit-Kernel, am stabilsten
  kernel = "cachyos";
  # cpuScheduler:  "bore"     = CachyOS-Standard, sehr flüssig (nur mit kernel = "cachyos", sonst "lavd")
  #                "lavd"     = CachyOS-Gaming-Scheduler (sched-ext)
  #                "bpfland"  = CachyOS-Desktop-Scheduler (sched-ext)
  #                "standard" = normaler Linux-Scheduler
  cpuScheduler = "bore";
  # Alle übrigen CachyOS-Optimierungen (Speicher, Festplatte, ntsync, Audio, ...), Liste: anleitung/09
  cachyosOptimierungen = true;
  # Fertig gebaute CachyOS-Kernel herunterladen statt ca. 1 Std. selbst bauen.
  # (Quelle: Zwischenspeicher des Projekts nix-cachyos-kernel, siehe anleitung/09)
  cachyosZwischenspeicher = true;

  # ─── Nutzung ───
  gaming = true; # Steam, Proton-GE, Lutris, Heroic, MangoHud, Gamemode, ...
  # Zelda-Emulatoren: Cemu (Wii U, Breath of the Wild), Ryubing + Eden (Switch,
  # Tears of the Kingdom). Nur die Programme, eigene Spiele: anleitung/16-emulatoren.md
  spieleEmulatoren = true;
  sierraChart = true;
  windowsDualBoot = true;
  # Windows hat auf dem NUC eine eigene Boot-Partition (nvme0n1p1),
  # NixOS nutzt die 4-GB-Partition nvme0n1p7. GRUB findet Windows trotzdem.
  bootmenue = "grub";

  # ─── Monitore (genau wie in CachyOS eingestellt) ───
  # Erkannt am Monitornamen, nicht am Anschluss: Umstecken ist also egal.
  # drehung: "normal", "left", "inverted", "right" (Hochformat)
  # vrr (Adaptive Sync): "never" beim Samsung, sonst flackert die Helligkeit (bekannter KDE-Fehler)
  # Hinweis: Das Samsung LC34G55T kann eigentlich 3440×1440 bis 165 Hz.
  # Hier steht es bewusst auf 2560×1440 @ 60 Hz wie bisher.
  monitore = [
    { name = "LC34G55T"; aufloesung = "2560x1440"; hz = 60; x = 0; y = 0; drehung = "normal"; hdr = false; prioritaet = 1; vrr = "never"; } # HDR aus: Panel kann nur 250 Nits, und KDE hat mit Intel-Grafik einen Fehler (zu dunkel)
    { name = "Elgato"; aufloesung = "2560x1440"; hz = 120; x = 0; y = 1440; drehung = "normal"; hdr = false; prioritaet = 2; vrr = "never"; } # Capture-Karte (durchgeschleift)
    { name = "VG27AQL5A"; aufloesung = "2560x1440"; hz = 144; x = 2560; y = 320; drehung = "right"; hdr = false; prioritaet = 3; vrr = "automatic"; } # ASUS hochkant rechts
  ];

  # Nur 2 Monitore (ASUS nicht angeschlossen): Samsung breit oben, Elgato darunter, leicht nach rechts.
  # hz = 0: Bildrate, die der Samsung selbst empfiehlt. Kennst du den Wert (Systemeinstellungen →
  # Anzeige → Bildwiederholrate), trag ihn hier ein.
  monitoreWeitere = [
    [
      { name = "LC34G55T"; aufloesung = "3440x1440"; hz = 0; x = 0; y = 0; drehung = "normal"; hdr = false; prioritaet = 1; vrr = "never"; }
      { name = "Elgato"; aufloesung = "2560x1440"; hz = 120; x = 530; y = 1440; drehung = "normal"; hdr = false; prioritaet = 2; vrr = "never"; }
    ]
  ];

  # Programme nur für dieses Gerät (Namen wie bei weitereProgramme)
  geraeteProgramme = [ ];

  # ─── Einsteiger-sicher (deine Entscheidung vom 04.12.2026) ───
  # Auf dem Trading-PC aus. Bei Bedarf einfach wieder auf true setzen.
  hackerTools = false; # Sicherheits-Werkzeuge wie Kali
  ventoy = false; # enthält ungeprüfte Teile
  ivpn = false; # Proton VPN und Mullvad bleiben
  grafikkarte = "intel"; # "intel", "amd" oder "nvidia" (wird bei der Einrichtung erkannt)
  laptop = false;
}
