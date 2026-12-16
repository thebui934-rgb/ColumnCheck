/* ColumnCheck desktop add-on: licence check and update check, inside the app.
   Inserted into ColumnCheck.html by tools/build_package.sh. */
(function () {
  var VERSION = '__VERSION__';
  var REPO = '__REPO__';
  var JWK = { kty: 'RSA', n: '__JWK_N__', e: '__JWK_E__', alg: 'RS256', ext: true };
  var LS_KEY = 'cc_licence_key';
  var MACHINE = window.CC_MACHINE || '';

  function ls(k, v) { try { if (v === undefined) return localStorage.getItem(k); if (v === null) localStorage.removeItem(k); else localStorage.setItem(k, v); } catch (e) { return null; } }
  function b64u(s) { s = s.replace(/-/g, '+').replace(/_/g, '/'); while (s.length % 4) s += '='; var b = atob(s), a = new Uint8Array(b.length); for (var i = 0; i < b.length; i++) a[i] = b.charCodeAt(i); return a; }
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function css(t) { var s = document.createElement('style'); s.textContent = t; document.head.appendChild(s); }
  css('#ccLic{position:fixed;inset:0;background:rgba(15,42,68,.92);z-index:99999;display:flex;align-items:center;justify-content:center;font:13px Segoe UI,Arial,sans-serif}' +
      '#ccLic .b{background:#fff;width:560px;padding:20px 22px;border-radius:6px;box-shadow:0 8px 30px rgba(0,0,0,.4)}' +
      '#ccLic h3{margin:0 0 10px;color:#0F2A44;font-size:16px}#ccLic textarea{width:100%;height:90px;box-sizing:border-box;font:11px Consolas,monospace;margin:8px 0}' +
      '#ccLic .e{color:#C62828;min-height:16px}#ccLic button,#ccUpd button,#ccUpd a{font:12px Segoe UI,Arial;padding:5px 12px;border:1px solid #888;border-radius:3px;background:#f3f3f3;cursor:pointer;color:#000;text-decoration:none}' +
      '#ccLic .p{background:#1F4E79;color:#fff;border-color:#1F4E79}' +
      '#ccUpd{position:fixed;left:0;right:0;bottom:0;z-index:99998;background:#FFF4CE;border-top:2px solid #F2A900;padding:8px 14px;font:12px Segoe UI,Arial,sans-serif;display:flex;gap:10px;align-items:center}' +
      '#ccUpd .t{flex:1;white-space:pre-wrap;max-height:90px;overflow:auto}#ccUpd a{background:#1F4E79;color:#fff;border-color:#1F4E79}');

  async function verify(key) {
    var parts = String(key || '').replace(/\s+/g, '').split('.');
    if (parts.length !== 2 || !parts[0] || !parts[1]) throw new Error(key && key.trim() ? 'this is not a ColumnCheck key' : 'no key entered');
    var payload = b64u(parts[0]), sig = b64u(parts[1]);
    var pub = await crypto.subtle.importKey('jwk', JWK, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
    if (!(await crypto.subtle.verify('RSASSA-PKCS1-v1_5', pub, sig, payload))) throw new Error('the key signature is not valid');
    var lic = JSON.parse(new TextDecoder().decode(payload));
    if (lic.product !== 'ColumnCheck') throw new Error('this key is for another product');
    var exp = new Date(lic.expires + 'T23:59:59');
    if (isNaN(exp) || exp < new Date()) throw new Error('this licence expired on ' + lic.expires);
    if (lic.machine && lic.machine !== MACHINE) throw new Error('this licence is locked to another computer');
    lic.daysLeft = Math.floor((exp - new Date()) / 86400000);
    return lic;
  }

  function askKey(msg) {
    return new Promise(function (done) {
      var d = document.createElement('div'); d.id = 'ccLic';
      d.innerHTML = '<div class="b"><h3>ColumnCheck V' + VERSION + ' – licence</h3><div>' + esc(msg) + '</div>' +
        '<div style="margin-top:8px">Paste your licence key below.' + (MACHINE ? ' To request one, send this Machine ID to the app owner: <b>' + MACHINE + '</b>' : '') + '</div>' +
        '<textarea spellcheck="false"></textarea><div class="e"></div>' +
        '<div style="text-align:right;margin-top:6px"><button class="p">Activate</button></div></div>';
      document.body.appendChild(d);
      var ta = d.querySelector('textarea'), er = d.querySelector('.e');
      ta.focus();
      d.querySelector('button').onclick = async function () {
        try { var lic = await verify(ta.value); ls(LS_KEY, ta.value.replace(/\s+/g, '')); d.remove(); done(lic); }
        catch (e) { er.textContent = 'Not accepted: ' + e.message + '.'; }
      };
    });
  }

  function vnum(v) { var p = String(v).replace(/^[vV]/, '').split('.').map(function (x) { return parseInt(x, 10) || 0; }); while (p.length < 3) p.push(0); return p; }
  function newer(a, b) { a = vnum(a); b = vnum(b); for (var i = 0; i < 3; i++) { if (a[i] !== b[i]) return a[i] > b[i]; } return false; }

  async function checkUpdate() {
    if (!REPO || REPO.indexOf('<') >= 0) return;
    try {
      var r = await fetch('https://api.github.com/repos/' + REPO + '/releases/latest', { cache: 'no-store' });
      if (!r.ok) return;
      var j = await r.json(), tag = j.tag_name || '';
      if (!newer(tag, VERSION)) return;
      if (ls('cc_upd_later') === tag + '|' + new Date().toDateString()) return;
      var bar = document.createElement('div'); bar.id = 'ccUpd';
      var notes = (j.body || '').trim(); if (notes.length > 400) notes = notes.slice(0, 400) + ' …';
      bar.innerHTML = '<div class="t"><b>A new version of ColumnCheck is available: ' + esc(tag) + '</b> (you have V' + VERSION + ').' +
        (notes ? '  What\'s new: ' + esc(notes) : '') + '\nTo update: click Download update, run the downloaded Install_ColumnCheck.bat, then reopen ColumnCheck. Your licence and saved work are kept.</div>' +
        '<a href="https://github.com/' + REPO + '/releases/latest/download/Install_ColumnCheck.bat" download>Download update</a><button>Later</button>';
      document.body.appendChild(bar);
      bar.querySelector('button').onclick = function () { ls('cc_upd_later', tag + '|' + new Date().toDateString()); bar.remove(); };
    } catch (e) { /* offline: just carry on */ }
  }

  async function start() {
    var lic = null, saved = ls(LS_KEY) || window.CC_SAVED_KEY || '';
    if (saved) { try { lic = await verify(saved); ls(LS_KEY, saved.replace(/\s+/g, '')); } catch (e) { lic = await askKey('Your licence could not be used: ' + e.message + '.'); } }
    else lic = await askKey('ColumnCheck needs a licence key.');
    if (lic.daysLeft <= 30) setTimeout(function () { alert('Your ColumnCheck licence (licensed to ' + lic.name + ') expires on ' + lic.expires + ', in ' + lic.daysLeft + ' day(s). Ask the app owner for a new key.'); }, 500);
    checkUpdate();
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start); else start();
})();
