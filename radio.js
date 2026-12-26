// Vehicle radio: four stations of original loops (tools/make_radio_track.py),
// plus an audio file the player picks from their own device. The file stays in
// the browser: it is opened with an object URL and is never uploaded or stored.
(function () {
  'use strict';
  var STATIONS = [
    { name: '94.0 \u05e8\u05d5\u05e7', src: 'radio.mp3' },           // rock
    { name: '101.5 \u05e4\u05d5\u05e4', src: 'radio_pop.mp3' },      // pop
    { name: '88.2 \u05d3\u05d0\u05e0\u05e1', src: 'radio_dance.mp3' }, // dance
    { name: '99.9 \u05d9\u05dd \u05ea\u05d9\u05db\u05d5\u05e0\u05d9', src: 'radio_east.mp3' } // Mediterranean
  ];
  var PICK = '\u05e9\u05d9\u05e8 \u05de\u05d4\u05d8\u05dc\u05e4\u05d5\u05df'; // a song from the phone
  var audio = new Audio();
  audio.loop = true;
  audio.preload = 'auto';
  var driving = false;
  var mapOpen = false;  // the big map is up: keep playing, hide the buttons
  var unlocked = false;
  var objectUrl = null;
  var fileName = '';
  var station = 0;
  var vehicle = 0;
  var tuned = {};   // vehicle number -> station chosen in it
  var box = null;
  var text = null;
  var held = false;     // music from the disc shop is on (web/discs.js)
  var letGo = null;

  function isFile() { return station === STATIONS.length; }

  function sync() {
    if (driving && !held && !document.hidden) {
      var p = audio.play();
      if (p) p.catch(function () {}); // blocked: the next tap retries
    } else {
      audio.pause();
    }
  }

  function label(value) { if (text) text.textContent = value; }

  // Stations keep "broadcasting": tuning in lands where the clock says.
  function seek() {
    if (!isFile() && audio.duration > 0) audio.currentTime = (Date.now() / 1000) % audio.duration;
  }

  function tune(index) {
    station = index;
    var src = isFile() ? objectUrl : STATIONS[station].src;
    if (audio.getAttribute('src') !== src) audio.src = src;
    else seek();
    if (held) {
      // "Disc - to the radio", short enough to stay clear of the player
      label('\u266b \u05d3\u05d9\u05e1\u05e7 \u00b7 \u05dc\u05e8\u05d3\u05d9\u05d5');
      sync();
      return;
    }
    label('\u25c0 ' + (isFile() ? '\u266a ' + fileName : STATIONS[station].name) + ' \u25b6');
    sync();
  }

  function next() {
    if (held) {
      if (letGo) letGo();
      return;
    }
    var count = STATIONS.length + (objectUrl ? 1 : 0);
    tune((station + 1) % count);
    tuned[vehicle] = station;
  }

  // Phones only allow sound that starts from a tap. The game reacts to a tap one
  // frame later, so unlock the player inside the first real tap.
  function onGesture() {
    if (driving) {
      if (audio.paused) sync();
      unlocked = true;
      return;
    }
    if (unlocked) return;
    unlocked = true;
    audio.muted = true;
    var p = audio.play();
    var done = function () { audio.muted = false; sync(); };
    if (p) p.then(done, function () { unlocked = false; audio.muted = false; });
    else done();
  }
  ['touchend', 'pointerup', 'keydown'].forEach(function (name) {
    window.addEventListener(name, onGesture, true);
  });
  document.addEventListener('visibilitychange', sync);
  audio.addEventListener('loadedmetadata', seek);

  function useFile(file) {
    if (objectUrl) URL.revokeObjectURL(objectUrl);
    if (held && letGo) letGo();
    objectUrl = URL.createObjectURL(file);
    fileName = file.name;
    tune(STATIONS.length);
    tuned[vehicle] = station;
  }

  audio.addEventListener('error', function () {
    if (!isFile() || !objectUrl) return;
    URL.revokeObjectURL(objectUrl);
    objectUrl = null;
    tune(0);
    label('\u05d4\u05e7\u05d5\u05d1\u05e5 \u05dc\u05d0 \u05e0\u05ea\u05de\u05da'); // file not supported
  });

  // Real page elements, so the file picker opens from the tap itself.
  function build() {
    var look = 'border-radius:26px;border:2px solid rgba(255,255,255,.6);background:rgba(20,14,24,.65);' +
      'color:#fff;font:600 18px system-ui,sans-serif;cursor:pointer;white-space:nowrap;overflow:hidden;' +
      'text-overflow:ellipsis;user-select:none;-webkit-user-select:none;padding:13px 18px;max-width:46vw';
    box = document.createElement('div');
    box.id = 'kb-radio';
    box.dir = 'rtl';
    box.style.cssText = 'position:fixed;right:10px;z-index:10;display:none;' +
      'flex-direction:column;gap:8px;align-items:flex-end';
    // On a wide screen the game's own "repair" button sits from 18% to 26% down
    // the right edge, so the radio goes below it.
    var place = document.createElement('style');
    place.textContent = '#kb-radio{top:18%}@media (orientation: landscape){#kb-radio{top:29%}}';
    document.head.appendChild(place);
    text = document.createElement('button');
    text.type = 'button';
    text.style.cssText = look;
    text.addEventListener('click', next);
    var pick = document.createElement('label');
    pick.style.cssText = look + ';font-size:15px;padding:8px 14px';
    var words = document.createElement('span');
    words.textContent = '\u266a ' + PICK;
    var input = document.createElement('input');
    input.type = 'file';
    input.accept = 'audio/*,.mp3,.m4a,.aac,.wav';
    input.style.display = 'none';
    input.addEventListener('change', function () {
      if (input.files && input.files[0]) useFile(input.files[0]);
      input.value = '';
    });
    pick.appendChild(words);
    pick.appendChild(input);
    box.appendChild(text);
    box.appendChild(pick);
    document.body.appendChild(box);
    tune(station);
    box.style.display = driving && !mapOpen ? 'flex' : 'none';
  }
  if (document.body) build();
  else document.addEventListener('DOMContentLoaded', build);

  window.kbRadio = {
    hold: function (on, release) {
      letGo = on ? release : null;
      if (held === !!on) return;
      held = !!on;
      tune(station);
    },
    underMap: function (value) {
      mapOpen = value;
      if (box) box.style.display = driving && !mapOpen ? 'flex' : 'none';
    },
    setDriving: function (value, number) {
      driving = !!value;
      if (box) box.style.display = driving && !mapOpen ? 'flex' : 'none';
      if (driving) {
        vehicle = number || 0;
        var wanted = tuned[vehicle] !== undefined ? tuned[vehicle] : vehicle % STATIONS.length;
        if (wanted === STATIONS.length && !objectUrl) wanted = 0;
        tune(wanted);
      } else {
        sync();
      }
    }
  };
})();
