#!/usr/bin/env python3
"""Make the game's short sounds from scratch (numpy), so there is nothing to
licence.

  python3 tools/make_sfx.py        # writes game/sounds/*.wav
"""
import os
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds")
RATE = 22050
rng = np.random.default_rng(1994)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def envelope(x, attack=0.01, release=0.05):
    n = len(x)
    a, r = int(attack * RATE), int(release * RATE)
    env = np.ones(n)
    env[:a] = np.linspace(0, 1, a)
    env[n - r:] *= np.linspace(1, 0, r)
    return x * env


def glide(freqs, seconds):
    """A tone whose pitch runs through `freqs`."""
    f = np.interp(t(seconds), np.linspace(0, seconds, len(freqs)), freqs)
    return np.cumsum(f) * 2 * np.pi / RATE


def save(name, x, level=0.7):
    os.makedirs(OUT, exist_ok=True)
    x = x / max(np.abs(x).max(), 1e-6) * level
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def horn():
    """Two beeps of a small 1990s car."""
    s = t(0.22)
    beep = sum(np.sign(np.sin(2 * np.pi * f * s)) * 0.5 + np.sin(2 * np.pi * f * s) for f in (420, 525))
    beep = envelope(beep, 0.008, 0.03)
    save("horn", np.concatenate([beep, np.zeros(int(0.09 * RATE)), beep]), 0.5)


def bark():
    def one(base):
        p = glide([base, base * 1.5, base * 0.8], 0.14)
        voice = sum(np.sin(p * k) / k for k in range(1, 8))
        return envelope(voice + rng.standard_normal(len(voice)) * 0.35, 0.006, 0.08)
    save("bark", np.concatenate([one(330), np.zeros(int(0.12 * RATE)), one(300)]), 0.6)


def meow():
    p = glide([520, 820, 700, 430], 0.6)
    voice = np.sin(p) + 0.45 * np.sin(2 * p) + 0.25 * np.sin(3 * p)
    save("meow", envelope(voice, 0.08, 0.25), 0.4)


def crash():
    """Metal and glass: a hard burst, a low knock and a short ring."""
    s = t(0.55)
    n = rng.standard_normal(len(s))
    burst = n * np.exp(-s * 11)
    knock = np.sin(glide([140, 55], 0.55)) * np.exp(-s * 8) * 2.2
    ring = sum(np.sin(2 * np.pi * f * s) for f in (1270, 1910, 2730)) * np.exp(-s * 15) * 0.35
    save("crash", envelope(burst + knock + ring, 0.002, 0.1), 0.85)


def thud():
    s = t(0.2)
    body = np.sin(glide([170, 60], 0.2)) * np.exp(-s * 18)
    soft = np.convolve(rng.standard_normal(len(s)), np.ones(24) / 24, mode="same") * np.exp(-s * 30) * 2
    save("thud", envelope(body + soft, 0.003, 0.05), 0.6)


if __name__ == "__main__":
    crash()
    thud()
    horn()
    bark()
    meow()
