# ──────────────────────────────────────────────────────────────────────
# Browser-Richtlinien: Lesezeichen, Brave "vergisst alles", kein Tracking.
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ lib, einstellungen, ... }:
let
  e = einstellungen;

  lesezeichen = [
    { toplevel_name = "Meine Lesezeichen"; }
  ] ++ e.lesezeichen;

  ublock = "cjpalhdlnbpafiamejdnhcphjbkeiagm";

  # Gilt für alle Chromium-Browser (Brave, Helium)
  gemeinsam = {
    ManagedBookmarks = lesezeichen;
    BookmarkBarEnabled = true;
    MetricsReportingEnabled = false;
    PasswordManagerEnabled = false; # Passwörter gehören in Proton Pass / Bitwarden
    AutofillCreditCardEnabled = false;
    BlockThirdPartyCookies = true;
  } // lib.optionalAttrs e.dnsVerschluesselung {
    # Browser nutzt das verschlüsselte System-DNS (statt eigenem oder dem des Routers)
    DnsOverHttpsMode = "off";
    BuiltInDnsClientEnabled = false;
  } // lib.optionalAttrs (e.browserErweiterungen != [ ]) {
    # Erweiterungen fest installieren (Updates kommen automatisch)
    ExtensionInstallForcelist = map (x: "${x.id};https://clients2.google.com/service/update2/crx") e.browserErweiterungen;
  } // {
    # uBlock Origin (in Helium eingebaut): zusätzlich Cookie-Hinweise und Störendes ausblenden.
    "3rdparty".extensions.${ublock}.toOverwrite.filterLists = [
      "user-filters" "ublock-filters" "ublock-badware" "ublock-privacy" "ublock-quick-fixes"
      "ublock-unbreak" "easylist" "easyprivacy" "urlhaus-1" "plowe-0"
      "fanboy-cookiemonster" "ublock-cookies-easylist" "ublock-annoyances" "easylist-annoyances"
    ];
  };

  brave = gemeinsam // {
    BraveRewardsDisabled = true;
    BraveWalletDisabled = true;
    BraveVPNDisabled = true;
    BraveAIChatEnabled = false;
    BraveNewsDisabled = true;
    BraveTalkDisabled = true;
    BraveStatsPingEnabled = false;
    BraveP3AEnabled = false;
    BraveWebDiscoveryEnabled = false;
  } // lib.optionalAttrs e.braveVergisstAlles {
    SavingBrowserHistoryDisabled = true;
    SyncDisabled = true; # nötig, damit beim Beenden gelöscht werden darf
    ClearBrowsingDataOnExitList = [
      "browsing_history" "download_history" "cookies_and_other_site_data"
      "cached_images_and_files" "password_signin" "autofill" "site_settings"
      "hosted_app_data"
    ];
    # Nach dem Neustart keine alten Tabs wiederherstellen
    RestoreOnStartup = 5;
  };
in
{
  environment.etc."brave/policies/managed/einstellungen.json" = lib.mkIf e.brave {
    text = builtins.toJSON brave;
  };
  # Helium (Chromium-Basis) liest diese Richtlinien; Verlauf bleibt erhalten.
  # Zur Sicherheit an beiden möglichen Orten.
  environment.etc."helium/policies/managed/einstellungen.json" = lib.mkIf e.helium {
    source = "/etc/chromium/policies/managed/einstellungen.json";
  };
  environment.etc."chromium/policies/managed/einstellungen.json" = lib.mkIf e.helium {
    text = builtins.toJSON (gemeinsam // lib.optionalAttrs (e.heliumStartseiten != [ ]) {
      RestoreOnStartup = 4; # bestimmte Seiten öffnen
      RestoreOnStartupURLs = e.heliumStartseiten;
    });
  };
}
