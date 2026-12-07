# ╔══════════════════════════════════════════════════════════════════════╗
# ║  GERÄT: Microsoft Surface Studio – Touch-Bildschirm                  ║
# ║  Touch funktioniert über den linux-surface-Kernel + iptsd,           ║
# ║  dieselben Treiber, die auch Nobara mitbringt.                       ║
# ║  ACHTUNG: Dieser Kernel wird beim ersten Mal auf dem Gerät gebaut    ║
# ║  (1–2 Stunden). Danach geht es schnell.                              ║
# ╚══════════════════════════════════════════════════════════════════════╝
{
  computername = "studio"; # neutral, im Netzwerk/Bluetooth sichtbar

  desktop = "gnome"; # GNOME ist am besten für Touch und Stift

  # Surface Studio 1 und 2: GTX 9xx/10xx → "nvidia-alt"
  # Surface Studio 2+: RTX 3060 → "nvidia"
  grafikkarte = "nvidia-alt";
  surface = true;
  laptop = false;
  intelKuehlung = true;
  bluetooth = true;
  logitech = true;
  nitrokey = true;
  drucker = true;
  razer = false;

  kernel = "neu"; # wird beim Surface durch den Surface-Kernel ersetzt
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
