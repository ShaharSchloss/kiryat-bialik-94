// Spoken conversations: the Hebrew voice that already lives on the player's own
// device (Web Speech API). No audio files and no recordings of anyone.
// Nothing is spoken when the device has no Hebrew voice, so that an English
// voice never tries to read Hebrew.
(function () {
  'use strict';
  var synth = window.speechSynthesis;
  if (!synth || !window.SpeechSynthesisUtterance) return;
  var voices = [];
  var unlocked = false;
  var pending = 0;

  function load() { voices = synth.getVoices() || []; }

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

  function say(text, female, pitch) {
    load();
    var voice = pick(female);
    // An empty list means "not loaded yet": ask for Hebrew and let it choose.
    if (!voice && voices.length) return false;
    var p = pitch;
    // A voice of the other sex is bent a little further, never so far that it
    // starts to ring.
    if (voice && sounds(voice) && sounds(voice) !== (female ? 'f' : 'm')) p += female ? 0.05 : -0.07;
    p = Math.max(0.85, Math.min(1.15, p));
    hush();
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
    if (pending) { window.clearTimeout(pending); pending = 0; }
    synth.cancel();
    duck(false);
  }

  // Phones allow speech only after it was first started from a real tap, and the
  // game reacts to a tap one frame too late for that.
  function unlock() {
    if (unlocked) return;
    unlocked = true;
    var u = new SpeechSynthesisUtterance(' ');
    u.volume = 0;
    synth.speak(u);
  }

  load();
  if (synth.addEventListener) synth.addEventListener('voiceschanged', load);
  ['touchend', 'mouseup', 'keydown'].forEach(function (type) {
    window.addEventListener(type, unlock, { capture: true });
  });
  document.addEventListener('visibilitychange', function () { if (document.hidden) hush(); });
  window.addEventListener('pagehide', hush);

  window.kbVoice = { say: say, hush: hush };
})();
