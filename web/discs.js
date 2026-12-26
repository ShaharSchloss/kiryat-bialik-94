// The disc shop: choose where the music comes from, YouTube, Spotify or Apple
// Music, and it goes on while you play. Nothing is downloaded or kept here, and
// nothing is asked of any of the three before the player opens the shop.
//
// Each service's own rules decide how it is played:
// - YouTube wants its player on show, 200 x 200 pixels or more with nothing over
//   it, and no sound without picture. So it sits in a corner clear of the buttons.
//   https://developers.google.com/youtube/terms/required-minimum-functionality
// - Spotify does not allow its music inside a game, so its list opens in Spotify
//   itself and plays on from there.
//   https://developer.spotify.com/documentation/embeds/terms
// - Apple Music has a player for web pages: whole songs for its subscribers, short
//   samples for others.
(function () {
  'use strict';
  var KEY = 'kb-discs';
  var SERVICES = {
    youtube: {
      name: 'יוטיוב',
      about: 'שירים שלמים, בדרך כלל עם פרסומות של יוטיוב. הנגן שלהם חייב להישאר גלוי, אז הוא יושב בפינה בזמן המשחק.',
      go: 'לנגן במשחק',
      hint: 'או קישור משלך לסרטון או לפלייליסט ביוטיוב',
      list: [
        { name: 'להיטים ישראליים של שנות ה־90', kind: 'video', id: 'lyG_9ktEqZ4' },
        { name: 'יורודאנס, מיקס למסיבת כיתה', kind: 'video', id: '060UsTql3lo' },
        { name: 'רוק אלטרנטיבי וגראנג׳', kind: 'video', id: 'wP2WBGHDG8o' }
      ]
    },
    spotify: {
      name: 'ספוטיפיי',
      about: 'ספוטיפיי לא מרשה לנגן את השירים שלה בתוך משחק. הפלייליסט ייפתח אצלה, מתחילים לנגן שם וחוזרים לשחק. מה שמתנגן תלוי בחשבון שלך שם.',
      go: 'לפתוח בספוטיפיי',
      hint: 'או קישור משלך מספוטיפיי',
      list: [
        { name: 'רוק ישראלי משנות ה־90', kind: 'playlist', id: '7jzmt28MpfGx5PTonmQOuk' },
        { name: 'שירי שנות ה־90, ישראלי', kind: 'playlist', id: '2ZZTQ6l5SF73jX1GUUedIp' }
      ]
    },
    apple: {
      name: 'אפל מיוזיק',
      about: 'שירים שלמים רק למנויי אפל מיוזיק שמחוברים בנגן שלהם. בלי מנוי שומעים קטע קצר מכל שיר.',
      go: 'לנגן במשחק',
      hint: 'או קישור משלך מאפל מיוזיק',
      list: [
        { name: 'רוק ישראלי של שנות ה־90', kind: 'playlist', land: 'il', id: 'pl.1bd17749cd4b47afb3cb6642058e2381' },
        { name: 'פופ ישראלי של שנות ה־90', kind: 'playlist', land: 'il', id: 'pl.09b810e181b1445286f70068765cc163' },
        { name: 'להיטי שנות ה־90 בעולם', kind: 'playlist', land: 'il', id: 'pl.0d70b7c9be8e4e0b95ebbf5578aaf7a2' }
      ]
    }
  };

  // ------------------------------------------------------------ links

  // What a pasted link points at, or null. Only the parts we know are kept, so
  // that nothing else in it ever reaches the page.
  function parse(text) {
    var url;
    var raw = String(text || '').trim();
    if (!/^https?:\/\//i.test(raw)) raw = 'https://' + raw;
    try { url = new URL(raw); } catch (e) { return null; }
    var host = url.hostname.toLowerCase().replace(/^(www|m)\./, '');
    var bits = url.pathname.split('/').filter(Boolean);
    var video = /^[\w-]{11}$/;
    if (host === 'youtu.be' || host === 'youtube.com' || host === 'music.youtube.com') {
      var id = host === 'youtu.be' ? bits[0] : url.searchParams.get('v');
      if (!id && /^(shorts|live|embed)$/.test(bits[0] || '')) id = bits[1];
      var list = url.searchParams.get('list');
      if (id && video.test(id)) return { service: 'youtube', kind: 'video', id: id };
      if (list && /^[\w-]{10,64}$/.test(list)) return { service: 'youtube', kind: 'list', id: list };
      return null;
    }
    if (host === 'open.spotify.com') {
      if (/^intl-/.test(bits[0] || '')) bits.shift();
      if (/^(playlist|album|track|artist)$/.test(bits[0] || '') && /^[A-Za-z0-9]{22}$/.test(bits[1] || ''))
        return { service: 'spotify', kind: bits[0], id: bits[1] };
      return null;
    }
    if (host === 'music.apple.com' || host === 'embed.music.apple.com') {
      var land = /^[a-z]{2}$/.test(bits[0] || '') ? bits.shift() : 'us';
      var last = bits[bits.length - 1] || '';
      if (/^(playlist|album|song)$/.test(bits[0] || '') && /^(\d{5,14}|pl\.[\w-]{8,64})$/.test(last)) {
        var got = { service: 'apple', kind: bits[0], land: land, id: last };
        var song = url.searchParams.get('i');
        if (song && /^\d{5,14}$/.test(song)) got.song = song;
        return got;
      }
      return null;
    }
    return null;
  }

  function address(disc) {
    if (disc.service === 'spotify') return 'https://open.spotify.com/' + disc.kind + '/' + disc.id;
    return 'https://embed.music.apple.com/' + disc.land + '/' + disc.kind + '/' + disc.id + (disc.song ? '?i=' + disc.song : '');
  }

  // ------------------------------------------------------------ the shop

  var chosen = 'youtube';
  var saved = recall();
  if (saved) chosen = saved.service;
  var shop = null, box = null, chip = null, note = null;
  var disc = null;        // what is in the player
  var tube = null;        // YouTube's player object
  var sounding = false;   // as far as can be told
  var resume = false;
  var place = '';
  var loudness = 100, quiet = false, quietTimer = 0;
  var tubeReady = null;

  function recall() {
    try {
      var got = JSON.parse(localStorage.getItem(KEY));
      if (got && SERVICES[got.service] && /^[\w.-]+$/.test(got.id) && /^[a-z]+$/.test(got.kind)
          && (!got.land || /^[a-z]{2}$/.test(got.land)) && (!got.song || /^\d+$/.test(got.song))) return got;
    } catch (e) { /* nothing kept */ }
    return null;
  }

  function remember(on) {
    if (!saved) return;
    saved.on = on;
    try { localStorage.setItem(KEY, JSON.stringify(saved)); } catch (e) { /* private window */ }
  }

  function make(tag, css, text) {
    var el = document.createElement(tag);
    if (css) el.style.cssText = css;
    if (text) el.textContent = text;
    return el;
  }

  var FONT = 'font-family:system-ui,sans-serif;';
  var BUTTON = FONT + 'font-size:16px;font-weight:600;border-radius:12px;border:1px solid rgba(255,255,255,.28);' +
    'background:#2c242c;color:#f8f1e2;padding:11px 14px;cursor:pointer;min-height:44px;box-sizing:border-box;';

  function focusGame() {
    var canvas = document.getElementById('canvas');
    if (canvas) canvas.focus();
  }

  function open(message) {
    if (shop) shut();
    // The panel would cover the player, which must not be covered: it waits.
    resume = sounding;
    if (tube && sounding) tube.pauseVideo();
    if (box) box.style.display = 'none';
    if (chip) { chip.remove(); chip = null; }
    shop = make('div', 'position:fixed;inset:0;z-index:40;background:rgba(10,7,10,.72);display:flex;' +
      'align-items:center;justify-content:center;overflow:auto;padding:8px;box-sizing:border-box;' + FONT);
    shop.dir = 'rtl';
    shop.lang = 'he';
    shop.id = 'kb-discs';
    draw(message);
    document.body.appendChild(shop);
  }

  function shut() {
    if (shop) shop.remove();
    shop = null;
    if (box) box.style.display = 'flex';
    if (tube && resume) tube.playVideo();
    resume = false;
    focusGame();
  }

  function draw(message) {
    var service = SERVICES[chosen];
    if (chosen === 'youtube') loadTube();
    shop.textContent = '';
    var card = make('div', 'background:#161016;border:2px solid #f5dc74;border-radius:18px;color:#f8f1e2;' +
      'width:min(720px,100%);margin:auto;padding:12px 16px;box-sizing:border-box');
    var head = make('div', 'display:flex;align-items:center;gap:12px;margin-bottom:8px');
    head.appendChild(make('div', 'flex:1;font-size:21px;font-weight:700;color:#f5dc74', 'חנות הדיסקים'));
    var close = make('button', BUTTON, 'סגירה');
    close.type = 'button';
    close.addEventListener('click', shut);
    head.appendChild(close);
    card.appendChild(head);

    var tabs = make('div', 'display:flex;gap:8px;margin-bottom:8px');
    Object.keys(SERVICES).forEach(function (key) {
      var on = key === chosen;
      var tab = make('button', BUTTON + 'flex:1;padding:11px 4px;' + (on ? 'background:#d96b1a;border-color:#f5dc74;' : ''), SERVICES[key].name);
      tab.type = 'button';
      tab.setAttribute('aria-pressed', on ? 'true' : 'false');
      tab.addEventListener('click', function () { chosen = key; draw(); });
      tabs.appendChild(tab);
    });
    card.appendChild(tabs);
    card.appendChild(make('div', 'font-size:14px;line-height:1.4;margin-bottom:8px;color:#ddd2c2', service.about));

    var list = make('div', 'display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:8px');
    service.list.forEach(function (item) {
      var full = Object.assign({ service: chosen }, item);
      var kept = saved && saved.service === chosen && saved.id === item.id;
      list.appendChild(play((kept ? '★ ' : '') + item.name, full));
    });
    card.appendChild(list);

    var own = make('div', 'display:flex;gap:8px;margin-top:8px');
    var field = make('input', BUTTON + 'flex:1;min-width:0;cursor:text;font-weight:400;background:#0d090d');
    field.type = 'url';
    field.dir = 'auto';
    field.placeholder = service.hint;
    field.setAttribute('aria-label', service.hint);
    ['keydown', 'keyup', 'keypress'].forEach(function (name) {
      field.addEventListener(name, function (e) { e.stopPropagation(); });
    });
    var custom = make('button', BUTTON + 'background:#d96b1a', service.go);
    custom.type = 'button';
    custom.addEventListener('click', function () {
      var got = parse(field.value);
      if (!got) { say('זה לא נראה כמו קישור לשיר, למיקס או לפלייליסט. אפשר להעתיק אותו מכפתור השיתוף.'); return; }
      got.name = 'הקישור שלי';
      chosen = got.service;
      if (got.service === 'spotify') window.open(address(got), '_blank', 'noopener');
      choose(got);
    });
    own.appendChild(field);
    own.appendChild(custom);
    card.appendChild(own);
    note = make('div', 'font-size:14px;min-height:18px;margin-top:8px;color:#ffc46b', message || '');
    note.setAttribute('role', 'status');
    card.appendChild(note);
    if (chosen === 'youtube') {
      var small = make('div', 'font-size:12px;color:#a99f94', 'הנגן הוא של יוטיוב: ');
      [['תנאי השימוש', 'https://www.youtube.com/t/terms'], ['מדיניות הפרטיות של גוגל', 'https://policies.google.com/privacy']]
        .forEach(function (link, i) {
          if (i) small.appendChild(document.createTextNode(' · '));
          var a = make('a', 'color:#cfc4b6', link[0]);
          a.href = link[1];
          a.target = '_blank';
          a.rel = 'noopener';
          small.appendChild(a);
        });
      card.appendChild(small);
    }
    shop.appendChild(card);
  }

  // One disc on the shelf. Spotify's is an ordinary link, which phones hand over
  // to the app.
  function play(label, item) {
    var out = item.service === 'spotify';
    var css = BUTTON + 'text-align:right;display:flex;align-items:center;gap:8px;text-decoration:none;';
    var el = make(out ? 'a' : 'button', css, (out ? '↗ ' : '▶ ') + label);
    if (out) {
      el.href = address(item);
      el.target = '_blank';
      el.rel = 'noopener';
    } else {
      el.type = 'button';
    }
    el.addEventListener('click', function () { choose(item); });
    return el;
  }

  function say(text) { if (note) note.textContent = text; }

  function choose(item) {
    saved = { service: item.service, kind: item.kind, id: item.id };
    if (item.land) saved.land = item.land;
    if (item.song) saved.song = item.song;
    resume = false;
    start(item);
    if (shop) { shop.remove(); shop = null; }
    remember(item.service !== 'spotify');
    focusGame();
  }

  // ------------------------------------------------------------ the player

  function loadTube() {
    if (tubeReady) return tubeReady;
    tubeReady = new Promise(function (done, failed) {
      if (window.YT && window.YT.Player) { done(); return; }
      var before = window.onYouTubeIframeAPIReady;
      window.onYouTubeIframeAPIReady = function () { if (before) before(); done(); };
      var script = document.createElement('script');
      script.src = 'https://www.youtube.com/iframe_api';
      script.onerror = failed;
      document.head.appendChild(script);
      window.setTimeout(failed, 15000);
    });
    tubeReady.catch(function () { tubeReady = null; });
    return tubeReady;
  }

  function start(item) {
    stop();
    disc = item;
    if (item.service === 'spotify') {
      hold(true);
      return;
    }
    box = make('div', 'position:fixed;z-index:30;display:flex;flex-direction:row;gap:4px;align-items:flex-start');
    box.id = 'kb-player';
    box.dir = 'ltr';
    var screen = make('div', 'background:#000;border-radius:0;flex:none');
    screen.id = 'kb-screen';
    var inside = make('div', 'width:100%;height:100%');
    screen.appendChild(inside);
    var keys = make('div', 'display:flex;flex-direction:column;gap:6px');
    [['✕', 'לעצור ולסגור את המוזיקה', function () { remember(false); stop(); focusGame(); }],
      ['♫', 'להחליף דיסק', function () { open(); }]].forEach(function (key) {
      var b = make('button', FONT + 'width:40px;height:40px;border-radius:12px;border:1px solid rgba(255,255,255,.5);' +
        'background:rgba(20,14,24,.75);color:#fff;font-size:18px;cursor:pointer;padding:0', key[0]);
      b.type = 'button';
      b.title = key[1];
      b.setAttribute('aria-label', key[1]);
      b.addEventListener('click', key[2]);
      keys.appendChild(b);
    });
    box.appendChild(screen);
    box.appendChild(keys);
    document.body.appendChild(box);
    settle();
    if (item.service === 'apple') {
      var frame = document.createElement('iframe');
      frame.title = 'Apple Music';
      frame.allow = 'autoplay *; encrypted-media *; fullscreen *; clipboard-write';
      frame.setAttribute('sandbox', 'allow-forms allow-popups allow-same-origin allow-scripts ' +
        'allow-storage-access-by-user-activation allow-top-navigation-by-user-activation');
      frame.style.cssText = 'width:100%;height:100%;border:0;background:transparent';
      frame.src = address(item);
      inside.appendChild(frame);
      hold(true);  // whether it plays cannot be seen from here
      return;
    }
    var mine = box;
    var ready = function () { if (box === mine) tubePlayer(inside, item); };
    // Made within the tap itself when it can be, so that phones let it start.
    if (window.YT && window.YT.Player) ready();
    else loadTube().then(ready, function () {
      if (box === mine) { stop(); open('יוטיוב לא נטען. אולי החיבור חסום או איטי.'); }
    });
  }

  function tubePlayer(at, item) {
    var vars = { autoplay: 1, playsinline: 1, rel: 0, loop: 1, origin: location.origin };
    var options = { width: '100%', height: '100%', playerVars: vars, events: {
      onStateChange: function (e) {
        var on = e.data === 1 || e.data === 3;
        if (on !== sounding) { sounding = on; hold(on); }
      },
      onError: function () {
        var name = item.name || '';
        stop();
        remember(false);
        open('יוטיוב לא מאפשר לנגן כאן את "' + name + '". אפשר לבחור דיסק אחר.');
      }
    } };
    if (item.kind === 'list') { vars.listType = 'playlist'; vars.list = item.id; }
    else { options.videoId = item.id; vars.playlist = item.id; }
    tube = new window.YT.Player(at, options);
  }

  function stop() {
    if (tube && tube.destroy) { try { tube.destroy(); } catch (e) { /* already gone */ } }
    tube = null;
    if (box) box.remove();
    box = null;
    disc = null;
    sounding = false;
    quiet = false;
    hold(false);
  }

  // The vehicle radio keeps quiet while this plays.
  function hold(on) {
    if (window.kbRadio && window.kbRadio.hold) window.kbRadio.hold(on, function () {
      if (tube) tube.pauseVideo();
      else if (disc && disc.service === 'apple') { remember(false); stop(); }
      else hold(false);
    });
  }

  // Clear of the radar, the joystick and the clock (sizes as in touch_controls.gd).
  function settle() {
    if (!box && !chip) return;
    var w = window.innerWidth, h = window.innerHeight;
    var scale = Math.min(w / 1280, h / 720);
    var up = h > w;
    var ui = (up ? 1.45 : 1) * scale;
    var apple = disc && disc.service === 'apple';
    var wide = Math.round(Math.max(apple ? 260 : 200, Math.min(356, w * 0.24)));
    var tall = 200;
    // The "build here" button stands beside the radar when there is a form.
    var form = window.kbBuild && window.kbBuild.ready();
    var left = (form ? 390 : 250) * ui + 6, top = 8;
    if (up) { left = 8; top = 250 * ui + 10; }
    else if (top + tall > h - 330 * ui) left = Math.max(left, 344 * ui + 6);
    if (place === 'match' && !up) left = 8;
    if (place === 'match' && up) top = 8;
    if (place === 'shop') { left = 4; top = up ? 4 : h - tall - 4; }
    if (box) {
      // Upright, its two buttons go below it, clear of the radio.
      box.style.flexDirection = up ? 'column' : 'row';
      box.lastChild.style.flexDirection = up ? 'row' : 'column';
      box.style.left = left + 'px';
      box.style.top = top + 'px';
      box.firstChild.style.width = wide + 'px';
      box.firstChild.style.height = tall + 'px';
    }
    if (chip) { chip.style.left = left + 'px'; chip.style.top = top + 'px'; }
  }
  window.addEventListener('resize', settle);

  // No sound from a page that is not on show.
  var hiddenWhilePlaying = false;
  document.addEventListener('visibilitychange', function () {
    if (!tube) return;
    if (document.hidden) {
      hiddenWhilePlaying = sounding;
      if (sounding) tube.pauseVideo();
    } else if (hiddenWhilePlaying) {
      hiddenWhilePlaying = false;
      tube.playVideo();
    }
  });

  // Back on another day: one tap puts the last disc on again.
  function offer() {
    if (!saved || !saved.on || saved.service === 'spotify') return;
    var name = 'הדיסק האחרון';
    SERVICES[saved.service].list.forEach(function (item) { if (item.id === saved.id) name = item.name; });
    chip = make('button', BUTTON + 'position:fixed;z-index:30;background:rgba(20,14,24,.8);max-width:240px', '▶ ' + name);
    chip.type = 'button';
    chip.dir = 'rtl';
    chip.id = 'kb-again';
    chip.addEventListener('click', function () {
      if (chip) { chip.remove(); chip = null; }
      var item = Object.assign({ name: name }, saved);
      choose(item);
    });
    document.body.appendChild(chip);
    settle();
    window.setTimeout(function () { if (chip) { chip.remove(); chip = null; } }, 40000);
  }
  if (document.body) offer();
  else document.addEventListener('DOMContentLoaded', offer);

  window.kbDiscs = {
    open: function () { open(); },
    // 'match' and 'shop' leave other parts of the screen free.
    dock: function (where) { place = where || ''; settle(); },
    // Something else covers the game: the player must not be covered, so it waits.
    cover: function (on) {
      if (on) { resume = sounding; if (tube && sounding) tube.pauseVideo(); }
      if (box) box.style.display = on ? 'none' : 'flex';
      if (chip) chip.style.display = on ? 'none' : '';
      if (!on) { if (tube && resume) tube.playVideo(); resume = false; }
    },
    // Lower under a conversation, for at most `ms`.
    duck: function (on, ms) {
      window.clearTimeout(quietTimer);
      if (!tube || !tube.setVolume || on === quiet) {
        if (on && quiet) quietTimer = window.setTimeout(function () { window.kbDiscs.duck(false); }, ms || 8000);
        return;
      }
      if (on) {
        loudness = tube.getVolume();
        tube.setVolume(Math.round(loudness * 0.3));
        quietTimer = window.setTimeout(function () { window.kbDiscs.duck(false); }, ms || 8000);
      } else {
        tube.setVolume(loudness);
      }
      quiet = on;
    },
    parse: parse
  };
})();
