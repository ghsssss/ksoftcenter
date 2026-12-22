/* sc_compat.js - minimal Asuswrt/Merlin web-UI compatibility layer for the standalone
 * software-center pages served by our private uhttpd (port 9992).
 * Provides the handful of globals from state.js/popup.js/general.js that KoolShare
 * pages reference, plus a small top navigation bar. */
(function () {
  var cs = document.currentScript;
  var vm = cs && cs.src && cs.src.match(/[?&]v=([^&]+)/);
  window.SC_VERSION = vm ? vm[1] : '';
  window.tabtitle = window.tabtitle || [[]];
  window.tablink = window.tablink || [[]];
  window.lan_ipaddr = window.lan_ipaddr || (window.location && window.location.hostname) || '127.0.0.1';
  window.productid = window.productid || 'BE10000';
  window.Model = window.Model || 'BE10000';
  window.SC_PORT = 9992;
  /* ASUS pages expect these globals from state.js / softcenter.js */
  window.systime_millsec = window.systime_millsec || Date.now();
  window.boottime = window.boottime || 0;
})();

function show_menu(cb) {
  try { if (!window.tabtitle) { window.tabtitle = [[]]; window.tablink = [[]]; } } catch (e) {}
  var tb = document.getElementById('TopBanner');
  if (tb && !tb.getAttribute('data-sc-built')) {
    tb.setAttribute('data-sc-built', '1');
    var v = window.SC_VERSION ? ('?v=' + window.SC_VERSION) : '';
    tb.innerHTML =
      '<div class="sc-nav">' +
        '<a href="/Module_Softcenter.html' + v + '">软件中心</a>' +
        '<a href="/Module_Softsetting.html' + v + '">离线安装</a>' +
      '</div>';
  }
  if (typeof cb === 'function') { try { cb(); } catch (e) { if (window.console) console.error(e); } }
}

/* common stubs from ASUS state.js / general.js / popup.js */
function hide_lock() {}
function showLoading() {}
function hideLoading() {}
function doConnect() {}
function verifyFields() { return true; }
function done_validating() { return true; }
function alert_msg(msg) { try { alert(msg); } catch (e) {} }
function trim(s) { return (s === null || typeof s === 'undefined') ? '' : String(s).replace(/^\s+|\s+$/g, ''); }
window.trim = trim;
function refreshpage() { try { window.location.reload(); } catch (e) {} }
window.refreshpage = refreshpage;
function get_radio_value(name) {
  var els = document.getElementsByName(name);
  for (var i = 0; i < els.length; i++) { if (els[i].checked) return els[i].value; }
  return '';
}
window.get_radio_value = get_radio_value;
function showToast(msg) {
  var t = document.getElementById('sc_toast');
  if (!t) {
    t = document.createElement('div');
    t.id = 'sc_toast';
    t.className = 'sc-toast';
    document.body.appendChild(t);
  }
  t.textContent = msg || '';
  t.style.display = 'block';
  clearTimeout(window.__scToastTimer);
  window.__scToastTimer = setTimeout(function () { t.style.display = 'none'; }, 2600);
}
window.showToast = showToast;

/* the center page calls E(id) from softcenter.js; keep a safe fallback */
if (typeof window.E !== 'function') {
  window.E = function (e) { return (typeof e === 'string') ? document.getElementById(e) : e; };
}
