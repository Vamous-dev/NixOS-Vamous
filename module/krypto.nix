# ──────────────────────────────────────────────────────────────────────
# Bitcoin, Lightning, Monero, Hardware-Wallets – besonders abgesichert.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  wenn = bed: liste: lib.optionals bed liste;
  kaefig = e.walletsAbschotten && e.electrum;
in
{
  # USB-Freigaben für Hardware-Wallets (BitBox02, Jade, Trezor, Ledger)
  services.udev.packages =
    wenn e.bitbox [ pkgs.bitbox ]
    ++ [ pkgs.trezor-udev-rules pkgs.ledger-udev-rules ];
  # Die Jade spricht über eine serielle USB-Verbindung
  users.users.${e.benutzername}.extraGroups = wenn e.blockstreamGreen [ "dialout" ];

  environment.systemPackages =
    wenn e.bitbox [ pkgs.bitbox ]
    ++ wenn e.sparrow [ pkgs.sparrow ]
    ++ wenn (e.electrum && !kaefig) [ pkgs.electrum ]
    ++ wenn e.feather [ pkgs.feather ]
    ++ wenn e.moneroGui [ pkgs.monero-gui ];

  # Electrum im Firejail-Käfig: sieht nur seinen eigenen Ordner, nicht deine Dateien.
  # (Sparrow, Feather und BitBox laufen ohne Käfig: Firejail macht sie unzuverlässig.
  #  Die Blockstream App läuft als Flatpak ohnehin abgeschottet.)
  programs.firejail = lib.mkIf kaefig {
    enable = true;
    wrappedBinaries.electrum = {
      executable = "${pkgs.electrum}/bin/electrum";
      profile = "${pkgs.firejail}/etc/firejail/electrum.profile";
      desktop = "${pkgs.electrum}/share/applications/electrum.desktop";
    };
  };
}
