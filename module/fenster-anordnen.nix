# ──────────────────────────────────────────────────────────────────────
# Meta+G: Fenster auf dem Hauptmonitor fest anordnen (KDE)
#   links volle Höhe:  Browser        rechts oben:  Spotify
#                                     rechts unten: Konsole/Terminal
# Welche Programme wohin: fensterAnordnung in einstellungen.nix
# (Teil des Programmnamens genügt, z. B. "brave").
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, einstellungen, ... }:
let
  e = einstellungen;
  a = e.fensterAnordnung or { links = [ "brave" ]; rechtsOben = [ "spotify" ]; rechtsUnten = [ "konsole" ]; };
  haupt = lib.findFirst (m: (m.prioritaet or 0) == 1) null (e.monitore or [ ]);
  modell = if haupt == null then "" else haupt.name;

  skript = pkgs.writeText "fenster-anordnen.js" ''
    var ANORDNUNG = ${builtins.toJSON a};
    var MODELL = ${builtins.toJSON modell};
    var bild = null;
    workspace.screens.forEach(function (s) {
      if (MODELL && ((s.model || "").indexOf(MODELL) >= 0 || (s.name || "") == MODELL)) bild = s;
    });
    if (!bild) bild = workspace.activeScreen;
    var f = workspace.clientArea(KWin.MaximizeArea, bild, workspace.currentDesktop);
    var halb = Math.round(f.width / 2), hoch = Math.round(f.height / 2);
    var ziele = {
      links: { x: f.x, y: f.y, width: halb, height: f.height },
      rechtsOben: { x: f.x + halb, y: f.y, width: f.width - halb, height: hoch },
      rechtsUnten: { x: f.x + halb, y: f.y + hoch, width: f.width - halb, height: f.height - hoch }
    };
    function passt(w, liste) {
      var n = ((w.resourceClass || "") + " " + (w.resourceName || "") + " " + (w.desktopFileName || "")).toLowerCase();
      for (var i = 0; i < liste.length; i++) if (n.indexOf(liste[i].toLowerCase()) >= 0) return true;
      return false;
    }
    workspace.windowList().forEach(function (w) {
      if (!w.normalWindow || w.minimized) return;
      for (var platz in ziele) {
        if (!passt(w, ANORDNUNG[platz] || [])) continue;
        try { w.tile = null; } catch (err) {}
        w.setMaximize(false, false);
        w.fullScreen = false;
        w.output = bild;
        var z = ziele[platz];
        w.frameGeometry = { x: z.x, y: z.y, width: z.width, height: z.height };
        break;
      }
    });
  '';

  befehl = pkgs.writeShellApplication {
    name = "fenster-anordnen";
    runtimeInputs = [ pkgs.kdePackages.qttools ];
    text = ''
      name="fenster-anordnen-$$"
      id="$(qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript ${skript} "$name")"
      qdbus org.kde.KWin "/Scripting/Script$id" org.kde.kwin.Script.run >/dev/null
      sleep 0.5
      qdbus org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "$name" >/dev/null || true
    '';
  };
in
lib.mkIf (e.desktop == "kde") {
  environment.systemPackages = [ befehl ];
}
