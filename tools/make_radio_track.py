#!/usr/bin/env python3
"""Synthesise the car radio's default rock loop (an original piece, no samples).

  python3 tools/make_radio_track.py        # writes web/radio.mp3 (needs numpy, ffmpeg)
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

mix = rhythm_bus * 0.14 + bass_bus * 0.28 + lead_bus * 0.17 + drum_bus * 0.42
mix = np.tanh(mix * 1.3)
mix *= 0.89 / np.abs(mix).max()

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "web", "radio.mp3")
with tempfile.TemporaryDirectory() as tmp:
    wav = os.path.join(tmp, "radio.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((mix * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-b:a", "96k", out], check=True)
print("%s: %.1f s, %d kB" % (os.path.normpath(out), N / SR, os.path.getsize(out) // 1024))
