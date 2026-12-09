# ╔══════════════════════════════════════════════════════════════════════╗
# ║  VORLAGE: Laptop                                                        ║
# ║  Deine echten Geräte stehen in geraete/<name>.nix. Dieser Ordner ist ║
# ║  PRIVAT (nur auf deinem PC und in deiner ZIP, nie auf GitHub).       ║
# ║  Neues Gerät: diese Datei nach geraete/<name>.nix kopieren, anpassen,║
# ║  dann  ./einrichten.sh <name>                                         ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "laptop"; # neutral, im Netzwerk/Bluetooth sichtbar

  # ─── OBERFLÄCHE ─── wähle eine:
  #   "plasma"  (gleich "kde") KDE Plasma: wie Windows, Leiste unten, Widgets (Uhren, Notiz, Wetter ...)
  #   "gnome"   GNOME: aufgeräumt, gut für Laptop, Touch und Stift
  #   "cosmic"  COSMIC: neu, Kacheln eingebaut (zum Ausprobieren)
  # Bequemer im Terminal:  desktop-switch plasma  /  desktop-switch gnome
  # Programme, Dateien und Einstellungen bleiben beim Wechsel erhalten.
  desktop = "gnome";

  grafikkarte = "intel";
  surface = false; # Microsoft Surface? (Touch-Treiber)
  laptop = true;
  intelKuehlung = true;
  bluetooth = true;
  logitech = true;
  nitrokey = true; # Nitrokey App 2 + pynitrokey
  drucker = true;
  razer = false;
  corsair = false; # Corsair-Maus/Tastatur? Dann auf true (ckb-next)

  kernel = "neu";
  cpuScheduler = "standard";
  cachyosOptimierungen = false;
  cachyosZwischenspeicher = false;

  gaming = false;
  spieleEmulatoren = false;
  sierraChart = false;
  windowsDualBoot = true;
  bootmenue = "systemd-boot"; # "grub", falls Windows im Startmenü fehlt

  monitore = [ ]; # leer = automatisch
  geraeteProgramme = [ ];
}
