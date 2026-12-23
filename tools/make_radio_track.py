#!/usr/bin/env python3
"""Synthesise the radio stations: original loops, no samples, no existing songs.

  python3 tools/make_radio_track.py    # writes web/radio*.mp3 (needs numpy, ffmpeg)

radio.mp3 rock, radio_pop.mp3 synth pop, radio_dance.mp3 90s dance,
radio_east.mp3 Mediterranean.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 44100
BPM = 132
EIGHTH = 60.0 / BPM / 2
BARS = 16
N = int(round(BARS * 8 * EIGHTH * SR))
rng = np.random.default_rng(94)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def add(bus, start, sound):
    """Mix into the loop; tails wrap to the start so the loop is seamless."""
    i = int(round(start * SR))
    idx = (np.arange(len(sound)) + i) % N
    np.add.at(bus, idx, sound)


def lowpass(x, width):
    return np.convolve(x, np.ones(width) / width, mode="same")


def saw(freq, t):
    return 2.0 * ((t * freq) % 1.0) - 1.0


def guitar(root, length, muted):
    t = np.arange(int(length * SR)) / SR
    x = sum(saw(midi(n) * d, t) for n in (root, root + 7, root + 12) for d in (0.997, 1.003))
    x = lowpass(np.tanh(x * 1.8), 12 if muted else 7)
    env = np.exp(-t * (14 if muted else 2.2))
    env *= np.minimum(t / 0.004, 1.0) * np.minimum((length - t) / 0.01, 1.0)
    return x * env


def bass(note, length):
    t = np.arange(int(length * SR)) / SR
    x = np.sin(2 * np.pi * midi(note) * t) + 0.35 * saw(midi(note), t)
    return lowpass(x, 20) * np.exp(-t * 3) * np.minimum(t / 0.004, 1) * np.minimum((length - t) / 0.01, 1)


def lead(note, length):
    t = np.arange(int(length * SR)) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(t / 0.3, 1)
    phase = np.cumsum(midi(note) * vib) / SR
    x = lowpass(np.tanh(3 * (2 * (phase % 1) - 1)), 9)
    return x * np.minimum(t / 0.01, 1) * np.minimum((length - t) / 0.05, 1)


def kick():
    t = np.arange(int(0.22 * SR)) / SR
    return np.sin(2 * np.pi * (45 * t + 110 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 16)


def snare():
    t = np.arange(int(0.2 * SR)) / SR
    noise = rng.uniform(-1, 1, len(t))
    return (noise - lowpass(noise, 6)) * np.exp(-t * 22) + 0.6 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28)


def hat(open_=False):
    t = np.arange(int((0.25 if open_ else 0.05) * SR)) / SR
    noise = rng.uniform(-1, 1, len(t))
    return (noise - lowpass(noise, 3)) * np.exp(-t * (12 if open_ else 90))


# E, E, C, D / E, E, G, A (power chords), twice.
ROOTS = [40, 40, 36, 38, 40, 40, 43, 45] * 2
# Rhythm per eighth: x = palm mute, O = ringing chord, . = rest.
RHYTHM = ["O.xxO.xO", "O.xxO.xx", "O..O..O.", "O..O..OO"]
# Lead melody in the second half: (eighth, midi note, eighths held).
MELODY = [
    (0, 71, 3), (3, 74, 1), (4, 76, 4),
    (8, 76, 2), (10, 74, 2), (12, 71, 4),
    (16, 72, 3), (19, 74, 1), (20, 72, 2), (22, 67, 2),
    (24, 69, 6), (30, 71, 2),
    (32, 76, 3), (35, 79, 1), (36, 76, 4),
    (40, 74, 2), (42, 76, 2), (44, 71, 4),
    (48, 74, 3), (51, 71, 1), (52, 74, 2), (54, 79, 2),
    (56, 81, 4), (60, 76, 4),
]

rhythm_bus, bass_bus, lead_bus, drum_bus = (np.zeros(N) for _ in range(4))
for bar, root in enumerate(ROOTS):
    t0 = bar * 8 * EIGHTH
    pattern = RHYTHM[bar % 4]
    for i, ch in enumerate(pattern):
        t = t0 + i * EIGHTH
        if ch != ".":
            held = 1
            while i + held < 8 and pattern[i + held] == ".":
                held += 1
            add(rhythm_bus, t, guitar(root, EIGHTH * (held if ch == "O" else 1), ch == "x"))
        add(bass_bus, t, bass(root - 12, EIGHTH * 0.95))
        add(drum_bus, t, hat(open_=(i == 7 and bar % 4 == 3)) * 0.35)
    for beat in (0, 3, 4):
        add(drum_bus, t0 + beat * EIGHTH, kick() * 1.3)
    for beat in (2, 6):
        add(drum_bus, t0 + beat * EIGHTH, snare() * 0.9)
    if bar % 8 == 7:
        for k in range(4):
            add(drum_bus, t0 + (6 + k * 0.5) * EIGHTH, snare() * 0.6)
for at, note, held in MELODY:
    add(lead_bus, (64 + at) * EIGHTH, lead(note, held * EIGHTH))



def write(name, mix):
    mix = np.tanh(mix * 1.3)
    mix *= 0.89 / np.abs(mix).max()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "web", name)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "radio.wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((mix * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-b:a", "96k", out], check=True)
    print("%s: %.1f s, %d kB" % (os.path.normpath(out), len(mix) / SR, os.path.getsize(out) // 1024))


write("radio.mp3", rhythm_bus * 0.14 + bass_bus * 0.28 + lead_bus * 0.17 + drum_bus * 0.42)


def song(bpm, bars):
    """Set the loop length for add(); returns the length of one eighth."""
    global N
    eighth = 60.0 / bpm / 2
    N = int(round(bars * 8 * eighth * SR))
    return eighth


def env(t, length, attack=0.005, release=0.02):
    return np.minimum(t / attack, 1.0) * np.clip((length - t) / release, 0.0, 1.0)


def pad(notes, length):
    t = np.arange(int(length * SR)) / SR
    x = sum(saw(midi(n) * d, t) for n in notes for d in (0.995, 1.005))
    return lowpass(x, 28) * env(t, length, 0.12, 0.2) / len(notes)


def bell(note, length):
    t = np.arange(int(length * SR)) / SR
    f = midi(note)
    x = np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 6) * np.sin(2 * np.pi * f * 2 * t))
    return x * np.exp(-t * 4) * env(t, length)


def synth(note, length, bright=6):
    t = np.arange(int(length * SR)) / SR
    x = sum(saw(midi(note) * d, t) for d in (0.99, 1.0, 1.01))
    return lowpass(x, bright) * np.exp(-t * 7) * env(t, length)


def pluck(note, length):
    """Karplus-Strong string, close to an oud."""
    n = int(length * SR)
    period = int(SR / midi(note))
    buf = lowpass(rng.uniform(-1, 1, period), 3)
    out = np.empty(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.4975 * (buf[i % period] + buf[(i + 1) % period])
    t = np.arange(n) / SR
    return out * env(t, length, 0.002, 0.03)


def dum():
    t = np.arange(int(0.25 * SR)) / SR
    return np.sin(2 * np.pi * (75 * t + 40 * (1 - np.exp(-t * 25)) / 25)) * np.exp(-t * 13)


def tek():
    t = np.arange(int(0.08 * SR)) / SR
    noise = rng.uniform(-1, 1, len(t))
    return ((noise - lowpass(noise, 3)) * 0.6 + np.sin(2 * np.pi * 900 * t)) * np.exp(-t * 60)


# Synth pop: C, Am, F, G with a bell tune.
e = song(108, 8)
chords, low, tune, drums = (np.zeros(N) for _ in range(4))
TUNE = [(0, 76), (2, 79), (3, 76), (5, 72), (8, 72), (10, 76), (11, 74), (13, 69),
        (16, 77), (18, 76), (19, 72), (21, 69), (24, 74), (26, 79), (27, 77), (29, 74)]
for bar in range(8):
    t0 = bar * 8 * e
    chord = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]][bar % 4]
    add(chords, t0, pad(chord, 8 * e))
    for i in range(8):
        add(low, t0 + i * e, bass(chord[0] - 24 + (12 if i % 4 == 3 else 0), e * 0.9))
        add(drums, t0 + i * e, hat() * 0.3)
    for i in (0, 4):
        add(drums, t0 + i * e, kick())
    for i in (2, 6):
        add(drums, t0 + i * e, snare() * 0.7)
for half in (0, 1):
    for at, note in TUNE:
        add(tune, (half * 32 + at) * e, bell(note, e * 3))
write("radio_pop.mp3", chords * 0.20 + low * 0.26 + tune * 0.22 + drums * 0.36)

# Dance: four on the floor, off-beat bass, a running arpeggio.
e = song(138, 16)
chords, low, tune, drums = (np.zeros(N) for _ in range(4))
for bar in range(16):
    t0 = bar * 8 * e
    root = [45, 45, 41, 43][(bar // 2) % 4]
    add(chords, t0, pad([root + 12, root + 19, root + 24], 8 * e))
    for beat in range(4):
        add(drums, t0 + beat * 2 * e, kick() * 1.4)
        add(drums, t0 + (beat * 2 + 1) * e, hat(open_=True) * 0.3)
        add(low, t0 + (beat * 2 + 1) * e, bass(root - 12, e * 0.9))
    for beat in (1, 3):
        add(drums, t0 + beat * 2 * e, snare() * 0.45)
    if bar >= 4:
        for i in range(16):
            step = [0, 7, 12, 15, 19, 15, 12, 7][i % 8]
            add(tune, t0 + i * e / 2, synth(root + 24 + step, e / 2, 5 if bar % 8 >= 4 else 12))
write("radio_dance.mp3", chords * 0.12 + low * 0.34 + tune * 0.11 + drums * 0.42)

# Mediterranean: maqsum drum pattern, plucked and bowed lines in the Hijaz mode on E.
e = song(100, 8)
chords, low, tune, drums = (np.zeros(N) for _ in range(4))
LINE = [(0, 64, 1), (1, 65, 1), (2, 68, 2), (4, 69, 1), (5, 68, 1), (6, 65, 1), (7, 64, 1),
        (8, 68, 1), (9, 69, 1), (10, 71, 2), (12, 72, 1), (13, 71, 1), (14, 69, 1), (15, 68, 1),
        (16, 71, 1), (17, 72, 1), (18, 74, 2), (20, 72, 1), (21, 71, 1), (22, 69, 1), (23, 68, 1),
        (24, 69, 1), (25, 68, 1), (26, 65, 1), (27, 68, 1), (28, 64, 4)]
for bar in range(8):
    t0 = bar * 8 * e
    root = 40 if bar % 4 != 2 else 41
    add(chords, t0, pad([root + 12, root + 19], 8 * e))
    for i in (0, 4):
        add(low, t0 + i * e, bass(root, e * 1.8))
    for i, hit in enumerate("DT.TD.T."):
        if hit != ".":
            add(drums, t0 + i * e, dum() if hit == "D" else tek() * 0.6)
        else:
            add(drums, t0 + (i + 0.5) * e, tek() * 0.25)
for at, note, held in LINE:
    add(tune, at * e, pluck(note, e * (held + 0.6)))
    add(tune, (at + 0.5) * e, pluck(note, e * 0.5) * 0.5)
    add(tune, (32 + at) * e, lead(note + 12, held * e) * 0.45)
    add(tune, (32 + at) * e, pluck(note, e * (held + 0.6)) * 0.7)
write("radio_east.mp3", chords * 0.09 + low * 0.24 + tune * 0.40 + drums * 0.45)
