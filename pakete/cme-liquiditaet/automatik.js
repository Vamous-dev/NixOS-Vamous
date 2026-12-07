// CME Liquidity Tool: stellt beim Laden deine festen Einstellungen ein und drückt
// „View Chart“. Die Werte kommen aus einstellungen.nix (window.__nixosCme, siehe
// vorgabe.js): Produkt, Zeitzone, Art der Analyse, Lot Size(s).
// Die Seite hat dafür keine Link-Schalter, darum klickt dieses Skript die Auswahl-
// felder an wie du (sucht sie über ihre Beschriftung). Nur einmal pro Laden, danach
// kannst du alles von Hand ändern.
// Meldet sich bei der Fenster-App (window.webkit.messageHandlers.nixos), damit das
// Schreibtisch-Widget ein fertiges Bild des Charts bekommt.
// Inoffiziell, kein Produkt von CME Group.
(function () {
  if (window.__nixosCmeAuto) return;
  window.__nixosCmeAuto = true;
  var V = window.__nixosCme || {};
  var MENGEN = (V.mengen || [100]).map(String);
  var oben = window.top === window;

  function schlafen(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  function sichtbar(el) { return !!el && el.getClientRects().length > 0; }
  function txt(el) { return ((el && (el.innerText || el.textContent)) || "").replace(/\s+/g, " ").trim(); }
  function alle(sel, wurzel) { return Array.from((wurzel || document).querySelectorAll(sel)); }
  function kleinste(liste) {
    return liste.sort(function (a, b) { return a.querySelectorAll("*").length - b.querySelectorAll("*").length; })[0] || null;
  }
  function melden(daten) {
    daten.frame = oben ? "oben" : "unter";
    try { window.webkit.messageHandlers.nixos.postMessage(JSON.stringify(daten)); } catch (e) {}
    try { console.log("nixos-cme " + JSON.stringify(daten)); } catch (e) {}
  }
  function klick(el) {
    ["pointerdown", "mousedown", "pointerup", "mouseup"].forEach(function (t) {
      try { el.dispatchEvent(new MouseEvent(t, { bubbles: true, cancelable: true, view: window })); } catch (e) {}
    });
    el.click();
  }

  function knopf(text) {
    return alle("button, a, [role=button], input[type=button], input[type=submit]")
      .find(function (e) { return sichtbar(e) && (txt(e) === text || e.value === text); }) || null;
  }
  function beschriftung(text) {
    return kleinste(alle("label, span, div, p, th, td, h4, h5, h6, strong, b")
      .filter(function (e) { return sichtbar(e) && txt(e) === text; }));
  }
  // Das Auswahlfeld, das zur Beschriftung gehört (gleicher Block, nicht die Beschriftung selbst)
  function feldZu(text) {
    var l = beschriftung(text);
    if (!l) return null;
    // 1. das nächste sichtbare Element nach der Beschriftung im selben Block
    for (var q = l, m = 0; q && m < 2; q = q.parentElement, m++) {
      var kinder = Array.from((q.parentElement || document.body).children);
      var nach = kinder.slice(kinder.indexOf(q) + 1).find(function (x) { return sichtbar(x) && x.tagName !== "BR"; });
      if (nach) {
        var innen = alle("select, button, [aria-haspopup], input:not([type=hidden])", nach).find(sichtbar);
        return innen || nach;
      }
    }
    // 2. ein Auswahlfeld im selben Block
    var p = l.parentElement;
    return p ? (alle("select, [aria-haspopup], [class*=toggle], [class*=dropdown], [class*=select], input:not([type=hidden])", p)
      .find(function (x) { return x !== l && !x.contains(l) && sichtbar(x); }) || null) : null;
  }

  // Einfache Auswahl (Produkt, Zeitzone, Art der Analyse)
  async function waehle(text, wunsch) {
    if (!wunsch) return true;
    var w = wunsch.toLowerCase();
    var c = feldZu(text);
    if (!c) return false;
    if (c.tagName === "SELECT") {
      var o = Array.from(c.options).find(function (o) { return o.text.toLowerCase().indexOf(w) >= 0; });
      if (!o) return false;
      if (c.value !== o.value) { c.value = o.value; c.dispatchEvent(new Event("change", { bubbles: true })); }
      return true;
    }
    var wert = (c.value || txt(c)).toLowerCase();
    if (wert.indexOf(w) >= 0 || (w.length > 12 && w.indexOf(wert.replace(/\W+$/, "")) === 0 && wert.length > 8)) return true;
    klick(c);
    await schlafen(500);
    var opt = kleinste(alle("li, a, [role=option], option, div, span, td, label")
      .filter(function (e) { return sichtbar(e) && e !== c && !e.contains(c) && txt(e).toLowerCase().indexOf(w) === 0 && txt(e).length < 90; }));
    if (opt) { klick(opt); await schlafen(500); return true; }
    klick(c);
    return false;
  }

  // Lot Sizes: Feld mit Zahlen-Raster, bis zu 4 Werte gleichzeitig
  async function lotSizes() {
    var c = feldZu("Lot Sizes") || feldZu("Lot Size");
    if (!c) return false;
    if (c.tagName === "SELECT") {
      Array.from(c.options).forEach(function (o) { o.selected = MENGEN.indexOf(o.text.trim()) >= 0 || MENGEN.indexOf(o.value) >= 0; });
      c.dispatchEvent(new Event("change", { bubbles: true }));
      return true;
    }
    function ist() { return txt(c).replace(/[^\d,]/g, "").split(",").filter(Boolean); }
    function gleich() { var a = ist().slice().sort(), b = MENGEN.slice().sort(); return a.join() === b.join(); }
    if (gleich()) return true;
    klick(c);
    await schlafen(500);
    function zelle(n) {
      var treffer = alle("td, li, span, div, a, button, label")
        .filter(function (e) { return sichtbar(e) && e !== c && txt(e) === n && e.querySelectorAll("*").length <= 2; });
      // lieber ein Feld im Raster als die Anzeige im Knopf selbst
      return kleinste(treffer.filter(function (e) { return !c.contains(e) || e.closest("td, li, table, ul"); }));
    }
    for (var i = 0; i < MENGEN.length; i++) {
      if (ist().indexOf(MENGEN[i]) < 0) { var z = zelle(MENGEN[i]); if (z) { klick(z); await schlafen(300); } }
    }
    var weg = ist().filter(function (n) { return MENGEN.indexOf(n) < 0; });
    for (var j = 0; j < weg.length; j++) { var y = zelle(weg[j]); if (y) { klick(y); await schlafen(300); } }
    if (alle("*").some(function (e) { return sichtbar(e) && /select up to \d+ lot sizes/i.test(txt(e)) && txt(e).length < 40; })) {
      klick(c);
      await schlafen(300);
    }
    return gleich();
  }

  // Häkchen Buy / Sell / Mid Price an
  function haken(text) {
    var l = beschriftung(text);
    if (!l) return;
    var box = (l.tagName === "LABEL" && l.control) || alle("input[type=checkbox]", l.parentElement || document)[0];
    if (box && !box.checked) klick(box);
  }

  // Bereich des Charts (für das Bild auf dem Schreibtisch): vom Analyse-Block bis zur Legende
  function chartBereich() {
    var svg = alle("svg, canvas").filter(sichtbar).sort(function (a, b) {
      var ra = a.getBoundingClientRect(), rb = b.getBoundingClientRect();
      return rb.width * rb.height - ra.width * ra.height;
    })[0];
    if (!svg) return null;
    var box = svg;
    for (var p = svg.parentElement, n = 0; p && n < 8; p = p.parentElement, n++) {
      var t = txt(p);
      if (/Lot Size:/i.test(t) && /tick\s*=/i.test(t)) { box = p; break; }
      if (/Lot Size:/i.test(t)) box = p;
    }
    var r = box.getBoundingClientRect();
    return { x: r.left + window.scrollX, y: r.top + window.scrollY, w: r.width, h: r.height,
             seite: document.documentElement.scrollWidth };
  }

  // Aufträge: interaktiv nur die Startansicht, beim abendlichen Sammeln alle
  // Kombinationen (Produkt × Analyse) nacheinander, nach jedem Bild wartet das
  // Skript, bis das Bild gespeichert ist (window.__nixosCmeWeiter).
  var AUFTRAG = V.auftrag || [{ produkt: V.produkt, analyse: V.analyse, name: "start" }];
  function weiter() {
    return new Promise(function (r) {
      window.__nixosCmeWeiter = r;
      setTimeout(r, 30000);
    });
  }

  async function einstellen(a, erstes) {
    var ok = {};
    ok.produkt = await waehle("Product", a.produkt);
    if (erstes) ok.zeitzone = await waehle("Time Zone", V.zeitzone);
    ok.analyse = await waehle("Select Type of Analysis", a.analyse);
    if (/cost/i.test(a.analyse || "")) ok.lot = await lotSizes();
    var b = knopf("View Chart");
    if (b) klick(b);
    await schlafen(1500);
    ["Buy", "Sell", "Mid Price"].forEach(haken);
    await schlafen(3500); // Daten laden, Chart zeichnen
    return ok;
  }

  async function los() {
    var b = null;
    for (var i = 0; i < 90 && !b; i++) {
      b = knopf("View Chart");
      if (!b) await schlafen(1000);
    }
    if (!b) {
      var t = txt(document.body);
      if (oben) melden({ status: /log ?in|sign ?in|create an account/i.test(t) ? "login" : "nicht-gefunden" });
      return;
    }
    await schlafen(1500); // Seite fertig aufbauen lassen
    for (var k = 0; k < AUFTRAG.length; k++) {
      var ok = await einstellen(AUFTRAG[k], k === 0);
      melden({ status: "bild", name: AUFTRAG[k].name, ok: ok, bereich: chartBereich() });
      if (V.sammeln) await weiter();
    }
    // Interaktiv: am Ende wieder die Startansicht zeigen
    melden({ status: "fertig" });
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", los);
  else los();
})();
