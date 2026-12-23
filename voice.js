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

  function pick(female) {
    var all = hebrew();
    var want = female ? 'f' : 'm';
    for (var i = 0; i < all.length; i++) if (sounds(all[i]) === want) return all[i];
    return all[0] || null;
  }

  function say(text, female, pitch) {
    load();
    var voice = pick(female);
    // An empty list means "not loaded yet": ask for Hebrew and let it choose.
    if (!voice && voices.length) return false;
    var u = new SpeechSynthesisUtterance(text);
    u.lang = 'he-IL';
    var p = pitch;
    if (voice) {
      u.voice = voice;
      // A voice that already matches needs much less bending.
      if (sounds(voice) === (female ? 'f' : 'm')) p = 1 + (pitch - (female ? 1.15 : 0.82)) * 0.6;
    }
    u.pitch = Math.max(0.5, Math.min(1.8, p));
    u.rate = 1.02;
    synth.cancel();
    synth.speak(u);
    return true;
  }

  function hush() { synth.cancel(); }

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
