// Spoken conversations: a ready-made recording of the line when there is one
// (voices/<line>.mp3, fetched only when it is about to be heard), otherwise the
// Hebrew voice that already lives on the player's own device (Web Speech API).
// The device voice stays silent when it has no Hebrew, so that an English voice
// never tries to read it.
(function () {
  'use strict';
  var synth = window.speechSynthesis;
  if (!window.SpeechSynthesisUtterance) synth = null;
  var voices = [];
  var unlocked = false;
  var pending = 0;

  // One player for all recordings: phones let an element that was once started
  // from a tap play whatever it is given later.
  var LATE = 4000;  // a file that has not started by then gives way to the device voice
  var clip = new Audio();
  clip.preload = 'auto';
  var turn = 0;     // goes up with every line, so that a late answer is ignored
  var state = 0;    // 0 quiet, 1 the recording is on its way, 2 it is heard,
                    // 3 the device voice took over from it
  var late = 0;

  function load() { voices = (synth && synth.getVoices()) || []; }

  // Android writes "he_IL" and some systems still use the old code "iw".
  function hebrew() {
    return voices.filter(function (v) {
      return /^(he|iw)([-_]|$)/i.test(v.lang || '');
    });
  }

  // Browsers do not say who a voice sounds like, so go by the known names.
  function sounds(v) {
    if (/carmit|hila|female|\u05e0\u05e9\u05d9/i.test(v.name)) return 'f';
    if (/asaf|avri|\bmale|\u05d2\u05d1\u05e8\u05d9/i.test(v.name)) return 'm';
    return '';
  }

  // How good a voice is likely to sound, told from what it calls itself: the
  // neural and downloaded "enhanced" ones are far less metallic than the small
  // built-in ones.
  function quality(v) {
    var id = (v.name || '') + ' ' + (v.voiceURI || '');
    var score = 0;
    if (/natural|neural|wavenet/i.test(id)) score += 40;
    if (/premium/i.test(id)) score += 30;
    if (/enhanced|\u05de\u05e9\u05d5\u05e4\u05e8/i.test(id)) score += 20;
    if (/online|network|google/i.test(id) || v.localService === false) score += 10;
    if (/compact|espeak/i.test(id)) score -= 20;
    return score;
  }

  // Quality and fit together: only a clearly better voice beats one of the right sex.
  function pick(female) {
    var want = female ? 'f' : 'm';
    var best = null;
    var top = -1e9;
    hebrew().forEach(function (v) {
      var score = quality(v) + (sounds(v) === want ? 25 : 0);
      if (score > top) { best = v; top = score; }
    });
    return best;
  }

  // One utterance per sentence gives a breath between them.
  function sentences(text) {
    var out = text.match(/[^.!?]+[.!?]*/g) || [text];
    return out.map(function (s) { return s.trim(); }).filter(Boolean);
  }

  // Music from the disc shop goes down while someone speaks.
  function duck(on, ms) {
    if (window.kbDiscs) window.kbDiscs.duck(on, ms);
  }

  function utter(text, voice, pitch, last) {
    var u = new SpeechSynthesisUtterance(text);
    u.lang = 'he-IL';
    if (voice) u.voice = voice;
    u.pitch = pitch;
    u.rate = 0.92;
    if (last) u.onend = u.onerror = function () { duck(false); };
    synth.speak(u);
  }

  // A tenth of a second of silence, for the first tap.
  function silence() {
    var n = 800;
    var bytes = new Uint8Array(44 + n);
    var view = new DataView(bytes.buffer);
    var word = function (at, letters) {
      for (var i = 0; i < 4; i++) bytes[at + i] = letters.charCodeAt(i);
    };
    word(0, 'RIFF'); view.setUint32(4, 36 + n, true); word(8, 'WAVE');
    word(12, 'fmt '); view.setUint32(16, 16, true); view.setUint16(20, 1, true);
    view.setUint16(22, 1, true); view.setUint32(24, 8000, true); view.setUint32(28, 8000, true);
    view.setUint16(32, 1, true); view.setUint16(34, 8, true);
    word(36, 'data'); view.setUint32(40, n, true);
    bytes.fill(128, 44);
    return 'data:audio/wav;base64,' + window.btoa(String.fromCharCode.apply(null, bytes));
  }

  // The recording of a line; the device voice reads `text` when it cannot be had.
  function play(id, seconds, text, female, pitch) {
    hush();
    var mine = turn;
    state = 1;
    var instead = function () {
      if (mine !== turn || state !== 1) return;
      say(text, female, pitch);
      state = 3;
    };
    clip.onplaying = function () {
      if (mine !== turn || state !== 1) return;
      window.clearTimeout(late);
      state = 2;
      duck(true, seconds * 1000 + 3000);
      // Should the connection drop half way, do not wait for the end for ever.
      late = window.setTimeout(function () { if (mine === turn) hush(); }, seconds * 1000 + 3000);
    };
    clip.onended = function () { if (mine === turn) hush(); };
    // Broken off in the middle: the rest is left unsaid rather than begun again.
    clip.onerror = function () { if (state === 2 && mine === turn) hush(); else instead(); };
    clip.muted = false;
    clip.src = 'voices/' + id + '.mp3';
    // Counted in small steps, so that a moment in which the whole page stands
    // still (a busy phone) is not taken for a slow connection.
    var left = LATE;
    var wait = function () {
      left -= 250;
      if (left < 0) instead();
      else late = window.setTimeout(wait, 250);
    };
    wait();
    var p = clip.play();
    if (p) p.catch(instead);
  }

  function say(text, female, pitch) {
    hush();
    if (!synth) return false;
    load();
    var voice = pick(female);
    // An empty list means "not loaded yet": ask for Hebrew and let it choose.
    if (!voice && voices.length) return false;
    var p = pitch;
    // A voice of the other sex is bent a little further, never so far that it
    // starts to ring.
    if (voice && sounds(voice) && sounds(voice) !== (female ? 'f' : 'm')) p += female ? 0.05 : -0.07;
    p = Math.max(0.85, Math.min(1.15, p));
    var start = function () {
      pending = 0;
      duck(true, 2500 + text.length * 130);
      var parts = sentences(text);
      parts.forEach(function (s, i) { utter(s, voice, p, i === parts.length - 1); });
    };
    // Chrome may swallow speech queued in the same instant as a cancel.
    pending = window.setTimeout(start, 60);
    return true;
  }

  function hush() {
    turn++;
    state = 0;
    window.clearTimeout(late);
    if (!clip.paused) clip.pause();
    if (pending) { window.clearTimeout(pending); pending = 0; }
    if (synth) synth.cancel();
    duck(false);
  }

  // Phones allow speech only after it was first started from a real tap, and the
  // game reacts to a tap one frame too late for that.
  function unlock() {
    if (unlocked) return;
    unlocked = true;
    if (state === 0) {
      clip.src = silence();
      var p = clip.play();
      if (p) p.catch(function () {});
    }
    if (!synth) return;
    var u = new SpeechSynthesisUtterance(' ');
    u.volume = 0;
    synth.speak(u);
  }

  load();
  if (synth && synth.addEventListener) synth.addEventListener('voiceschanged', load);
  ['touchend', 'mouseup', 'keydown'].forEach(function (type) {
    window.addEventListener(type, unlock, { capture: true });
  });
  document.addEventListener('visibilitychange', function () { if (document.hidden) hush(); });
  window.addEventListener('pagehide', hush);

  window.kbVoice = { say: say, play: play, hush: hush, state: function () { return state; } };
})();
