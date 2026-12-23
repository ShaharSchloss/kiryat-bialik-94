// Car radio. Plays radio.mp3 (an original loop), or an audio file the player
// picks from their own device. The file stays in the browser: it is opened with
// an object URL and is never uploaded or stored.
(function () {
  'use strict';
  var DEFAULT_SRC = 'radio.mp3';
  var DEFAULT_LABEL = '\u266a \u05d1\u05d7\u05e8 \u05e9\u05d9\u05e8 \u05de\u05d4\u05d8\u05dc\u05e4\u05d5\u05df'; // choose a song from the phone
  var audio = new Audio(DEFAULT_SRC);
  audio.loop = true;
  audio.preload = 'auto';
  var driving = false;
  var unlocked = false;
  var objectUrl = null;
  var box = null;
  var text = null;

  function sync() {
    if (driving && !document.hidden) {
      var p = audio.play();
      if (p) p.catch(function () {}); // blocked: the next tap retries
    } else {
      audio.pause();
    }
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

  function label(value) { if (text) text.textContent = value; }

  function useFile(file) {
    if (objectUrl) URL.revokeObjectURL(objectUrl);
    objectUrl = URL.createObjectURL(file);
    audio.src = objectUrl;
    label('\u266a ' + file.name);
    sync();
  }

  audio.addEventListener('error', function () {
    if (!objectUrl) return;
    URL.revokeObjectURL(objectUrl);
    objectUrl = null;
    audio.src = DEFAULT_SRC;
    label('\u05d4\u05e7\u05d5\u05d1\u05e5 \u05dc\u05d0 \u05e0\u05ea\u05de\u05da'); // file not supported
    sync();
  });

  // A real page element, so the file picker opens from the tap itself.
  function build() {
    box = document.createElement('label');
    box.id = 'kb-radio';
    box.dir = 'rtl';
    box.style.cssText = 'position:fixed;top:18%;right:10px;z-index:10;display:none;' +
      'max-width:38vw;padding:13px 18px;border-radius:26px;border:2px solid rgba(255,255,255,.6);' +
      'background:rgba(20,14,24,.65);color:#fff;font:600 18px system-ui,sans-serif;cursor:pointer;' +
      'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;user-select:none;-webkit-user-select:none';
    text = document.createElement('span');
    text.textContent = DEFAULT_LABEL;
    var input = document.createElement('input');
    input.type = 'file';
    input.accept = 'audio/*,.mp3,.m4a,.aac,.wav';
    input.style.display = 'none';
    input.addEventListener('change', function () {
      if (input.files && input.files[0]) useFile(input.files[0]);
      input.value = '';
    });
    box.appendChild(text);
    box.appendChild(input);
    document.body.appendChild(box);
    box.style.display = driving ? 'block' : 'none';
  }
  if (document.body) build();
  else document.addEventListener('DOMContentLoaded', build);

  window.kbRadio = {
    setDriving: function (value) {
      driving = !!value;
      if (box) box.style.display = driving ? 'block' : 'none';
      sync();
    }
  };
})();
