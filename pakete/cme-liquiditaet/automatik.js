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
  // wunsch darf eine Liste sein (mehrere mögliche Namen, z. B. „10-Year T-Note“
  // oder „10-Year U.S. Treasury Note“): der erste, den die Liste kennt, gewinnt.
  async function waehle(text, wunsch) {
    if (Array.isArray(wunsch)) {
      for (var i = 0; i < wunsch.length; i++) if (await waehleEins(text, wunsch[i])) return true;
      return false;
    }
    return waehleEins(text, wunsch);
  }
  async function waehleEins(text, wunsch) {
    if (!wunsch) return true;
    var w = wunsch.toLowerCase();
    var c = feldZu(text);
    if (!c) return false;
    if (c.tagName === "SELECT") {
      // erst „beginnt mit“ (10-Year ≠ Ultra 10-Year), dann „enthält“
      var o = Array.from(c.options).find(function (o) { return o.text.trim().toLowerCase().indexOf(w) === 0; })
        || Array.from(c.options).find(function (o) { return o.text.toLowerCase().indexOf(w) >= 0; });
      if (!o) return false;
      if (c.value !== o.value) { c.value = o.value; c.dispatchEvent(new Event("change", { bubbles: true })); }
      return true;
    }
    var wert = (c.value || txt(c)).toLowerCase();
    if (wert.indexOf(w) === 0 || (w.length > 12 && w.indexOf(wert.replace(/\W+$/, "")) === 0 && wert.length > 8)) return true;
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

  // Zweiter Versuch: die Charts zeigen, welche Lot Sizes wirklich an sind
  // (das Feld zeigt manchmal nur eine Zahl, z. B. „100“, obwohl auch 5 an ist).
  // Was zu viel ist, abwählen, was fehlt, anwählen.
  async function lotsNachCharts() {
    var c = feldZu("Lot Sizes") || feldZu("Lot Size");
    if (!c || c.tagName === "SELECT") return lotSizes();
    var da = lotLabels().map(function (e) { return txt(e).replace(/\D/g, ""); });
    var klicken = da.filter(function (n) { return MENGEN.indexOf(n) < 0; })
      .concat(MENGEN.filter(function (n) { return da.indexOf(n) < 0; }));
    if (!klicken.length) return true;
    klick(c);
    await schlafen(500);
    for (var i = 0; i < klicken.length; i++) {
      var z = kleinste(alle("td, li, span, div, a, button, label").filter(function (e) {
        return sichtbar(e) && e !== c && txt(e).replace(/,/g, "") === klicken[i] && e.querySelectorAll("*").length <= 2 && !e.closest("svg");
      }).filter(function (e) { return !c.contains(e) || e.closest("td, li, table, ul"); }));
      if (z) { klick(z); await schlafen(300); }
    }
    if (alle("*").some(function (e) { return sichtbar(e) && /select up to \d+ lot sizes/i.test(txt(e)) && txt(e).length < 40; })) {
      klick(c);
      await schlafen(300);
    }
    return true;
  }

  // Häkchen Buy / Sell / Mid Price an
  function haken(text) {
    var l = beschriftung(text);
    if (!l) return;
    var box = (l.tagName === "LABEL" && l.control) || alle("input[type=checkbox]", l.parentElement || document)[0];
    if (box && !box.checked) klick(box);
  }

  // Bereich des Charts (für das Bild auf dem Schreibtisch): nur der Chart mit
  // „Lot Size: 100“ (bzw. cmeMenge), ohne Kopf, Formular und Fußzeile der Seite.
  // Bei Bid-Ask Spread/Book Depth gibt es keine Lot Size: dann der größte Chart.
  function lotLabels() {
    return alle("div, span, p, h3, h4, h5, text, tspan, strong, b, label")
      .filter(function (e) { return sichtbar(e) && /^Lot Size:\s*[\d,]+$/i.test(txt(e)); });
  }
  function chartBereich() {
    var diagramme = alle("svg, canvas").filter(function (e) {
      var r = e.getBoundingClientRect();
      return sichtbar(e) && r.width > 150 && r.height > 100;
    });
    if (!diagramme.length) return null;
    var label = lotLabels().find(function (e) { return txt(e).replace(/\D/g, "") === MENGEN[0]; });
    var start = null;
    if (label) {
      // vom Label nach oben, bis ein Diagramm darin steckt
      for (var q = label.parentElement, i = 0; q && i < 8 && !start; q = q.parentElement, i++) {
        start = diagramme.find(function (d) { return q.contains(d); }) ? q : null;
      }
    }
    if (!start) {
      start = diagramme.sort(function (a, b) {
        var ra = a.getBoundingClientRect(), rb = b.getBoundingClientRect();
        return rb.width * rb.height - ra.width * ra.height;
      })[0];
    }
    // etwas größer (Achsen, Legende), aber nie ein zweiter Chart und nicht das ganze Tool
    var grund = start.getBoundingClientRect(), box = start;
    var eigene = diagramme.filter(function (d) { return d === start || start.contains(d); }).length;
    for (var p = start.parentElement, n = 0; p && n < 6; p = p.parentElement, n++) {
      var r = p.getBoundingClientRect();
      if (diagramme.filter(function (d) { return p.contains(d); }).length > eigene) break;
      if (lotLabels().filter(function (l) { return p.contains(l); }).length > 1) break;
      if (r.height > grund.height * 1.6 || r.width > grund.width * 1.3) break;
      box = p;
    }
    var rb = box.getBoundingClientRect();
    // Koordinaten im sichtbaren Bereich dieses Rahmens; ist das Tool in einen
    // iframe eingebettet, rechnet die Fenster-App den Versatz des iframes dazu.
    return { x: rb.left + window.scrollX, y: rb.top + window.scrollY, w: rb.width, h: rb.height,
             vx: rb.left, vy: rb.top, seite: document.documentElement.scrollWidth,
             fw: window.innerWidth, fh: window.innerHeight };
  }

  // Nur die gewünschten Lot Sizes im Chart? (Sonst z. B. 5 und 100 nebeneinander)
  function nurMeineLots() {
    var l = lotLabels().map(function (e) { return txt(e).replace(/\D/g, ""); });
    return l.length > 0 && l.every(function (n) { return MENGEN.indexOf(n) >= 0; })
      && MENGEN.every(function (n) { return l.indexOf(n) >= 0; });
  }

  // Aufträge: interaktiv nur die Startansicht, beim abendlichen Sammeln alle
  // Kombinationen (Produkt × Analyse) nacheinander, nach jedem Bild wartet das
  // Skript, bis das Bild gespeichert ist (window.__nixosCmeWeiter).
  var AUFTRAG = V.auftrag || [{ produkt: V.produkt, analyse: V.analyse, name: "start" }];
  window.addEventListener("message", function (ev) {
    if (ev.data === "nixos-cme-weiter" && window.__nixosCmeWeiter) window.__nixosCmeWeiter();
  });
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
    var kosten = /cost/i.test(a.analyse || "");
    for (var versuch = 0; versuch < 3; versuch++) {
      if (kosten) ok.lot = versuch === 0 ? await lotSizes() : await lotsNachCharts();
      var b = knopf("View Chart");
      if (b) klick(b);
      await schlafen(1500);
      ["Buy", "Sell", "Mid Price"].forEach(haken);
      await schlafen(3500); // Daten laden, Chart zeichnen
      if (!kosten || nurMeineLots()) break;
    }
    if (kosten) ok.nurLot = nurMeineLots();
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
