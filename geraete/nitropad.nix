# ╔══════════════════════════════════════════════════════════════════════╗
# ║  GERÄT: NitroPad NS51 (Dasharo-Firmware) – Trading-Laptop            ║
# ║  STABILITÄT VOR TEMPO: Hier wird gehandelt. Darum Langzeit-Kernel,   ║
# ║  kein Tuning, kein Gaming. Bitte nur bewusst ändern.                 ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "laptop1"; # neutral, im Netzwerk/Bluetooth sichtbar

  desktop = "gnome";

  grafikkarte = "intel";
  surface = false; # Microsoft Surface? (Touch-Treiber)
  laptop = true;
  intelKuehlung = true;
  bluetooth = true;
  logitech = true;
  nitrokey = true; # Nitrokey App 2 + pynitrokey
  drucker = true;
  razer = false; # Razer-Maus/Tastatur gekauft? Dann auf true (OpenRazer + Polychromatic)

  kernel = "lts";
  cpuScheduler = "standard";
  cachyosOptimierungen = false;
  cachyosZwischenspeicher = false;

  gaming = false;
  spieleEmulatoren = false; # Zelda-Emulatoren (Cemu, Ryubing, Eden), siehe anleitung/16
  hackerTools = false; # Trading-Gerät schlank halten
  programmFirewall = "aus"; # beim Handeln keine Rückfragen-Fenster
  sierraChart = true;
  windowsDualBoot = true;
  bootmenue = "systemd-boot"; # "grub", falls Windows im Startmenü fehlt

  monitore = [ ]; # leer = automatisch
  geraeteProgramme = [ ];
}
