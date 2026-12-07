// Dockprogramme (Plasma-Miniprogramme, die per "plasmawindowed" als eigenes Fenster
// laufen) sollen sich wie die Menüs neben der Uhr anfühlen:
//  - ohne Titelleiste, nicht in Taskleiste/Alt+Tab
//  - so groß wie ihr Inhalt (kleinste Größe, die das Miniprogramm meldet)
//  - direkt über dem Dock-Symbol, auf das geklickt wurde
//  - Klick daneben oder auf ein anderes Fenster schließt; zweiter Klick aufs Symbol
//    schließt über das Startprogramm selbst (pkill).
// Größen für Miniprogramme, deren kleinste Größe zu klein ist (Titel → Breite, Höhe):
const FESTE_GROESSE = {
    "PC Performance": [360, 530],
    "US-News": [380, 600],
};
const ABSTAND = 6;
const offen = [];
let setzt = false;   // eigene Größenänderung gerade im Gange

// plasmawindowed meldet sich als "org.kde.plasmawindowed"
function istPlasmawindowed(w) {
    return !!w && /(^|\.)plasmawindowed$/.test(String(w.resourceClass));
}

function istPopup(w) {
    if (!istPlasmawindowed(w)) return false;
    if (w.transient || !w.normalWindow) return false;
    // Einstellungs-Fenster eines Miniprogramms nicht anfassen
    if (/einstellungen|settings|konfigur/i.test(w.caption)) return false;
    return true;
}

function bereich(w) {
    const bildschirm = workspace.screenAt ? workspace.screenAt(workspace.cursorPos) : w.output;
    return workspace.clientArea(KWin.MaximizeArea, bildschirm, workspace.currentDesktop);
}

function groesse(w) {
    const fest = FESTE_GROESSE[w.caption];
    let b = Math.max(w.minSize.width, 200);
    let h = Math.max(w.minSize.height, 120);
    if (fest) {
        b = Math.max(b, fest[0]);
        h = Math.max(h, fest[1]);
    }
    return [Math.round(b), Math.round(h)];
}

function platzieren(w, b, h) {
    const a = bereich(w);
    b = Math.min(b, a.width - 2 * ABSTAND);
    h = Math.min(h, a.height - 2 * ABSTAND);
    let x = workspace.cursorPos.x - b / 2;
    x = Math.max(a.x + ABSTAND, Math.min(x, a.x + a.width - b - ABSTAND));
    const y = a.y + a.height - h - ABSTAND;   // direkt über der Leiste
    setzt = true;
    w.frameGeometry = { x: Math.round(x), y: Math.round(y), width: b, height: h };
    setzt = false;
}

function schliessen(w) {
    const i = offen.indexOf(w);
    if (i >= 0) offen.splice(i, 1);
    try { w.closeWindow(); } catch (e) { }
}

function einrichten(w) {
    if (!istPopup(w)) return;
    // nur ein Dock-Menü gleichzeitig
    for (const alt of offen.slice()) schliessen(alt);
    offen.push(w);
    w.noBorder = true;
    w.skipTaskbar = true;
    w.skipSwitcher = true;
    w.skipPager = true;
    w.keepAbove = true;
    const anker = workspace.cursorPos.x;
    const [b, h] = groesse(w);
    platzieren(w, b, h);
    // Wächst der Inhalt (z. B. nach dem Laden), unten an der Leiste bleiben
    w.frameGeometryChanged.connect(() => {
        if (setzt || offen.indexOf(w) < 0) return;
        const a = bereich(w);
        const g = w.frameGeometry;
        if (Math.abs(g.y + g.height - (a.y + a.height - ABSTAND)) > 1) {
            setzt = true;
            let x = Math.max(a.x + ABSTAND, Math.min(anker - g.width / 2, a.x + a.width - g.width - ABSTAND));
            w.frameGeometry = { x: Math.round(x), y: Math.round(a.y + a.height - g.height - ABSTAND), width: g.width, height: g.height };
            setzt = false;
        }
    });
    w.activeChanged.connect(() => {
        if (w.active || offen.indexOf(w) < 0) return;
        // Klick daneben (Schreibtisch, anderes Fenster) schließt. Klick in die Leiste
        // nicht: das Dock-Symbol schließt selbst, ein anderes Dock-Programm öffnet sein
        // eigenes Fenster (dann schließt "einrichten" dieses hier).
        const a = bereich(w);
        const c = workspace.cursorPos;
        if (c.x >= a.x && c.x < a.x + a.width && c.y >= a.y && c.y < a.y + a.height) schliessen(w);
    });
    w.closed.connect(() => {
        const i = offen.indexOf(w);
        if (i >= 0) offen.splice(i, 1);
    });
    workspace.activeWindow = w;
}

workspace.windowAdded.connect(einrichten);
workspace.windowActivated.connect((a) => {
    // ein normales Programmfenster kommt nach vorn (z. B. aus dem Dock gestartet)
    if (!a || !a.normalWindow || istPlasmawindowed(a)) return;
    for (const w of offen.slice()) schliessen(w);
});
