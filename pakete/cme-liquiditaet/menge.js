// Setzt im CME Liquidity Tool die Menge (QTY / Lot Size) einmal pro Feld auf den
// Wunschwert (window.__nixosMengeWert, kommt aus einstellungen.nix: cmeMenge).
// Sucht Auswahllisten, Eingabefelder und Häkchen, deren Beschriftung nach
// Menge / Lot Size klingt. Danach kann man die Menge ganz normal ändern.
// Wird vom Schreibtisch-Widget (CmeAnsicht.qml) und vom Fenster benutzt.
(function () {
  if (window.__nixosMenge) return;
  window.__nixosMenge = true;
  var MENGE = String(window.__nixosMengeWert || 100);
  var WORT = /\b(qty|quantity|quantities|lot ?sizes?|lots?|order ?size|menge)\b/i;
  var erledigt = new WeakSet();

  function text(el) {
    if (!el) return "";
    var t = [el.getAttribute && el.getAttribute("aria-label"), el.name, el.id, el.placeholder, el.title];
    if (el.id) {
      try {
        var l = document.querySelector('label[for="' + CSS.escape(el.id) + '"]');
        if (l) t.push(l.textContent);
      } catch (e) {}
    }
    var by = el.getAttribute && el.getAttribute("aria-labelledby");
    if (by) by.split(/\s+/).forEach(function (i) { var x = document.getElementById(i); if (x) t.push(x.textContent); });
    var lab = el.closest && el.closest("label");
    if (lab) t.push(lab.textContent);
    // Überschrift direkt davor oder im Eltern-Block (kurz halten)
    var p = el.parentElement;
    for (var n = 0; p && n < 3; n++, p = p.parentElement) {
      var s = (p.textContent || "").trim();
      if (s.length < 120) t.push(s);
      var v = p.previousElementSibling;
      if (v && (v.textContent || "").length < 80) t.push(v.textContent);
    }
    return t.filter(Boolean).join(" ");
  }

  function melden(el) { el.dispatchEvent(new Event("input", { bubbles: true })); el.dispatchEvent(new Event("change", { bubbles: true })); }

  function auswahl(s) {
    for (var i = 0; i < s.options.length; i++) {
      var o = s.options[i];
      if (o.value === MENGE || o.textContent.trim() === MENGE) {
        if (s.multiple) { if (!o.selected) { o.selected = true; melden(s); } }
        else if (s.selectedIndex !== i) { s.selectedIndex = i; melden(s); }
        return true;
      }
    }
    return false;
  }

  function eingabe(f) {
    if (f.value === MENGE) return;
    var setzer = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set;
    setzer.call(f, MENGE);
    melden(f);
  }

  function haekchen(c) {
    // Häkchen/Knopf mit genau „100“ in einer Lot-Size-Gruppe
    var eigen = (text(c.closest("label") || c.parentElement) || "").replace(/\s+/g, " ").trim();
    if (!new RegExp("(^|\\D)" + MENGE + "(\\D|$)").test(eigen)) return false;
    var p = c.parentElement, gruppe = "";
    for (var n = 0; p && n < 5; n++, p = p.parentElement) gruppe += " " + (p.getAttribute("aria-label") || "") + " " + ((p.textContent || "").length < 400 ? p.textContent : "");
    if (!WORT.test(gruppe)) return false;
    if (!c.checked) c.click();
    return true;
  }

  function pruefen() {
    document.querySelectorAll("select").forEach(function (s) {
      if (erledigt.has(s) || !WORT.test(text(s))) return;
      if (auswahl(s)) erledigt.add(s);
    });
    document.querySelectorAll('input[type="number"], input[type="text"], input:not([type])').forEach(function (f) {
      if (erledigt.has(f) || f.offsetParent === null || !WORT.test(text(f))) return;
      erledigt.add(f);
      eingabe(f);
    });
    document.querySelectorAll('input[type="checkbox"], input[type="radio"]').forEach(function (c) {
      if (erledigt.has(c)) return;
      if (haekchen(c)) erledigt.add(c);
    });
  }

  var warte = null;
  function spaeter() { clearTimeout(warte); warte = setTimeout(pruefen, 400); }
  new MutationObserver(spaeter).observe(document.documentElement, { childList: true, subtree: true });
  pruefen();
})();
