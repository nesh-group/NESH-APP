/*
 * NESH iOS compatibility shim.
 *
 * The workflows (build-android.yml and build-ios.yml) paste this file into www/index.html (the app copy only).
 * It does NOTHING on Android or in a normal browser: it starts only inside the iOS app.
 * Because Android, iOS and the OTA (live update) bundle all use the same www/, iOS keeps working after every OTA update.
 *
 * Settings you may change (edit this file, commit, run the workflows again):
 */
(function () {
  'use strict';

  // 1) Apple reviews the app from the USA. The app would then switch to "abroad / Pravasi" mode and show no shops.
  //    true  = on iOS the app starts in India mode (a customer who picks "I'm abroad" is respected for 6 hours).
  //    Set to false AFTER the app is approved if you want iOS customers abroad to be detected automatically.
  var DEFAULT_TO_INDIA = true;

  // 2) Accept an approximate location (Wi-Fi / mobile tower, up to 3 km) when the phone cannot give a precise GPS fix
  //    in a few seconds (typical indoors on iPhone), instead of showing "Can't find you yet" again and again.
  var LOOSE_LOCATION = true;

  // 3) Status bar like the Android app: the bar takes the colour of the top of the current screen (yellow header on Home,
  //    white on Menu / Checkout ...) so bar and header look like ONE piece, and the clock / battery icons flip dark / light.
  //    Android does this natively (NeshBars plugin). On iPhone the page is drawn under the status bar, so this shim paints
  //    the bar area itself and flips the icons with the Capacitor StatusBar plugin. Set to false to switch it off.
  var STATUS_BAR_LIKE_ANDROID = true;

  // 3b) iPhone look of that bar: a slightly see-through, blurred ("frosted glass") bar tinted with the screen colour, like Apple's own
  //     apps, instead of the flat solid block Android uses. false = flat solid colour (old behaviour).
  var FROSTED_STATUS_BAR = false;
  var BAR_ALPHA = FROSTED_STATUS_BAR ? 0.88 : 1;

  // 4) Native iPhone feel: no pinch / double-tap zoom, no zoom when a small text field is tapped, swipe from the left edge = back.
  var NATIVE_FEEL = true;

  var C = window.Capacitor;
  var isIOS = false;
  try { isIOS = !!(C && C.getPlatform && C.getPlatform() === 'ios'); } catch (e) {}
  if (!isIOS) return;

  try { document.documentElement.classList.add('nesh-ios'); } catch (e) {}
  // iPhones never report their memory to web pages, so the app's own "lite" detection never fires on iOS.
  // Small-screen iPhones (SE, 8, X/11 Pro, mini = 375 pt wide or less) are the older, lower-memory ones: give them lite mode.
  try { if (Math.min(screen.width, screen.height) <= 375) document.documentElement.classList.add('nesh-lite'); } catch (e) {}

  // ---- 1) India by default (for the App Review team) ----
  if (DEFAULT_TO_INDIA) {
    try {
      var w = JSON.parse(localStorage.getItem('nesh_where') || 'null');
      var keep = w && w.v === 'abroad' && (Date.now() - w.t) < 6 * 36e5;
      if (!keep) localStorage.setItem('nesh_where', JSON.stringify({ v: 'in', t: Date.now() }));
    } catch (e) {}
  }

  // ---- 2) approximate location fallback (the build step patches neshFastFix to read this flag) ----
  if (LOOSE_LOCATION) { try { window.__neshLooseStrict = true; } catch (e) {} }

  // ---- 3) things that only make sense on Android ----
  try {
    var st = document.createElement('style');
    st.textContent =
      // Android-only things: Material ripple, Play Store links / update prompts
      'html.nesh-ios #nesh-ripple{display:none!important}' +
      'html.nesh-ios a[href*="play.google.com"],html.nesh-ios .update-only{display:none!important}' +
      // the page paints its own solid yellow block behind the status bar (Android look); on iPhone the frosted bar below replaces it
      'html.nesh-ios body::before{display:none!important}' +
      'html.nesh-ios{-webkit-text-size-adjust:100%}' +
      // safe-area band behind the page = the status-bar colour (set by index.html in --nesh-sb), so no white / light line can show
      'html.nesh-ios #app{background-image:linear-gradient(var(--nesh-sb,#F2B705),var(--nesh-sb,#F2B705));background-repeat:no-repeat;background-size:100% calc(env(safe-area-inset-top,0px) + 1px);background-position:top}' +
      // iPhone press feedback (a quick dim, like UIKit buttons) instead of the Android ripple
      'html.nesh-ios :is(button,.add-btn,.btn-primary,.cat-card,.rest-card2,.item-card2,.food-card,.fo-card,.food-item-tile,.food-chip,.nf-tab,[role="button"]):active{opacity:.7}';
    (document.head || document.documentElement).appendChild(st);
  } catch (e) {}

  // ---- 3c) No other platform's name inside the iOS app (App Review: "Play Store", "Google Play") ----
  // The CSS above already hides every play.google.com link. This sweep also hides buttons / rows that only mention it in text,
  // and rewrites plain sentences ("Rate NESH on Play Store") to say "App Store". It does nothing on Android / browsers.
  (function () {
    var RX = /(Google\s*Play|Play\s*Store)/i, timer = null;
    function sweep() {
      timer = null;
      try {
        var w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, null), n, hits = [];
        while ((n = w.nextNode())) { if (n.nodeValue && RX.test(n.nodeValue)) hits.push(n); }
        hits.forEach(function (t) {
          var p = t.parentNode; if (!p || /^(SCRIPT|STYLE|TEXTAREA|INPUT)$/.test(p.nodeName)) return;
          var row = p.closest ? p.closest('a,button,[role="button"],li') : null;
          if (row && (row.matches('a,button,[role="button"]') && row.textContent.length < 80)) { row.style.display = 'none'; return; }
          t.nodeValue = t.nodeValue.replace(/Google\s*Play/gi, 'App Store').replace(/Play\s*Store/gi, 'App Store');
        });
      } catch (e) {}
    }
    function later() { if (!timer) timer = setTimeout(sweep, 900); }
    function start() {
      sweep();
      try { new MutationObserver(later).observe(document.body, { childList: true, subtree: true }); } catch (e) {}
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
  })();

  // ---- 4) "Pay Online" on iPhone: open the customer's own UPI app ----
  // Android uses a native plugin (NeshUpi). iPhone cannot send the payment result back to an app, so this
  // shim only OPENS the UPI app with the amount filled in and answers "unknown". The page then shows its
  // normal "I have paid" sheet and the shop confirms the money before the order is accepted.
  var APPS = [
    { n: 'Google Pay', probe: 'gpay://', make: function (q) { return 'gpay://upi/pay?' + q; } },
    { n: 'PhonePe', probe: 'phonepe://', make: function (q) { return 'phonepe://pay?' + q; } },
    { n: 'Paytm', probe: 'paytmmp://', make: function (q) { return 'paytmmp://pay?' + q; } },
    { n: 'BHIM / other UPI app', probe: 'upi://', make: function (q) { return 'upi://pay?' + q; } }
  ];

  function plugin(name) {
    try { return window.Capacitor.Plugins[name] || null; } catch (e) { return null; }
  }

  function chooser(list) {
    return new Promise(function (resolve) {
      var ov = document.createElement('div');
      ov.id = 'nesh-upi-ov';
      ov.style.cssText = 'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483000;background:rgba(0,0,0,.45);display:flex;align-items:flex-end;justify-content:center';
      var box = document.createElement('div');
      box.style.cssText = 'width:100%;max-width:480px;background:#fff;border-radius:22px 22px 0 0;padding:18px 16px calc(18px + env(safe-area-inset-bottom,0px));box-sizing:border-box';
      var h = document.createElement('div');
      h.textContent = 'Pay with';
      h.style.cssText = 'font-weight:800;font-size:18px;margin:2px 4px 12px;color:#2B2410';
      box.appendChild(h);
      function done(v) { try { ov.remove(); } catch (e) {} resolve(v); }
      list.forEach(function (a) {
        var b = document.createElement('button');
        b.type = 'button';
        b.textContent = a.n;
        b.style.cssText = 'display:block;width:100%;text-align:left;padding:15px 16px;margin:0 0 8px;border:2px solid #F0DFA0;background:#FFF8DF;border-radius:14px;font-weight:700;font-size:16px;color:#2B2410';
        b.addEventListener('click', function () { done(a); });
        box.appendChild(b);
      });
      var c = document.createElement('button');
      c.type = 'button';
      c.textContent = 'Cancel';
      c.style.cssText = 'display:block;width:100%;padding:14px;margin-top:4px;border:0;background:transparent;font-weight:700;font-size:16px;color:#7a6a3a';
      c.addEventListener('click', function () { done(null); });
      box.appendChild(c);
      ov.appendChild(box);
      ov.addEventListener('click', function (e) { if (e.target === ov) done(null); });
      document.body.appendChild(ov);
    });
  }

  var NeshUpi = {
    pay: function (opts) {
      return new Promise(function (resolve) {
        try {
          var url = String((opts && opts.url) || '');
          var pre = 'upi://pay?';
          if (url.indexOf(pre) !== 0) { resolve({ status: 'error' }); return; }
          var q = url.slice(pre.length);
          var AL = plugin('AppLauncher');
          if (!AL || !AL.canOpenUrl || !AL.openUrl) { resolve({ status: 'unknown' }); return; }
          Promise.all(APPS.map(function (a) {
            return AL.canOpenUrl({ url: a.probe }).then(function (r) { return !!(r && r.value); }).catch(function () { return false; });
          })).then(function (ok) {
            var list = APPS.filter(function (a, i) { return ok[i]; });
            if (!list.length) { resolve({ status: 'no_app' }); return; }
            function go(a) {
              AL.openUrl({ url: a.make(q) }).then(function () { resolve({ status: 'unknown' }); }).catch(function () { resolve({ status: 'unknown' }); });
            }
            if (list.length === 1) { go(list[0]); return; }
            chooser(list).then(function (a) { if (!a) { resolve({ status: 'cancelled' }); return; } go(a); });
          }).catch(function () { resolve({ status: 'unknown' }); });
        } catch (e) { resolve({ status: 'error' }); }
      });
    }
  };

  try {
    if (!C.Plugins) C.Plugins = {};
    if (!C.Plugins.NeshUpi) C.Plugins.NeshUpi = NeshUpi;
  } catch (e) {
    try { Object.defineProperty(C.Plugins, 'NeshUpi', { value: NeshUpi, configurable: true }); } catch (x) {}
  }
  // ---- 5) Status bar like Android (NeshBars) ----
  // Reads the colour at the very top of the current screen (just under the status bar), paints the status bar area with it
  // and sets the icon style by how bright that colour is. If index.html itself calls NeshBars.setColor({color}) (as it does on
  // Android) that colour is used instead and the automatic reading stops.
  function startStatusBar() {
    var strip = null, probe = null, cur = '', style = '', explicit = false, pending = null, timer = 0, lastRgb = null, obs = null, iv = 0;

    function parse(c) {
      if (!c) return null;
      c = String(c).trim();
      var m = c.match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
      if (m) {
        var h = m[1];
        if (h.length === 3) h = h.charAt(0) + h.charAt(0) + h.charAt(1) + h.charAt(1) + h.charAt(2) + h.charAt(2);
        return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16), 1];
      }
      m = c.match(/^rgba?\(([^)]+)\)$/i);
      if (!m) return null;
      var p = m[1].split(/[\s,\/]+/).filter(Boolean).map(parseFloat);
      if (p.length < 3 || p.some(isNaN)) return null;
      return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1];
    }

    function ensure() {
      if (!document.body) return false;
      if (!probe || !probe.isConnected) {
        probe = document.createElement('div');
        probe.id = 'nesh-sb-probe';
        probe.style.cssText = 'position:fixed;left:0;top:0;width:1px;height:env(safe-area-inset-top,0px);visibility:hidden;pointer-events:none';
        document.body.appendChild(probe);
      }
      if (!strip || !strip.isConnected) {
        strip = document.createElement('div');
        strip.id = 'nesh-sb';
        strip.style.cssText = 'position:fixed;left:0;right:0;top:0;height:calc(env(safe-area-inset-top,0px) + 1px);z-index:2147483600;pointer-events:none;background:rgba(242,183,5,' + BAR_ALPHA + ')' +
          (FROSTED_STATUS_BAR ? ';-webkit-backdrop-filter:saturate(180%) blur(20px);backdrop-filter:saturate(180%) blur(20px)' : '');
        document.body.appendChild(strip);
        cur = '';
      }
      return true;
    }

    function apply(rgb) {
      if (!ensure()) { pending = rgb; return; }
      lastRgb = rgb;
      var r = Math.round(rgb[0]), g = Math.round(rgb[1]), b = Math.round(rgb[2]);
      var css = BAR_ALPHA >= 1 ? 'rgb(' + r + ',' + g + ',' + b + ')' : 'rgba(' + r + ',' + g + ',' + b + ',' + BAR_ALPHA + ')';
      if (css !== cur) { cur = css; strip.style.background = css; }
      // Capacitor naming: LIGHT = dark icons (for a bright bar), DARK = light icons (for a dark bar)
      var st = ((0.299 * r + 0.587 * g + 0.114 * b) / 255) > 0.5 ? 'LIGHT' : 'DARK';
      if (st !== style) {
        style = st;
        try {
          var SB = plugin('StatusBar');
          if (SB && SB.setStyle) Promise.resolve(SB.setStyle({ style: st })).catch(function () {});
        } catch (e) {}
      }
    }

    function sample() {
      if (explicit || !ensure()) return;
      var top = probe.getBoundingClientRect().height || 0;
      var els = document.elementsFromPoint ? document.elementsFromPoint(Math.round(window.innerWidth / 2), Math.round(top) + 2) : [];
      for (var i = 0; i < els.length; i++) {
        var el = els[i];
        if (el === strip || el === probe) continue;
        var c = parse(getComputedStyle(el).backgroundColor);
        if (c && c[3] >= 0.9) { apply(c); return; }   // first solid colour; see-through dark overlays are skipped
      }
    }

    // Once index.html sends the colour itself (it does, like on Android) the page no longer needs to be watched: less work while scrolling.
    function stopWatching() {
      try { if (obs && obs.disconnect) obs.disconnect(); } catch (e) {}
      try { if (iv && typeof clearInterval === 'function') clearInterval(iv); } catch (e) {}
      obs = null; iv = 0;
    }

    function later() {
      if (timer) return;
      timer = setTimeout(function () { timer = 0; try { sample(); } catch (e) {} }, 150);
    }

    // Colour decided in advance for screens whose top is always the same (Item detail = white / dark theme).
    function forced() {
      try {
        var a = document.querySelector('.screen.active');
        if (a && a.id === 'screen-item-detail')
          return document.documentElement.getAttribute('data-theme') === 'dark' ? [23, 20, 13, 1] : [255, 255, 255, 1];
      } catch (e) {}
      return null;
    }
    function syncNow() { try { var f = window.neshStatusBarSync; if (typeof f === 'function') f(); } catch (e) {} }
    var earlyT = [];
    function early() {
      var f = forced();
      if (f) apply(f); else syncNow();
      // the page slides screens in: re-check while it settles (cheap, only runs on a screen change)
      earlyT.forEach(clearTimeout); earlyT = [];
      [50, 130, 260, 480].forEach(function (t) { earlyT.push(setTimeout(function () { var g = forced(); if (g) apply(g); else syncNow(); }, t)); });
    }

    var NeshBars = {
      setColor: function (o) {
        try {
          var c = parse(o && o.color);
          if (c) { explicit = true; stopWatching(); apply(forced() || c); }
        } catch (e) {}
        return Promise.resolve();
      }
    };
    try {
      if (!C.Plugins) C.Plugins = {};
      if (!C.Plugins.NeshBars) C.Plugins.NeshBars = NeshBars;
    } catch (e) {
      try { Object.defineProperty(C.Plugins, 'NeshBars', { value: NeshBars, configurable: true }); } catch (x) {}
    }

    function boot() {
      try {
        if (!ensure()) return;
        if (pending) { var p = pending; pending = null; apply(p); } else { apply([242, 183, 5, 1]); }
        sample();
        if (!explicit) {
          obs = new MutationObserver(function (muts) {
            for (var i = 0; i < muts.length; i++) {
              var t = muts[i].target;
              if (t !== strip && t !== probe) { later(); return; }
            }
          });
          obs.observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ['class', 'style', 'hidden'] });
        }
        try {
          new MutationObserver(function (muts) {
            for (var i = 0; i < muts.length; i++) {
              var t = muts[i].target;
              if (t && t.classList && t.classList.contains('screen')) { early(); return; }
            }
          }).observe(document.body, { subtree: true, attributes: true, attributeFilter: ['class'] });
        } catch (e) {}
        ['resize', 'orientationchange', 'pageshow', 'load'].forEach(function (n) { window.addEventListener(n, later, { passive: true }); });
        document.addEventListener('visibilitychange', function () {
          if (document.visibilityState !== 'visible') return;
          // iOS can reset the icon colour while the app is in the background: send it again
          if (lastRgb) { style = ''; try { apply(lastRgb); } catch (e) {} }
          later();
        });
        if (!explicit) iv = setInterval(later, 2500);
      } catch (e) {}
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
    else boot();
  }
  if (STATUS_BAR_LIKE_ANDROID) { try { startStatusBar(); } catch (e) {} }

  // ---- 5b) Keyboard like Android ----
  // The Keyboard plugin (resize: "native", set in capacitor.config) shrinks the page when the keyboard opens, exactly like Android's
  // adjustResize, so the bottom bars / chat box / buttons sit ABOVE the keyboard and the layout never slides or zooms.
  // Here we only remove iPhone's grey "prev / next / done" strip and fix the blank gap iOS sometimes leaves after the keyboard closes.
  function startKeyboard() {
    var K = plugin('Keyboard');
    function setup() {
      try { if (K && K.setAccessoryBarVisible) Promise.resolve(K.setAccessoryBarVisible({ isVisible: false })).catch(function () {}); } catch (e) {}
      try { if (K && K.setResizeMode) Promise.resolve(K.setResizeMode({ mode: 'native' })).catch(function () {}); } catch (e) {}
    }
    setup();
    function settle() {
      try {
        var vv = window.visualViewport;
        // iOS can leave the page shifted / a blank band after the keyboard closes: put the viewport back without moving the scroll position
        if (vv && (vv.offsetTop > 0 || vv.pageTop > (window.pageYOffset || 0) + 1)) window.scrollTo(window.pageXOffset || 0, window.pageYOffset || 0);
        document.documentElement.scrollLeft = 0;
      } catch (e) {}
    }
    window.addEventListener('keyboardDidHide', function () { settle(); setTimeout(settle, 120); setTimeout(settle, 350); });
    window.addEventListener('keyboardDidShow', function () { try { document.documentElement.scrollLeft = 0; } catch (e) {} });
    document.addEventListener('focusout', function () { setTimeout(settle, 250); }, true);
    document.addEventListener('visibilitychange', function () { if (document.visibilityState === 'visible') setup(); });
  }
  try { startKeyboard(); } catch (e) {}

  // ---- 5c) "Turn on location" like Android (NeshLocation) ----
  // Android shows Google's "Turn on device location" dialog. iPhone cannot switch location on by itself, so this asks for the
  // permission (the normal iOS popup) and, if the customer had said No earlier, offers a button that opens NESH's page in Settings.
  var NeshLocation = {
    enable: function () {
      return new Promise(function (resolve) {
        try {
          var G = plugin('Geolocation'), AL = plugin('AppLauncher');
          if (!G || !G.checkPermissions) { resolve({ enabled: true }); return; }
          function granted(r) { return !!r && (r.location === 'granted' || r.coarseLocation === 'granted'); }
          G.checkPermissions().then(function (r) {
            if (granted(r)) { resolve({ enabled: true }); return; }
            if (r && r.location === 'denied') { settingsSheet(); return; }
            G.requestPermissions().then(function (r2) {
              if (granted(r2)) resolve({ enabled: true }); else if (r2 && r2.location === 'denied') settingsSheet(); else resolve({ enabled: false });
            }).catch(function () { resolve({ enabled: false }); });
          }).catch(function () { resolve({ enabled: true }); });
          function settingsSheet() {
            var ov = document.createElement('div');
            ov.style.cssText = 'position:fixed;left:0;top:0;right:0;bottom:0;z-index:2147483000;background:rgba(0,0,0,.45);display:flex;align-items:flex-end;justify-content:center';
            var box = document.createElement('div');
            box.style.cssText = 'width:100%;max-width:480px;background:#fff;border-radius:22px 22px 0 0;padding:20px 18px calc(18px + env(safe-area-inset-bottom,0px));box-sizing:border-box;text-align:center;font-family:Inter,Poppins,sans-serif;color:#2B2410';
            box.innerHTML = '<div style="font-weight:800;font-size:18px;margin:2px 0 6px">Location is off for NESH</div><div style="font-size:14px;line-height:1.45;color:#6B5E3D;margin:0 6px 16px">Turn on Location for NESH in Settings to see shops near you.</div>';
            function btn(t, primary, fn) {
              var b = document.createElement('button'); b.type = 'button'; b.textContent = t;
              b.style.cssText = 'display:block;width:100%;padding:14px;margin-top:8px;border:0;border-radius:14px;font-weight:800;font-size:16px;' + (primary ? 'background:#F2B705;color:#2B2410' : 'background:transparent;color:#7a6a3a');
              b.addEventListener('click', fn); box.appendChild(b);
            }
            function done(v) { try { ov.remove(); } catch (e) {} resolve({ enabled: v }); }
            btn('Open Settings', true, function () { try { if (AL && AL.openUrl) AL.openUrl({ url: 'app-settings:' }).catch(function () {}); } catch (e) {} done(false); });
            btn('Not now', false, function () { done(false); });
            ov.appendChild(box); document.body.appendChild(ov);
          }
        } catch (e) { resolve({ enabled: false }); }
      });
    }
  };
  try {
    if (!C.Plugins) C.Plugins = {};
    if (!C.Plugins.NeshLocation) C.Plugins.NeshLocation = NeshLocation;
  } catch (e) {
    try { Object.defineProperty(C.Plugins, 'NeshLocation', { value: NeshLocation, configurable: true }); } catch (x) {}
  }

  // ---- 5d) Smooth + cool: the page has ~130 endless decorative animations and ~28 blurred panels. While the finger scrolls,
  // the animations pause (so the phone only does the scrolling), and they resume 150 ms after the scroll stops.
  // Older / small iPhones (class nesh-lite) also skip the live blur, which is what makes a phone hot.
  try {
    var ps = document.createElement('style');
    ps.textContent =
      
      'html.nesh-ios.nesh-lite *{-webkit-backdrop-filter:none!important;backdrop-filter:none!important}';
    (document.head || document.documentElement).appendChild(ps);
  } catch (e) {}

  // ---- 5e) Every iPhone width, full screen ----
  // The page is built as a 420 px column centred on the screen. iPhone Plus / Pro Max models are 428-440 pt wide, so a column of
  // 420 px leaves cream strips on both sides and looks like a web page in a box. On phones (<= 500 px) let the page and the
  // fixed bars / sheets use the whole width. Small iPhones (320-390) already fit, bigger ones now fill the screen.
  try {
    var ws = document.createElement('style');
    ws.textContent =
      '@media (max-width:500px){' +
      'html.nesh-ios #app,html.nesh-ios #area-unavail,html.nesh-ios #nesh-fnav,html.nesh-ios #nesh-bnav,html.nesh-ios #ab-nav,html.nesh-ios #ab-chats-ov,' +
      'html.nesh-ios #fo-ov,html.nesh-ios #nz-bar,html.nesh-ios #offline-bar,html.nesh-ios .cart-bar,html.nesh-ios .order-progress-bar,' +
      'html.nesh-ios .home-cart-stack,html.nesh-ios .loc-sheet,html.nesh-ios .order-summary-sheet,html.nesh-ios .order-summary-sheet.cart-page{max-width:none!important}' +
      'html.nesh-ios .home-cart-stack{width:calc(100% - 24px)!important}' +
      '}';
    (document.head || document.documentElement).appendChild(ws);
  } catch (e) {}

  // ---- 6) Native iPhone feel: no zoom, swipe from the left edge = back ----
  // NATIVE_FEEL = false switches this whole block off.
  function startNativeFeel() {
    // a) no pinch zoom and no double-tap zoom anywhere in the app (Leaflet map pinch is NOT affected: it uses touch events, not gesture events)
    ['gesturestart', 'gesturechange', 'gestureend'].forEach(function (n) {
      document.addEventListener(n, function (e) { try { e.preventDefault(); } catch (x) {} }, { passive: false });
    });
    try {
      var zs = document.createElement('style');
      zs.textContent = 'html.nesh-ios,html.nesh-ios body{touch-action:manipulation}';
      (document.head || document.documentElement).appendChild(zs);
    } catch (e) {}

    // b) iOS zooms into any text field whose font is smaller than 16px when it is tapped. Raise such a field to 16px only while it is
    //    being used (big fields such as the OTP boxes are never touched) and put its own size back afterwards.
    var bumped = null, oldInline = '';
    function isText(el) {
      if (!el || !el.tagName) return false;
      var t = el.tagName;
      if (t === 'TEXTAREA' || t === 'SELECT') return true;
      if (t !== 'INPUT') return false;
      return !/^(checkbox|radio|range|file|button|submit|reset|hidden|color|image)$/i.test(el.type || 'text');
    }
    function bump(el) {
      try {
        if (!isText(el) || el === bumped) return;
        var fs = parseFloat(getComputedStyle(el).fontSize);
        if (!(fs < 16)) return;
        unbump();
        bumped = el; oldInline = el.style.fontSize || '';
        el.style.setProperty('font-size', '16px', 'important');
      } catch (e) {}
    }
    function unbump() {
      try {
        if (bumped) { bumped.style.removeProperty('font-size'); if (oldInline) bumped.style.fontSize = oldInline; }
      } catch (e) {}
      bumped = null; oldInline = '';
    }
    document.addEventListener('touchstart', function (e) { bump(e.target); }, { passive: true, capture: true });
    document.addEventListener('focusin', function (e) { bump(e.target); }, true);
    document.addEventListener('focusout', unbump, true);

    // c) swipe in from the left edge = the same "back" the Android back button does (closes the open sheet / screen).
    //    It never closes the app (iPhone apps do not do that); on the home screen it simply does nothing.
    var sx = 0, sy = 0, st = 0, on = false;
    document.addEventListener('touchstart', function (e) {
      on = false;
      try {
        if (e.touches.length !== 1) return;
        var t = e.touches[0];
        if (t.clientX > 22) return;
        var el = e.target;
        if (el && el.closest && el.closest('input,textarea,select,[contenteditable="true"],#nesh-upi-ov')) return;
        sx = t.clientX; sy = t.clientY; st = Date.now(); on = true;
      } catch (x) {}
    }, { passive: true, capture: true });
    document.addEventListener('touchend', function (e) {
      if (!on) return;
      on = false;
      try {
        var t = e.changedTouches && e.changedTouches[0];
        if (!t) return;
        var dx = t.clientX - sx, dy = Math.abs(t.clientY - sy);
        if (dx >= 70 && dy <= 45 && dx > dy * 2 && Date.now() - st <= 700 && typeof window.neshHandleBack === 'function') window.neshHandleBack();
      } catch (x) {}
    }, { passive: true, capture: true });
    document.addEventListener('touchcancel', function () { on = false; }, { passive: true, capture: true });

    // d) a light "tick" from the Taptic Engine when a bottom-bar tab is tapped, like a native tab bar
    var lastTick = 0;
    document.addEventListener('click', function (e) {
      try {
        var el = e.target && e.target.closest ? e.target.closest('#nesh-fnav button,#nesh-bnav button,#ab-nav button,.add-btn,.lc-add,.tr-add,.qty-wrap button,.mp-qty button,.lc-stp button,.tr-stepper button,.cart-btn,.btn-primary,.cp-pay') : null;
        if (!el) return;
        var now = Date.now();
        if (now - lastTick < 120) return;
        lastTick = now;
        var H = plugin('Haptics');
        if (H && H.impact) Promise.resolve(H.impact({ style: 'LIGHT' })).catch(function () {});
      } catch (x) {}
    }, { passive: true, capture: true });
  }
  if (NATIVE_FEEL) { try { startNativeFeel(); } catch (e) {} }

  // ---- 5) Refer & Earn: no other platform inside the iOS app (Guideline 2.3.10) ----
  try {
    window.__rfPlat = 'iphone';   // the shared message then carries only the iPhone link
    var rf = document.createElement('style');
    rf.textContent = 'html.nesh-ios .rf-plat{display:none!important}';
    (document.head || document.documentElement).appendChild(rf);
  } catch (e) {}

  // ---- 6) "Browse demo area" on the "Not available in your area" screen (for App Review) ----
  // Shows only when Test Location is switched ON in the Operator Panel. Switch it off after approval.
  setInterval(function () {
    if (document.hidden) return;
    try {
      var skip = document.getElementById('au-skip-btn');
      if (!skip) return;
      var b = document.getElementById('nesh-demo-btn');
      if (!b) {
        b = document.createElement('button');
        b.type = 'button';
        b.id = 'nesh-demo-btn';
        b.className = 'au-btn';
        b.textContent = 'Browse demo area';
        b.style.cssText = 'display:none;margin-top:10px;background:transparent;color:#2B2410;border:2px solid #2B2410';
        b.addEventListener('click', function () {
          var open = document.getElementById('au-loc-btn'), test = document.getElementById('browse-loc-test-btn');
          if (open) open.click();                 // the picker prepares the test-location button
          if (test) test.click();                 // picks the test location and confirms it
        });
        skip.parentNode.insertBefore(b, skip);
      }
      var want = window.TEST_LOCATION ? '' : 'none';
      if (b.style.display !== want) b.style.display = want;
    } catch (e) {}
  }, 1000);
  // ---- 7) Profile screen: #app already leaves room for the status bar, so the yellow header must not add it again ----
  try {
    var pf = document.createElement('style');
    pf.textContent = 'html.nesh-ios #app #screen-nprofile .npf-head{padding-top:14px!important}';
    (document.head || document.documentElement).appendChild(pf);
  } catch (e) {}

  // ---- 8) Notification question before Apple's own prompt: one "Continue" button, no "Not now" (App Review 5.1.1) ----
  // Only the text and the second button change; the box itself keeps the app's normal design.
  (function () {
    function start() {
      var ov = document.getElementById('info-modal-overlay');
      if (!ov) return;
      new MutationObserver(function () {
        try {
          if (!ov.classList.contains('show')) return;
          var t = document.getElementById('info-modal-title');
          if (!t || t.textContent.indexOf('\uD83D\uDD14') !== 0) return;   // only the bell (notification) question
          var no = document.getElementById('info-modal-cancel-btn'), ok = document.getElementById('info-modal-ok-btn');
          if (no) no.style.display = 'none';
          if (ok) ok.textContent = 'Continue';
        } catch (e) {}
      }).observe(ov, { attributes: true, attributeFilter: ['class'] });
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
  })();

  // ---- 9) Location box before Apple's own prompt: only "Continue", no "Not now" (App Review 5.1.1) ----
  // Once Apple's question has been answered, a way out is shown again so nobody gets stuck.
  (function () {
    function start() {
      try {
        var ov = document.getElementById('loc-off-overlay');
        if (!ov) return;
        var busy = false;
        function set(el, key, text) {
          if (el && el.dataset.neshSet !== key) { el.dataset.neshSet = key; el.textContent = text; }
        }
        function update() {
          if (busy || !ov.classList.contains('show')) return;
          var G = window.Capacitor.Plugins.Geolocation;
          if (!G || !G.checkPermissions) return;
          busy = true;
          function paint(notAsked) {
            busy = false;
            var no = document.getElementById('loc-off-later-btn'), ok = document.getElementById('loc-off-enable-btn');
            if (notAsked) {
              if (no) no.style.display = 'none';
              if (ok && !ok.disabled) set(ok, 'continue', 'Continue');
            } else if (no) {
              no.style.display = '';
              set(no, 'manual', 'Search location manually');
            }
          }
          G.checkPermissions().then(function (r) {
            paint(!!r && /^prompt/.test(r.location));
          }).catch(function () { paint(false); });
        }
        new MutationObserver(function (muts) {
          // the page rewrites the texts every time the box opens: forget what was set before
          if (muts.some(function (m) { return m.target === ov && m.attributeName === 'class'; })) {
            ['loc-off-later-btn', 'loc-off-enable-btn'].forEach(function (id) {
              var el = document.getElementById(id); if (el) delete el.dataset.neshSet;
            });
          }
          update();
        }).observe(ov, { attributes: true, childList: true, subtree: true, attributeFilter: ['class', 'disabled'] });
        update();
      } catch (e) {}
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
  })();
})();

/* iOS only: light native haptic tick when a tab, chip or category is tapped. */
(function () {
  'use strict';
  var C = window.Capacitor;
  try { if (!C || C.getPlatform() !== 'ios') return; } catch (e) { return; }
  document.addEventListener('click', function (e) {
    try {
      var H = C.Plugins && C.Plugins.Haptics;
      if (H && e.target.closest('.nf-tab,.food-chip,.cat-card,[role="tab"]')) H.impact({ style: 'LIGHT' }).catch(function () {});
    } catch (x) {}
  }, { passive: true, capture: true });
})();

/* iOS only: remove two "this is a website" signs. */
(function () {
  'use strict';
  var C = window.Capacitor;
  try { if (!C || C.getPlatform() !== 'ios') return; } catch (e) { return; }

  // 1) Ordinary web links open in an in-app sheet with a Done button, not by jumping out to Safari.
  //    Links that belong to another app (Maps, WhatsApp, stores, social, UPI, tel) are left as they were.
  var OTHER_APP = /(^|\.)(google\.[a-z.]+|goo\.gl|apple\.com|wa\.me|whatsapp\.com|t\.me|instagram\.com|facebook\.com|youtube\.com|youtu\.be)$/i;
  function inApp(href) {
    try {
      var B = C.Plugins && C.Plugins.Browser, u = new URL(href, location.href);
      if (!B || !/^https?:$/.test(u.protocol) || u.host === location.host || OTHER_APP.test(u.hostname)) return false;
      B.open({ url: u.href, presentationStyle: 'popover' }).catch(function () {});
      return true;
    } catch (e) { return false; }
  }
  var realOpen = window.open;
  window.open = function (url) {
    if (url && inApp(String(url))) return { closed: false, close: function () {}, focus: function () {} };
    return realOpen.apply(window, arguments);
  };
  document.addEventListener('click', function (e) {
    var a = e.target && e.target.closest ? e.target.closest('a[href^="http"]') : null;
    if (a && !e.defaultPrevented && inApp(a.href)) e.preventDefault();
  });

  // 2) Drop mouse "hover" styles, which stay stuck on a button after a tap.
  function clean(list, owner) {
    for (var i = list.length - 1; i >= 0; i--) {
      var r = list[i];
      if (r.selectorText) {
        if (r.selectorText.split(',').every(function (s) { return s.indexOf(':hover') > -1; })) owner.deleteRule(i);
      } else if (r.cssRules && r.deleteRule) clean(r.cssRules, r);
    }
  }
  window.addEventListener('load', function () {
    Array.prototype.forEach.call(document.styleSheets, function (s) { try { clean(s.cssRules, s); } catch (e) {} });
  });
})();

/* iOS only: AI consent sheet styling, mic button out of the way while scrolling, tile label. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent =
    '#nesh-ai-ask>div{font-family:-apple-system,system-ui,sans-serif!important;border-radius:24px 24px 0 0!important}' +
    '#nesh-ai-ask a{display:inline-block;margin:0 16px 4px 0;color:#7a5a00!important;font-weight:600;text-decoration:none}' +
    '#nesh-ai-ask button{font-family:inherit;color:#2B2410!important;min-height:50px;border-radius:14px!important}' +
    '#nesh-ai-ask button:not([data-y]){color:#6b6b6b!important;font-weight:600}' +
    '#nv-fab{transition:opacity .2s}' +
    'html.nesh-scrolling #nv-fab{opacity:.15!important;pointer-events:none!important}';
  (document.head || document.documentElement).appendChild(st);
  var t, dim = null;
  document.addEventListener('scroll', function () {
    if (!dim) {
      dim = document.getElementById('nv-fab');
      if (dim) { dim.style.opacity = '.15'; dim.style.pointerEvents = 'none'; }
    }
    clearTimeout(t);
    t = setTimeout(function () {
      if (dim) { dim.style.opacity = ''; dim.style.pointerEvents = ''; }
      dim = null;
    }, 700);
  }, { passive: true, capture: true });
  window.addEventListener('load', function () {
    Array.prototype.forEach.call(document.querySelectorAll('span'), function (s) {
      if (s.innerHTML === 'Notifi-<br>cations') s.innerHTML = 'Alerts<br>&nbsp;';
    });
  });
})();

/* iOS only: start the location countdown only AFTER the permission question has been answered. */
(function () {
  'use strict';
  var C = window.Capacitor;
  try { if (!C || C.getPlatform() !== 'ios') return; } catch (e) { return; }
  var real, wrapped, asking = null;
  function permission() {
    if (asking) return asking;
    var G = C.Plugins && C.Plugins.Geolocation;
    if (!G || !G.checkPermissions) return Promise.resolve();
    asking = G.checkPermissions().then(function (s) {
      if (!s || String(s.location).indexOf('prompt') !== 0) return;
      return G.requestPermissions().then(function () {
        // restart the splash so that its own time limit also counts from now
        try { if (window.neshSplash) window.neshSplash.show(['loc']); } catch (e) {}
      });
    }).catch(function () {}).then(function () { asking = null; });
    return asking;
  }
  // index.html creates neshFastFix later, so wrap it at the moment it is assigned
  Object.defineProperty(window, 'neshFastFix', {
    configurable: true,
    get: function () { return wrapped; },
    set: function (fn) {
      real = fn;
      wrapped = typeof fn !== 'function' ? fn : function (o) {
        var cancelled = false, stop = null;
        permission().then(function () { if (!cancelled) stop = real(o); });
        return function () { cancelled = true; if (stop) stop(); };
      };
    }
  });
})();

/* iOS only: "Browse demo area" on the location choice screen too (for App Review, who may tap "Don't Allow").
   Visible only while Test Location is ON in the Operator Panel. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  setInterval(function () {
    if (document.hidden) return;
    try {
      var search = document.getElementById('oc-search-btn');
      if (!search) return;
      var b = document.getElementById('nesh-oc-demo');
      if (!b) {
        b = search.cloneNode(false);
        b.id = 'nesh-oc-demo';
        b.textContent = 'Browse demo area';
        b.addEventListener('click', function () {
          search.click(); // closes this screen and prepares the location picker
          var test = document.getElementById('browse-loc-test-btn');
          if (test) { test.style.display = ''; test.click(); } // the app ignores a hidden button
        });
        search.parentNode.insertBefore(b, search.nextSibling);
        b.style.marginTop = '12px';
      }
      var want = window.TEST_LOCATION ? '' : 'none';
      if (b.style.display !== want) b.style.display = want;
    } catch (e) {}
  }, 1000);
})();

/* iOS only: the voice button must not cover "Confirm location". */
(function () {
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  setInterval(function () {
    if (document.hidden) return;
    var fab = document.getElementById('nv-fab'), ok = document.getElementById('browse-loc-confirm-btn');
    if (!fab) return;
    var covered = false;
    if (ok) {
      var r = ok.getBoundingClientRect();
      var top = r.width ? document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2) : null;
      covered = !!top && (top === ok || ok.contains(top));
    }
    fab.style.visibility = covered ? 'hidden' : '';
  }, 1000);
})();

/* iOS only: "Place / area" in the demo area. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  function $(id) { return document.getElementById(id); }
  function loaded() { return !!(window.RESTAURANTS && window.RESTAURANTS.length); }
  function shown(id) { var e = $(id); return !!e && e.getClientRects().length > 0; }
  var demo = false;

  document.addEventListener('click', function (e) {
    var t = e.target && e.target.closest ? e.target.closest('button,[role="button"],li') : null;
    if (!t) return;
    if (t.id === 'browse-loc-test-btn') demo = true;
    else if (t.id === 'browse-loc-gps-btn' || t.id === 'oc-current-btn' || t.closest('#browse-loc-recent,#browse-loc-results')) demo = false;
  }, true);
  setInterval(function () {
    if (document.hidden) return;
    var p = $('loc-place');
    if (demo && p && !p.value && document.activeElement !== p) p.value = (window.TEST_LOCATION && window.TEST_LOCATION.name) || 'Vazhakkad';
  }, 1000);
})();

/* iOS only: Home / Food header fixes (white seam, search under status bar, hero blanking, white loading flash). */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var H = 'html.nesh-ios #screen-home[data-cat=hotel]', S = 'html.nesh-ios #screen-home[data-cat=online_shop]';
  function both(sel) { return H + sel + ',' + S + sel; }
  var st = document.createElement('style');
  st.textContent =
    // 1) thin light line above the search bar: paint 2px of header colour over the seam
    both(' .search-wrap:not(.np-stuck)') + '{margin-top:-1px!important;box-shadow:0 -2px 0 var(--hd,#FFD21F)!important}' +
    // 2) pinned search bar must stop BELOW the status bar, not under it
    H + ' .search-wrap,' + H + ' .search-wrap.nesh-fx{top:env(safe-area-inset-top,0px)!important}' +
    // 3) the offer banner must not fade into an empty block while scrolling
    H + ' #np-banner-slot{opacity:1!important}' +
    // 4) while the page is loading, keep a yellow header instead of a blank white screen
    'html.nesh-ios #screen-home.nesh-pending{min-height:100vh;background:linear-gradient(#FFD21F 0 190px,#FFFCF2 190px)!important}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: steadier scrolling on the shop menu screen. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent =
    // no rubber-band bounce at the top / bottom of the page
    'html.nesh-ios,html.nesh-ios body{overscroll-behavior-y:none}' +
    // keep the sticky search bar and category rail on their own layer so they do not jitter
    'html.nesh-ios #screen-menu #menu-search-wrap,html.nesh-ios #screen-menu #nesh-cat-rail{-webkit-transform:translateZ(0);transform:translateZ(0)}' +
    // the rail had a large empty bottom space that let it scroll by itself and jump
    'html.nesh-ios #screen-menu #menu-body.rail-mode #nesh-cat-rail{padding-bottom:16px!important;overscroll-behavior:contain;scroll-behavior:auto}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: open cards without the blank loading screen; keep search bar and categories still. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  // Build the next screen first, then show it, so there is no empty white page in between.
  function patch() {
    if (typeof window.neshPaintFirst !== 'function' || typeof window.showScreen !== 'function') return;
    window.neshPaintFirst = function (id, render) {
      try { render(); } catch (e) { try { console.error(e); } catch (x) {} }
      window.showScreen(id);
    };
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', patch); else patch();
  var st = document.createElement('style');
  st.textContent =
    'html.nesh-ios body{overflow-x:clip}' +
    'html.nesh-ios #screen-menu #menu-search-wrap,html.nesh-ios #screen-menu #menu-search-wrap .field{transition:none!important}' +
    'html.nesh-ios #screen-menu .nrail-item,html.nesh-ios #screen-menu .nrail-item .nrail-img{transition:none!important;transform:none!important}' +
    'html.nesh-ios #screen-menu #nesh-cat-rail{touch-action:pan-y}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: lighter drawing so scrolling and taps feel quicker. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent =
    // live blur is costly to draw on every scroll frame: switch it off on all iPhones
    'html.nesh-ios *{-webkit-backdrop-filter:none!important;backdrop-filter:none!important;-webkit-tap-highlight-color:transparent}' +
    // decorative banner animations rest while the finger is scrolling
    'html.nesh-ios.nesh-scrolling .np-banner *,html.nesh-ios.nesh-scrolling .nh-hero *{animation-play-state:paused!important}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: cart bar stays above the bottom menu; pictures do not flash when a list is redrawn. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  function start() {
    var st = document.createElement('style');
    st.textContent = 'html.nesh-ios #screen-home .rest-card2{animation:none!important}';
    document.head.appendChild(st);

    function ready(root) {
      var list = root.querySelectorAll ? root.querySelectorAll('#screen-home img') : [];
      for (var i = 0; i < list.length; i++) { list[i].decoding = 'sync'; list[i].loading = 'eager'; }
    }
    var home = document.getElementById('screen-home');
    if (home && window.MutationObserver) {
      new MutationObserver(function () { ready(document); }).observe(home, { childList: true, subtree: true });
      ready(document);
    }

    // Fixed position from CSS only: no timer moving the cart while it is on screen (that made it shake).
    var cs = document.createElement('style');
    cs.textContent =
      'html.nesh-ios .home-cart-stack{animation:none!important;transition:bottom .28s ease!important}' +
      // same movement as Android: above the bottom menu while it shows, slides down when it hides on scroll.
      // Decided by CSS from the menu's state (no timer), so it cannot shake. Abroad mode keeps the page's own rules.
      'html.nesh-ios:not(.nesh-abroad) body #home-cart-stack{bottom:max(12px,env(safe-area-inset-bottom,0px))!important}' +
      ['fnav|--fn-h', 'bnav|--bn-h'].map(function (x) {
        var id = x.split('|')[0], h = 'var(' + x.split('|')[1] + ',62px) + max(8px,calc(env(safe-area-inset-bottom,0px) - 18px))';
        var on = 'html.nesh-ios:not(.nesh-abroad) body:not(.fn-kb):has(#nesh-' + id + '.on:not(.nb-hide))';
        return on + ' #home-cart-stack{bottom:calc(' + h + ' + 10px)!important}' +
          on + ':has(#order-progress-bar.show) #home-cart-stack{bottom:calc(' + h + ' + 94px)!important}' +
          on + ' #order-progress-bar{bottom:calc(' + h + ' + 6px)!important;padding-bottom:0!important}';
      }).join('') +
      'html.nesh-ios:not(.nesh-abroad) body:not(:has(:is(#nesh-fnav,#nesh-bnav).on:not(.nb-hide))):has(#order-progress-bar.show) #home-cart-stack{bottom:calc(env(safe-area-inset-bottom,0px) + 96px)!important}' +
      'html.nesh-ios body.fn-kb:not(:has(#order-progress-bar.show)) #home-cart-stack#home-cart-stack#home-cart-stack{bottom:12px!important}' +
      'html.nesh-ios .home-cart-stack{left:12px!important;right:12px!important;margin:0 auto!important;transform:none!important}' +
      'html.nesh-ios .cart-bar{left:0!important;right:0!important;margin:0 auto!important;transform:none!important;transition:none!important}';
    document.head.appendChild(cs);
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
})();

/* iOS only: bottom menu sits low, like on Android (only a little room for the home indicator). */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent =
    'html.nesh-ios #nesh-bnav,html.nesh-ios #nesh-fnav{bottom:max(8px,calc(env(safe-area-inset-bottom,0px) - 18px))!important;padding:4px!important}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: shop chat header stays below the status bar; the keyboard's return key reads "send". */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent = 'html.nesh-ios #screen-pvchat.active .track-header{padding-top:calc(env(safe-area-inset-top,0px) + 10px)!important}';
  (document.head || document.documentElement).appendChild(st);
  function start() {
    ['pvchat-input', 'taxi-chat-input'].forEach(function (id) {
      var i = document.getElementById(id);
      if (i) i.setAttribute('enterkeyhint', 'send');
    });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
})();

/* iOS only: with an order bar AND a cart bar on screen, the mic button moves above both. */
(function () {
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var st = document.createElement('style');
  st.textContent = 'html.nesh-ios body:has(#order-progress-bar.show):has(#home-cart-stack.on) #nv-fab#nv-fab{bottom:calc(env(safe-area-inset-bottom,0px) + 240px)!important}';
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: do not move the category rail while the page is still scrolling (it shakes on iPhone). */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  function patch() {
    if (typeof window.neshSetRailActive !== 'function') return;
    var last = 0, timer = 0, want = '';
    function move() {
      if (Date.now() - last < 160) { timer = setTimeout(move, 80); return; }
      timer = 0;
      var rail = document.getElementById('nesh-cat-rail'), hit = rail && rail.querySelector('.nrail-item.active');
      if (!hit) return;
      var top = rail.scrollTop, h = rail.clientHeight;
      if (hit.offsetTop < top + 8) rail.scrollTop = Math.max(0, hit.offsetTop - 8);
      else if (hit.offsetTop + hit.offsetHeight > top + h - 8) rail.scrollTop = hit.offsetTop + hit.offsetHeight - h + 8;
    }
    window.addEventListener('scroll', function () { last = Date.now(); }, { passive: true });
    window.neshSetRailActive = function (id) {
      var rail = document.getElementById('nesh-cat-rail');
      if (!rail) return;
      want = id || '';
      Array.prototype.forEach.call(rail.querySelectorAll('.nrail-item'), function (b) {
        b.classList.toggle('active', (b.dataset.cat || '') === want);
      });
      if (!timer) timer = setTimeout(move, 80);
    };
  }
  try { if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', patch); else patch(); } catch (e) {}
})();

/* iOS only: solid backing for the pinned search bar inside a shop, so items do not show through or above it while scrolling. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  var W = ' #screen-menu #menu-search-wrap';
  function solid(sel, c) {
    return sel + '.nesh-pinned{background:' + c + '!important;box-shadow:0 calc(0px - env(safe-area-inset-top,0px)) 0 0 ' + c + '!important}';
  }
  var st = document.createElement('style');
  st.textContent =
    solid('html.nesh-ios' + W, '#fff') +
    solid('html.nesh-ios:not([data-theme=dark]) #screen-menu[data-store="1"] #menu-search-wrap', '#F6F5F0') +
    solid('html.nesh-ios[data-theme=dark]' + W, '#221E15') +
    solid('html.nesh-ios[data-theme=dark] #screen-menu[data-store="1"] #menu-search-wrap', '#221E15');
  (document.head || document.documentElement).appendChild(st);
})();

/* iOS only: pin the search bar with position:fixed (position:sticky trembles on iPhone): inside a shop and on the Food / Mart home.
   A same-size placeholder keeps the list from jumping. Delete this block to go back to the old behaviour. */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  function pin(screen, bar, holdId, allowed) {
    if (!screen || !bar) return;
    var hold = document.createElement('div'), pinned = false, top = 0;
    hold.id = holdId;
    function unpin() {
      if (!pinned) return;
      pinned = false;
      bar.classList.remove('nesh-pinned');
      ['position', 'top', '--nesh-pin-l', '--nesh-pin-w', 'margin'].forEach(function (p) { bar.style.removeProperty(p); });
      if (hold.parentNode) hold.parentNode.removeChild(hold);
    }
    function update() {
      if (!screen.classList.contains('active') || !allowed() || !bar.offsetHeight) return unpin();
      if (pinned) {
        if (hold.getBoundingClientRect().top > top) unpin();
        return;
      }
      var cs = getComputedStyle(bar), r = bar.getBoundingClientRect();
      top = parseFloat(cs.top) || 0;
      if ((window.pageYOffset || 0) <= 0 || r.top > top + 0.5) return;
      hold.style.height = r.height + 'px';
      hold.style.margin = cs.margin;
      hold.style.order = cs.order;          // the home screen arranges its blocks with CSS order
      hold.style.flexShrink = '0';
      bar.parentNode.insertBefore(hold, bar);
      bar.style.setProperty('position', 'fixed', 'important');
      bar.style.setProperty('top', top + 'px', 'important');
      bar.style.setProperty('--nesh-pin-l', r.left + 'px');   // a variable: the page's own script clears inline left / width
      bar.style.setProperty('--nesh-pin-w', r.width + 'px');
      bar.style.setProperty('margin', '0', 'important');
      bar.style.setProperty('box-sizing', 'border-box');
      bar.classList.add('nesh-pinned');
      pinned = true;
    }
    window.addEventListener('scroll', update, { passive: true });
    window.addEventListener('resize', function () { unpin(); update(); });
    try {
      new MutationObserver(function (muts) {
        if (muts.some(function (m) { return m.attributeName === 'data-cat'; })) unpin();
        update();
      }).observe(screen, { attributes: true, attributeFilter: ['class', 'data-cat'] });
    } catch (e) {}
  }
  function start() {
    var st = document.createElement('style');
    st.textContent = 'html.nesh-ios #app .nesh-pinned.nesh-pinned{left:var(--nesh-pin-l)!important;right:auto!important;width:var(--nesh-pin-w)!important;max-width:none!important}';
    document.head.appendChild(st);
    var menu = document.getElementById('screen-menu'), home = document.getElementById('screen-home');
    pin(menu, document.getElementById('menu-search-wrap'), 'nesh-search-hold', function () { return true; });
    pin(home, home && home.querySelector('.search-wrap'), 'nesh-home-search-hold', function () {
      return /^(hotel|online_shop)$/.test(home.getAttribute('data-cat') || '') && window.innerWidth < 1000;
    });
  }
  try { if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start(); } catch (e) {}
})();

/* iOS only: keep the splash service icons turning, also on "lite" iPhones (the splash look stops them there). */
(function () {
  'use strict';
  try { if (!window.Capacitor || window.Capacitor.getPlatform() !== 'ios') return; } catch (e) { return; }
  try {
    var st = document.createElement('style');
    st.textContent =
      'html.nesh-ios.nesh-lite #nesh-splash.show .sp-orbit{animation:spOrb 24s linear infinite}' +
      'html.nesh-ios.nesh-lite #nesh-splash.show .sp-orbit .o i{animation:spOrbBack 24s linear infinite}';
    (document.head || document.documentElement).appendChild(st);
  } catch (e) {}
})();
