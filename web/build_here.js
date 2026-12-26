// "Build here": the friends' form, opened over the game from the button beside
// the radar. The game says where the player stands; nothing else is sent along,
// and nothing is asked of the form's service before the button is pressed.
(function () {
  'use strict';
  // The form's address, https://tally.so/r/<id>. Empty: the button is not shown.
  var FORM = 'https://tally.so/r/OQ0qeA';
  var VERSION = '@VERSION@';

  var panel = null, frame = null, back = null, done = null;

  function make(tag, css, text) {
    var el = document.createElement(tag);
    if (css) el.style.cssText = css;
    if (text) el.textContent = text;
    return el;
  }

  function address(where, inside) {
    var url = new URL(inside ? FORM.replace('/r/', '/embed/') : FORM);
    if (inside) url.searchParams.set('hideTitle', '1');
    Object.keys(where).forEach(function (key) { url.searchParams.set(key, where[key]); });
    // (a plus for a space is not read by everyone)
    return url.href.replace(/\+/g, '%20');
  }

  function open(place, pos, view, closed) {
    if (panel) return;
    done = closed;
    var where = { place: place, pos: pos, view: view, version: VERSION };
    if (window.kbDiscs && window.kbDiscs.cover) window.kbDiscs.cover(true);
    var font = 'font-family:system-ui,sans-serif;';
    panel = make('div', 'position:fixed;inset:0;z-index:50;background:#fff4d9;color:#14292b;display:flex;' +
      'flex-direction:column;padding:0 env(safe-area-inset-right) 0 env(safe-area-inset-left);' + font);
    panel.id = 'kb-build';
    panel.dir = 'rtl';
    panel.lang = 'he';
    panel.setAttribute('role', 'dialog');
    panel.setAttribute('aria-label', 'בנו כאן');
    var head = make('div', 'flex:none;display:flex;align-items:center;gap:12px;background:#0c6468;color:#fff;padding:6px 12px');
    head.appendChild(make('div', 'flex:1;min-width:0;font-size:19px;font-weight:700', 'בנו כאן'));
    var out = make('a', 'color:#fff;font-size:14px;padding:12px 4px', 'לפתוח בדף נפרד');
    out.href = address(where, false);
    out.target = '_blank';
    out.rel = 'noopener';
    head.appendChild(out);
    back = make('button', font + 'font-size:16px;font-weight:700;border:0;border-radius:12px;background:#ffd95e;' +
      'color:#14292b;min-height:44px;padding:0 16px;cursor:pointer', 'חזרה למשחק');
    back.type = 'button';
    back.addEventListener('click', close);
    head.appendChild(back);
    panel.appendChild(head);
    var room = make('div', 'position:relative;flex:1;min-height:0');
    room.appendChild(make('div', 'position:absolute;inset:0;display:flex;align-items:center;justify-content:center;' +
      'text-align:center;padding:20px;font-size:17px', 'הטופס נטען. אם הוא לא מופיע, אפשר לפתוח אותו בדף נפרד.'));
    frame = make('iframe', 'position:relative;display:block;width:min(680px,100%);height:100%;margin:0 auto;border:0');
    frame.title = 'טופס: מה לבנות כאן';
    frame.src = address(where, true);
    room.appendChild(frame);
    panel.appendChild(room);
    document.body.appendChild(panel);
    back.focus();
  }

  function close() {
    if (!panel) return;
    panel.remove();
    panel = frame = back = null;
    if (window.kbDiscs && window.kbDiscs.cover) window.kbDiscs.cover(false);
    var canvas = document.getElementById('canvas');
    if (canvas) canvas.focus();
    if (done) done();
    done = null;
  }

  window.addEventListener('keydown', function (e) {
    if (panel && e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); close(); }
  }, true);

  window.kbBuild = {
    ready: function () { return !!FORM; },
    open: open,
    close: close,
    address: address
  };
})();
