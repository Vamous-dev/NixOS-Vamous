# Beispiel ohne private Daten. Wird benutzt, wenn  persoenlich.nix  fehlt
# (z.B. in einer öffentlichen Kopie dieses Repositorys).
# Eigene Version anlegen:  cp persoenlich-beispiel.nix persoenlich.nix
{
  braveStartseite = ""; # z. B. "https://www.tradingview.com", leer = Brave-Standard
  browserStartseiten = [ "https://search.nixos.org/packages" ];
  lesezeichen = [
    { name = "Proton Mail"; url = "https://mail.proton.me"; }
    { name = "TradingView"; url = "https://www.tradingview.com"; }
    { name = "NixOS-Programme suchen"; url = "https://search.nixos.org/packages"; }
  ];
  webApps = [ ];
}
