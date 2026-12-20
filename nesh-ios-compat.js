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

  var C = window.Capacitor;
  var isIOS = false;
  try { isIOS = !!(C && C.getPlatform && C.getPlatform() === 'ios'); } catch (e) {}
  if (!isIOS) return;

  try { document.documentElement.classList.add('nesh-ios'); } catch (e) {}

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
      'html.nesh-ios #nesh-ripple{display:none!important}' +
      'html.nesh-ios a[href*="play.google.com"]{display:none!important}';
    (document.head || document.documentElement).appendChild(st);
  } catch (e) {}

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
})();
