# ╔══════════════════════════════════════════════════════════════════════╗
# ║  VORLAGE: PC (Desktop, Trading und Gaming)                              ║
# ║  Deine echten Geräte stehen in geraete/<name>.nix. Dieser Ordner ist ║
# ║  PRIVAT (nur auf deinem PC und in deiner ZIP, nie auf GitHub).       ║
# ║  Neues Gerät: diese Datei nach geraete/<name>.nix kopieren, anpassen,║
# ║  dann  ./einrichten.sh <name>                                         ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "pc"; # neutral, im Netzwerk/Bluetooth sichtbar

  # ─── OBERFLÄCHE ─── wähle eine:
  #   "plasma"  (gleich "kde") KDE Plasma: wie Windows, Leiste unten, Widgets (Uhren, Notiz, Wetter ...)
  #   "gnome"   GNOME: aufgeräumt, gut für Laptop, Touch und Stift
  #   "cosmic"  COSMIC: neu, Kacheln eingebaut (zum Ausprobieren)
  # Bequemer im Terminal:  desktop-switch plasma  /  desktop-switch gnome
  # Programme, Dateien und Einstellungen bleiben beim Wechsel erhalten.
  desktop = "kde";

  # ─── Hardware ───
  surface = false; # Microsoft Surface? (Touch-Treiber)
  intelKuehlung = true; # gegen Überhitzung bei Intel-CPUs
  bluetooth = true;
  logitech = true; # Logitech-Tastatur/Maus (Solaar)
  nitrokey = true; # Nitrokey App 2 + pynitrokey
  drucker = true;
  razer = false; # Razer-Maus/Tastatur? Dann auf true (OpenRazer + Polychromatic)
  corsair = false; # Corsair-Maus/Tastatur? Dann auf true (ckb-next)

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
  cachyosZwischenspeicher = true;

  # ─── Nutzung ───
  gaming = true; # Steam, Proton-GE, Lutris, Heroic, MangoHud, Gamemode, ...
  spieleEmulatoren = true; # Zelda-Emulatoren, siehe anleitung/16
  sierraChart = true;
  windowsDualBoot = true;
  bootmenue = "grub"; # "systemd-boot" geht auch

  # ─── Monitore ───
  # Erkannt am Monitornamen (Systemeinstellungen → Anzeige), nicht am Anschluss.
  # drehung: "normal", "left", "inverted", "right" (Hochformat). Leer [ ] = automatisch.
  # Beispiel:
  #   { name = "MONITOR-1"; aufloesung = "2560x1440"; hz = 144; x = 0; y = 0; drehung = "normal"; hdr = false; prioritaet = 1; vrr = "automatic"; }
  monitore = [ ];
  # Weitere Anordnungen (z.B. wenn ein Monitor fehlt), gleiche Schreibweise
  monitoreWeitere = [ ];

  # Programme nur für dieses Gerät (Namen wie bei weitereProgramme)
  geraeteProgramme = [ ];

  hackerTools = false; # Sicherheits-Werkzeuge wie Kali
  ventoy = false;
  ivpn = false;
  grafikkarte = "intel"; # "intel", "amd" oder "nvidia" (wird bei der Einrichtung erkannt)
  laptop = false;
}
