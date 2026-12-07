# ╔══════════════════════════════════════════════════════════════════════╗
# ║  GERÄT: Dell Latitude 5490 – Alltags-Laptop                          ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "laptop2"; # neutral, im Netzwerk/Bluetooth sichtbar

  desktop = "gnome"; # oder "kde", "cosmic" (zum Ausprobieren, siehe anleitung/15)

  grafikkarte = "intel";
  surface = false; # Microsoft Surface? (Touch-Treiber)
  laptop = true;
  intelKuehlung = true;
  bluetooth = true;
  logitech = true;
  nitrokey = true; # Nitrokey App 2 + pynitrokey
  drucker = true;
  razer = false; # Razer-Maus/Tastatur gekauft? Dann auf true (OpenRazer + Polychromatic)

  kernel = "neu";
  cpuScheduler = "standard";
  cachyosOptimierungen = false;
  cachyosZwischenspeicher = false;

  gaming = false;
  spieleEmulatoren = false; # Zelda-Emulatoren (Cemu, Ryubing, Eden), siehe anleitung/16
  sierraChart = false;
  windowsDualBoot = true;
  bootmenue = "systemd-boot"; # "grub", falls Windows im Startmenü fehlt

  monitore = [ ]; # leer = automatisch
  geraeteProgramme = [ ];
}
