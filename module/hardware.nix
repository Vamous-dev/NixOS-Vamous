# ──────────────────────────────────────────────────────────────────────
# Hardware-Unterstützung: Drucker, Scanner, Bluetooth, Sicherheitsschlüssel,
# Handys, Gamepads, Kühlung, Logitech, Headset.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  headsetAnzeige = pkgs.callPackage ../pakete/headset-anzeige { };
  e = einstellungen;
in
{
  # ─── Drucker: fast alle Hersteller ───
  services.printing.drivers = lib.mkIf e.drucker (with pkgs; [
    gutenprint gutenprintBin # sehr viele Modelle (Canon, Epson, HP, ...)
    hplip # HP
    brlaser brgenml1lpr brgenml1cupswrapper # Brother
    epson-escpr epson-escpr2 # Epson
    splix # Hauptmonitor / Xerox
    cnijfilter2 # Canon PIXMA/MAXIFY
    foo2zjs # viele günstige Laser (HP, Minolta, ...)
  ]);
  # Netzwerkdrucker automatisch finden (AirPrint/IPP Everywhere)
  services.printing.browsing = e.drucker;

  # ─── Scanner ───
  hardware.sane.extraBackends = lib.mkIf e.drucker (with pkgs; [
    sane-airscan # fast alle Netzwerk-Scanner ohne Treiber
    hplipWithPlugin # HP-Scanner
    epkowa # Epson-Scanner
  ]);
  services.ipp-usb.enable = e.drucker;

  # Headset-Symbol im Systembereich startet bei jeder Anmeldung (KDE)
  environment.etc."xdg/autostart/headset-anzeige.desktop" = lib.mkIf (e.headset && e.desktop != "gnome") {
    source = "${headsetAnzeige}/share/applications/headset-anzeige.desktop";
  }; # USB-Drucker/Scanner ohne Treiber

  # Bluetooth-Oberfläche ist in KDE und GNOME eingebaut (Symbol oben/unten rechts).

  # ─── Sicherheitsschlüssel: Nitrokey, YubiKey, Smartcards ───
  services.pcscd.enable = true;
  hardware.gpgSmartcards.enable = true;
  hardware.nitrokey.enable = true;
  services.udev.packages = with pkgs; [
    yubikey-personalization
    libu2f-host
    game-devices-udev-rules # Gamepads aller Hersteller
    libwacom # Grafiktabletts
  ] ++ lib.optionals e.headset [ headsetcontrol ];

  # ─── Handys (Android über USB, iPhone-Dateien) ───
  services.gvfs.enable = true;
  services.usbmuxd.enable = true;

  # ─── Alle verfügbaren Treiber/Firmware (für Geräte, die du später kaufst) ───
  hardware.enableAllFirmware = true;

  # ─── Gaming-Mäuse: Tasten/DPI/Beleuchtung (Logitech G, Steelseries, ...) per "Piper" ───
  services.ratbagd.enable = true;
  # Razer (nur bei Bedarf, braucht ein Kernel-Modul)
  hardware.openrazer = lib.mkIf e.razer {
    enable = true;
    users = [ e.benutzername ];
  };
  # Corsair-Maus/Tastatur: Tasten, DPI und Beleuchtung mit ckb-next (Symbol neben der Uhr)
  hardware.ckb-next.enable = e.corsair or false;

  # Grafiktabletts (Wacom usw.): libwacom (siehe udev-Pakete oben),
  # Einstellungen im Desktop unter "Grafiktablett".

  # ─── Gamepads (Xbox, PlayStation, Switch, Steam) ───
  hardware.steam-hardware.enable = true;
  hardware.uinput.enable = true;

  # ─── Intel-Kühlung: drosselt die CPU sanft statt hart bei 100 °C ───
  services.thermald.enable = e.intelKuehlung;
  services.power-profiles-daemon.enable = true;

  # ─── Logitech (Logitech-Tastatur usw.) ───
  hardware.logitech.wireless.enable = e.logitech;
  programs.solaar.enable = e.logitech;

  # ─── Laptop ───
  services.libinput.enable = true;
  services.logind.settings.Login.HandleLidSwitch = lib.mkIf e.laptop "suspend";
  services.upower.enable = true;

  environment.systemPackages =
    (with pkgs; [
      yubioath-flutter piper
      # Temperatur & Leistung (gegen Überhitzung des PC):
      lm_sensors # Befehl: sensors
      s-tui # Live-Anzeige von Temperatur, Takt, Leistung
      stress-ng # Belastungstest
    ])
    ++ lib.optionals e.razer [ pkgs.polychromatic ]
    ++ lib.optionals e.nitrokey [ pkgs.nitrokey-app2 pkgs.pynitrokey ]
    ++ lib.optionals (e.desktop == "gnome") [ pkgs.gnomeExtensions.vitals ]
    ++ lib.optionals e.headset [ pkgs.headsetcontrol ]
    ++ lib.optionals (e.headset && e.desktop == "gnome") [ pkgs.gnomeExtensions.headsetcontrol ]
    ++ lib.optionals (e.headset && e.desktop != "gnome") [ headsetAnzeige ]
    ++ lib.optionals e.drucker (if e.desktop == "kde" then [ pkgs.kdePackages.skanpage ] else [ pkgs.simple-scan ]);
}
