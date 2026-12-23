#!/usr/bin/env python3
"""Paint the atlas worn by every person in the game (game/textures/people.png):
faces, clothes, shoes, hair and bag. All of it is drawn here, so there are no
third-party assets or licences to track.

  python3 tools/make_people.py

RGB is the paint. Alpha says how much of a pixel takes the person's own colour
(skin, shirt, trousers...): 255 = paint is a light/shade multiplier on that
colour (204 = unchanged), 0 = paint is used as it is (eyes, buttons, laces).

The layout and the two mappings (head and torso) must match character.gd.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "textures")
WIDTH, HEIGHT = 2048, 1024
S = 4  # supersampling
N = 204  # neutral multiplier
rng = np.random.default_rng(1994)


class Region:
    """One rectangle of the atlas, painted large and scaled down."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.paint = Image.new("RGB", (w * S, h * S), (N, N, N))
        self.tint = Image.new("L", (w * S, h * S), 255)

    def _layer(self, draw_fn, color, alpha, blur):
        mask = Image.new("L", self.paint.size, 0)
        draw_fn(ImageDraw.Draw(mask))
        if blur:
            mask = mask.filter(ImageFilter.GaussianBlur(blur * S))
        mask = np.array(mask, float) / 255.0 * alpha
        m = Image.fromarray((mask * 255).astype(np.uint8))
        return m

    def shade(self, draw_fn, value, alpha=1.0, blur=0.0):
        """Darken (value < 204) or lighten the person's own colour."""
        m = self._layer(draw_fn, None, alpha, blur)
        self.paint.paste((value, value, value), (0, 0), m)

    def own(self, draw_fn, color, alpha=1.0, blur=0.0, keep=0.0):
        """Paint a fixed colour; `keep` leaves some of the tint in it."""
        m = self._layer(draw_fn, color, alpha, blur)
        self.paint.paste(color, (0, 0), m)
        self.tint.paste(int(255 * keep), (0, 0), m)

    # Shapes in final-pixel units.
    def line(self, pts, width=1.0):
        return lambda d: d.line([(x * S, y * S) for x, y in pts], fill=255, width=max(1, int(width * S)), joint="curve")

    def ellipse(self, x, y, rx, ry):
        return lambda d: d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=255)

    def poly(self, pts):
        return lambda d: d.polygon([(x * S, y * S) for x, y in pts], fill=255)

    def rect(self, x0, y0, x1, y1):
        return lambda d: d.rectangle([x0 * S, y0 * S, x1 * S, y1 * S], fill=255)

    def noise(self, amount, sx=6.0, sy=6.0):
        """Weave, grain and creases over the whole region."""
        w, h = self.paint.size
        fx = np.fft.fftfreq(w) * sx * S
        fy = np.fft.fftfreq(h) * sy * S
        k = np.exp(-(fx[None, :] ** 2 + fy[:, None] ** 2) * 8.0)
        n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((h, w))) * k).real
        n /= max(n.std(), 1e-6)
        a = np.array(self.paint, float)
        t = np.array(self.tint, float)[..., None] / 255.0
        a *= 1.0 + n[..., None] * amount * (0.35 + 0.65 * t)
        self.paint = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    def put(self, atlas, x, y):
        rgb = self.paint.resize((self.w, self.h), Image.LANCZOS)
        a = self.tint.resize((self.w, self.h), Image.LANCZOS)
        rgba = rgb.convert("RGBA")
        rgba.putalpha(a)
        atlas.paste(rgba, (x, y))


def folds(r, cx, cy, spread_x, spread_y, count, length, angle=0.0, dark=168, light=228, width=1.6):
    """Creases: a dark stroke with a light one just under it."""
    for _ in range(count):
        x = cx + rng.uniform(-spread_x, spread_x)
        y = cy + rng.uniform(-spread_y, spread_y)
        a = angle + rng.uniform(-0.35, 0.35)
        ln = length * rng.uniform(0.6, 1.3)
        bend = rng.uniform(-3.0, 3.0)
        pts = [(x - math.cos(a) * ln / 2, y - math.sin(a) * ln / 2),
               (x, y + bend),
               (x + math.cos(a) * ln / 2, y + math.sin(a) * ln / 2)]
        r.shade(r.line(pts, width), dark, 0.8, 0.9)
        r.shade(r.line([(px, py + width * 1.4) for px, py in pts], width), light, 0.7, 0.9)


# ------------------------------------------------------------------ torso
# 256 x 256: u 0.5 is the middle of the chest, the seam is down the back.
TOP_Y, HEM_Y = 1.50, 0.92


def tx(deg):
    return (0.5 - deg / 360.0) * 256.0


def ty(y):
    return (TOP_Y - y) / (TOP_Y - HEM_Y) * 256.0


def torso_base(r):
    # Light on the chest and shoulder blades, shade down the sides.
    for deg in (90, -90):
        r.shade(r.rect(tx(deg) - 16, ty(1.36), tx(deg) + 16, 256), 168, 0.7, 9)
    r.shade(r.ellipse(tx(0), ty(1.34), 34, 26), 224, 0.8, 12)
    r.shade(r.ellipse(tx(20), ty(1.23), 18, 7), 178, 0.55, 4)  # under the chest
    r.shade(r.ellipse(tx(-20), ty(1.23), 18, 7), 178, 0.55, 4)
    for deg in (0, 180, -180):  # spine and breastbone
        r.shade(r.line([(tx(deg), ty(1.34)), (tx(deg), ty(1.02))], 3), 180, 0.5, 2.5)
    # Waist folds, all round.
    folds(r, 128, ty(1.05), 126, 11, 34, 30, 0.1)
    folds(r, 128, ty(0.96), 126, 6, 14, 22, -0.1)
    # Pull lines from the armpits.
    for deg, sgn in ((82, 1), (-82, -1), (98, -1), (-98, 1)):
        for k in range(3):
            a = (tx(deg), ty(1.33 - k * 0.025))
            b = (tx(deg) + sgn * (20 + k * 5), ty(1.24 - k * 0.04))
            r.shade(r.line([a, b], 1.8), 168, 0.7, 1.1)
    # Side and shoulder seams.
    for deg in (90, -90):
        r.shade(r.line([(tx(deg), ty(1.36)), (tx(deg), 256)], 1.0), 150, 0.8)
    r.shade(r.line([(0, ty(1.425)), (256, ty(1.425))], 0.9), 158, 0.6)


def collar_band(r, depth):
    pts = [(tx(d), ty(1.490 - depth * max(0.0, math.cos(math.radians(d))))) for d in range(-180, 181, 10)]
    r.shade(r.line(pts, 5.5), 160, 0.95)
    r.shade(r.line([(x, y + 3.6) for x, y in pts], 1.0), 236, 0.9)


def hem(r):
    r.shade(r.line([(0, ty(0.945)), (256, ty(0.945))], 1.0), 150, 0.9)
    r.shade(r.line([(0, ty(0.935)), (256, ty(0.935))], 0.8), 232, 0.9)


def top_tee():
    r = Region(256, 256)
    torso_base(r)
    collar_band(r, 0.028)
    hem(r)
    # An invented print: a setting sun over waves (no brand, no text).
    cx, cy = tx(0), ty(1.285)
    r.own(r.ellipse(cx, cy, 17, 17), (40, 62, 112))
    r.own(r.ellipse(cx, cy - 2, 9, 9), (236, 142, 40))
    r.own(r.rect(cx - 12, cy + 1, cx + 12, cy + 9), (40, 62, 112))
    for k in range(3):
        yy = cy + 3 + k * 3.6
        r.own(r.line([(cx - 12 + k * 2, yy), (cx - 5, yy - 1.6), (cx + 1, yy), (cx + 7, yy - 1.6), (cx + 12 - k * 2, yy)], 1.4),
              (222, 224, 214))
    r.noise(0.022, 1.6, 1.6)
    return r


def top_shirt():
    r = Region(256, 256)
    torso_base(r)
    # Placket, buttons, chest pocket, collar points.
    r.shade(r.rect(tx(0) - 5, ty(1.45), tx(0) + 5, 256), 218, 1.0)
    for dx in (-5, 5):
        r.shade(r.line([(tx(0) + dx, ty(1.45)), (tx(0) + dx, 256)], 0.9), 150, 0.9)
    for k in range(6):
        y = ty(1.40 - k * 0.085)
        r.shade(r.ellipse(tx(0), y + 1.2, 3.2, 3.2), 140, 0.9)
        r.own(r.ellipse(tx(0), y, 2.6, 2.6), (232, 228, 212))
        r.own(r.ellipse(tx(0), y, 0.8, 0.8), (90, 80, 68))
    px, py = tx(26), ty(1.34)
    r.shade(r.rect(px - 13, py, px + 13, py + 26), 214, 0.8)
    r.shade(r.line([(px - 13, py), (px - 13, py + 24), (px, py + 29), (px + 13, py + 24), (px + 13, py), (px - 13, py)], 0.9), 146, 0.95)
    r.shade(r.line([(px - 13, py + 5), (px + 13, py + 5)], 0.9), 150, 0.9)
    for sgn in (-1, 1):
        x0 = tx(0)
        pts = [(x0 + sgn * 2, ty(1.455)), (x0 + sgn * 24, ty(1.485)), (x0 + sgn * 17, ty(1.425))]
        r.shade(r.poly([(x, y + 3) for x, y in pts]), 140, 0.8, 1.5)
        r.shade(r.poly(pts), 232, 1.0)
        r.shade(r.line(pts + [pts[0]], 0.9), 150, 1.0)
    r.shade(r.line([(0, ty(1.40)), (64, ty(1.385)), (tx(90), ty(1.40))], 1.0), 150, 0.8)  # back yoke
    r.shade(r.line([(tx(-90), ty(1.40)), (192, ty(1.385)), (256, ty(1.40))], 1.0), 150, 0.8)
    hem(r)
    r.noise(0.03, 1.2, 1.2)
    return r


def top_sweatshirt():
    r = Region(256, 256)
    torso_base(r)
    collar_band(r, 0.02)
    # Ribbed waist band.
    r.shade(r.rect(0, ty(0.985), 256, 256), 188, 0.9)
    for x in range(0, 256, 4):
        r.shade(r.line([(x, ty(0.985)), (x, 256)], 1.2), 150, 0.8)
    r.shade(r.line([(0, ty(0.987)), (256, ty(0.987))], 1.4), 140, 0.9)
    # Zip down the front.
    r.shade(r.rect(tx(0) - 4, ty(1.47), tx(0) + 4, ty(0.985)), 164, 0.9)
    for k in range(int(ty(1.47)), int(ty(0.985)), 3):
        r.own(r.rect(tx(0) - 1.3, k, tx(0) + 1.3, k + 1.6), (176, 178, 182))
    r.own(r.rect(tx(0) - 2, ty(1.40), tx(0) + 2, ty(1.355)), (196, 198, 202))
    for sgn in (-1, 1):  # pocket openings
        a, b = (tx(0) + sgn * 30, ty(1.14)), (tx(0) + sgn * 42, ty(1.02))
        r.shade(r.line([a, b], 3), 140, 0.95)
        r.shade(r.line([(a[0] + sgn * 3, a[1]), (b[0] + sgn * 3, b[1])], 1), 236, 0.9)
    # A pale band across the chest and back, the look of the time.
    r.own(r.rect(0, ty(1.335), tx(0) - 5, ty(1.285)), (226, 222, 208), 0.92, keep=0.1)
    r.own(r.rect(tx(0) + 5, ty(1.335), 256, ty(1.285)), (226, 222, 208), 0.92, keep=0.1)
    r.noise(0.035, 2.0, 2.0)
    return r


def top_striped():
    r = Region(256, 256)
    torso_base(r)
    for k in range(9):
        y = ty(1.40 - k * 0.055)
        r.own(r.rect(0, y, 256, y + 6), (224, 220, 206), 0.85, keep=0.15)
    for deg in (90, -90):
        r.shade(r.line([(tx(deg), ty(1.36)), (tx(deg), 256)], 1.0), 150, 0.6)
    collar_band(r, 0.028)
    hem(r)
    r.noise(0.028, 1.4, 1.4)
    return r


def top_flannel():
    r = Region(256, 256)
    torso_base(r)
    for k in range(0, 256, 30):  # the check: broad dark bands and a thin pale line
        r.shade(r.rect(k, 0, k + 11, 256), 150, 0.55)
        r.shade(r.rect(0, k + 4, 256, k + 15), 150, 0.55)
        r.own(r.rect(k + 20, 0, k + 21.6, 256), (226, 220, 200), 0.6, keep=0.3)
        r.own(r.rect(0, k + 24, 256, k + 25.6), (226, 220, 200), 0.6, keep=0.3)
    r.shade(r.rect(tx(0) - 5, ty(1.45), tx(0) + 5, 256), 206, 0.7)
    for dx in (-5, 5):
        r.shade(r.line([(tx(0) + dx, ty(1.45)), (tx(0) + dx, 256)], 0.9), 130, 0.9)
    for k in range(5):
        r.own(r.ellipse(tx(0), ty(1.39 - k * 0.095), 2.4, 2.4), (40, 34, 30))
    for deg in (-28, 28):
        px, py = tx(deg), ty(1.335)
        r.shade(r.line([(px - 13, py), (px - 13, py + 24), (px, py + 30), (px + 13, py + 24), (px + 13, py), (px - 13, py)], 1.2), 120, 0.95)
    hem(r)
    r.noise(0.03, 1.4, 1.4)
    return r


def top_denim_jacket():
    r = Region(256, 256)
    torso_base(r)
    # Open over a white T-shirt.
    r.own(r.poly([(tx(14), ty(1.50)), (tx(-14), ty(1.50)), (tx(-9), 256), (tx(9), 256)]), (228, 224, 214))
    for s in (-1, 1):
        r.shade(r.line([(tx(s * -14), ty(1.48)), (tx(s * -9), 256)], 2.4), 130, 1.0)
        r.own(r.line([(tx(s * -18), ty(1.45)), (tx(s * -13), 256)], 0.9), (196, 150, 88), 0.8)
        lapel = [(tx(s * -13), ty(1.47)), (tx(s * -34), ty(1.43)), (tx(s * -14), ty(1.34))]
        r.shade(r.poly(lapel), 232, 0.9)
        r.shade(r.line(lapel + [lapel[0]], 1.1), 130, 1.0)
        px, py = tx(s * 33), ty(1.32)
        r.shade(r.rect(px - 13, py, px + 13, py + 7), 176, 0.9)
        r.own(r.ellipse(px, py + 5, 2.0, 2.0), (190, 160, 100))
        r.own(r.line([(px - 13, py), (px + 13, py), (px + 9, py + 40), (px - 9, py + 40), (px - 13, py)], 0.8), (196, 150, 88), 0.8)
    r.shade(r.rect(0, ty(0.985), tx(10), 256), 170, 0.7)
    r.shade(r.rect(tx(-10), ty(0.985), 256, 256), 170, 0.7)
    r.noise(0.045, 0.8, 2.6)
    return r


def top_windbreaker():
    r = Region(256, 256)
    torso_base(r)
    collar_band(r, 0.012)
    r.own(r.poly([(0, ty(1.50)), (256, ty(1.50)), (256, ty(1.36)), (tx(0), ty(1.22)), (0, ty(1.36))]), (64, 56, 138), 0.9, keep=0.12)
    r.own(r.line([(0, ty(1.355)), (tx(0), ty(1.215)), (256, ty(1.355))], 6), (60, 184, 176), 0.92)
    r.own(r.line([(0, ty(1.32)), (tx(0), ty(1.18)), (256, ty(1.32))], 3), (232, 228, 214), 0.92)
    r.shade(r.line([(tx(0), ty(1.49)), (tx(0), 256)], 5), 160, 0.9)
    for k in range(int(ty(1.49)), 250, 3):
        r.own(r.rect(tx(0) - 1.2, k, tx(0) + 1.2, k + 1.5), (170, 172, 176))
    r.shade(r.rect(0, ty(0.975), 256, 256), 168, 0.9)
    folds(r, 128, ty(1.12), 120, 24, 30, 26, 0.6)
    r.noise(0.02, 2.0, 2.0)
    return r


def top_polo():
    r = Region(256, 256)
    torso_base(r)
    r.shade(r.rect(tx(0) - 4, ty(1.49), tx(0) + 4, ty(1.33)), 222, 0.9)
    r.shade(r.line([(tx(0) - 4, ty(1.49)), (tx(0) - 4, ty(1.33)), (tx(0) + 4, ty(1.33)), (tx(0) + 4, ty(1.49))], 0.9), 140, 0.95)
    for k in range(3):
        r.own(r.ellipse(tx(0), ty(1.465 - k * 0.05), 2.0, 2.0), (228, 224, 210))
    for s in (-1, 1):
        pts = [(tx(0) + s * 2, ty(1.47)), (tx(0) + s * 28, ty(1.487)), (tx(0) + s * 20, ty(1.425))]
        r.shade(r.poly(pts), 186, 1.0)
        r.shade(r.line(pts + [pts[0]], 0.9), 134, 1.0)
    r.own(r.rect(tx(24) - 5, ty(1.33), tx(24) + 5, ty(1.305)), (214, 170, 60), 0.9)
    hem(r)
    r.noise(0.035, 0.9, 0.9)
    return r


def track_pants():
    r = Region(256, 256)
    leg_base(r)
    for deg in (90, -90):
        for dx in (-4.0, 4.0):
            r.own(r.line([(lx(deg) + dx, 0), (lx(deg) + dx, ly(0.09))], 2.6), (232, 230, 220), 0.95)
    folds(r, lx(0), ly(0.50), 50, 9, 10, 30, 0.0, 156, 236)
    folds(r, 128, ly(0.16), 126, 12, 30, 24, 0.15, 150, 236, 2.0)
    r.shade(r.rect(0, ly(0.11), 256, 256), 168, 0.9)
    r.noise(0.02, 2.0, 2.0)
    return r


def boots():
    r = Region(256, 160)
    top = 64.0
    for k in range(6):
        y = 30 + k * 15
        r.own(r.line([(top - 12, y), (top + 12, y + 8)], 2.0), (150, 132, 100))
        r.own(r.line([(top + 12, y), (top - 12, y + 8)], 2.0), (150, 132, 100))
        for sx in (-15, 15):
            r.own(r.ellipse(top + sx, y, 1.8, 1.8), (190, 180, 150))
    r.shade(r.rect(0, 128, 256, 160), 236, 0.6, 3)  # polished toe
    r.shade(r.line([(0, 126), (256, 126)], 1.6), 120, 1.0)
    r.own(r.line([(0, 140), (256, 140)], 1.0), (196, 156, 80), 0.7)
    r.own(r.rect(168, 0, 216, 160), (40, 34, 30))
    for k in range(0, 160, 12):
        r.own(r.line([(170, k), (214, k)], 4.0), (20, 18, 16))
    r.noise(0.05, 1.6, 1.6)
    return r


def hightops():
    r = Region(256, 160)
    top = 64.0
    for k in range(7):
        y = 26 + k * 13
        r.own(r.line([(top - 13, y), (top + 13, y + 9)], 2.6), (236, 234, 226))
        r.own(r.line([(top + 13, y), (top - 13, y + 9)], 2.6), (236, 234, 226))
    r.own(r.rect(0, 128, 256, 160), (232, 228, 216))  # rubber toe cap
    for k in range(132, 160, 6):
        r.own(r.line([(0, k), (256, k)], 0.8), (170, 166, 156))
    for u in (0.0, 0.5, 1.0):
        r.own(r.ellipse(u * 256, 30, 11, 11), (232, 228, 216))
        r.own(r.ellipse(u * 256, 30, 6, 6), (190, 50, 44))
        r.shade(r.line([(u * 256 - 24, 12), (u * 256 - 24, 130)], 1.2), 140, 0.9)
    r.own(r.rect(168, 0, 216, 160), (226, 222, 210))
    for k in range(0, 160, 7):
        r.own(r.line([(170, k), (214, k)], 1.4), (160, 156, 148))
    r.noise(0.04, 1.2, 1.2)
    return r


# ------------------------------------------------------------------ hips
# 256 x 96: around the waist, y from 0.995 (top) to 0.80.

def hips():
    r = Region(256, 96)

    def hx(deg):
        return (0.5 - deg / 360.0) * 256.0

    def hy(y):
        return (0.995 - y) / 0.195 * 96.0

    r.shade(r.rect(0, hy(0.86), 256, 96), 192, 0.4, 5)
    # Front pockets, back pockets, seams.
    r.shade(r.line([(hx(0), hy(0.955)), (hx(0), hy(0.90))], 0.9), 168, 0.8)
    for sgn in (-1, 1):
        pts = [(hx(sgn * 14), hy(0.955)), (hx(sgn * 34), hy(0.92)), (hx(sgn * 66), hy(0.905))]
        r.shade(r.line(pts, 1.4), 132, 0.95)
        r.own(r.line([(x, y + 2.4) for x, y in pts], 0.8), (196, 150, 88), 0.8)
        r.own(r.ellipse(pts[0][0] + sgn * -2, hy(0.945), 1.4, 1.4), (190, 160, 110))
        bx = hx(sgn * 152)
        pocket = [(bx - 14, hy(0.935)), (bx + 14, hy(0.935)), (bx + 13, hy(0.855)), (bx, hy(0.835)), (bx - 13, hy(0.855))]
        r.shade(r.poly(pocket), 214, 0.7)
        r.shade(r.line(pocket + [pocket[0]], 1.0), 136, 0.95)
        r.own(r.line([(bx - 11, hy(0.89)), (bx - 4, hy(0.878)), (bx, hy(0.89)), (bx + 4, hy(0.878)), (bx + 11, hy(0.89))], 0.8),
              (196, 150, 88), 0.8)
    r.shade(r.line([(0, hy(0.945)), (64, hy(0.925)), (hx(90), hy(0.945))], 0.9), 148, 0.8)
    # Belt with loops and a buckle.
    r.own(r.rect(0, hy(0.992), 256, hy(0.956)), (62, 42, 28))
    r.own(r.line([(0, hy(0.986)), (256, hy(0.986))], 0.7), (112, 84, 56))
    for deg in (-150, -90, -35, 35, 90, 150):
        r.shade(r.rect(hx(deg) - 3, hy(0.995), hx(deg) + 3, hy(0.95)), 190, 1.0)
        r.own(r.rect(hx(deg) - 3, hy(0.995), hx(deg) + 3, hy(0.95)), (0, 0, 0), 0.0)
    r.own(r.rect(hx(0) - 8, hy(0.995), hx(0) + 8, hy(0.953)), (188, 172, 120))
    r.own(r.rect(hx(0) - 4.5, hy(0.986), hx(0) + 4.5, hy(0.962)), (70, 52, 34))
    r.own(r.line([(hx(0), hy(0.974)), (hx(0) + 8, hy(0.974))], 1.2), (222, 212, 170))
    r.noise(0.05, 0.9, 1.6)
    return r


# ------------------------------------------------------------------ legs
# 256 x 256: y from 0.93 (top) to 0.06; u 0.5 is the front of the leg.

def lx(deg):
    return (0.5 - deg / 360.0) * 256.0


def ly(y):
    return (0.93 - y) / 0.87 * 256.0


def leg_base(r):
    r.shade(r.rect(0, 0, 256, ly(0.82)), 172, 0.7, 8)
    for deg in (90, -90, 180, -180):
        r.shade(r.line([(lx(deg), 0), (lx(deg), 256)], 16), 184, 0.55, 7)


def jeans():
    r = Region(256, 256)
    leg_base(r)
    # Faded thigh and knee.
    r.shade(r.ellipse(lx(0), ly(0.72), 26, 34), 248, 0.75, 11)
    r.shade(r.ellipse(lx(0), ly(0.48), 17, 13), 242, 0.7, 6)
    r.shade(r.ellipse(lx(180), ly(0.72), 30, 26), 232, 0.5, 12)
    for deg in (90, -90):
        r.shade(r.line([(lx(deg), 0), (lx(deg), 256)], 1.2), 130, 0.95)
        for dx in (-3.0, 3.0):
            r.own(r.line([(lx(deg) + dx, 0), (lx(deg) + dx, 256)], 0.7), (190, 146, 88), 0.55)
    folds(r, lx(0), ly(0.88), 40, 8, 8, 34, 0.45, 150, 236)
    folds(r, lx(0), ly(0.50), 40, 9, 9, 26, -0.1, 150, 238)
    folds(r, lx(180), ly(0.50), 40, 7, 10, 30, 0.05, 140, 232, 2.0)
    folds(r, 128, ly(0.15), 126, 10, 34, 24, 0.12, 146, 236, 2.0)
    r.shade(r.line([(0, ly(0.085)), (256, ly(0.085))], 1.1), 140, 0.95)
    r.own(r.line([(0, ly(0.075)), (256, ly(0.075))], 0.8), (190, 146, 88), 0.55)
    r.noise(0.030, 0.8, 2.6)  # denim
    r.noise(0.022, 4.0, 14.0)
    return r


def cargo():
    r = Region(256, 256)
    leg_base(r)
    r.shade(r.line([(lx(0), ly(0.90)), (lx(0), ly(0.09))], 1.4), 236, 0.9)  # crease
    r.shade(r.line([(lx(0) + 2.4, ly(0.90)), (lx(0) + 2.4, ly(0.09))], 1.4), 166, 0.8)
    for deg in (90, -90):
        x = lx(deg)
        r.shade(r.line([(x, 0), (x, 256)], 1.0), 140, 0.9)
        r.shade(r.rect(x - 18, ly(0.69), x + 18, ly(0.54)), 190, 1.0)
        r.shade(r.line([(x - 18, ly(0.69)), (x - 18, ly(0.54)), (x + 18, ly(0.54)), (x + 18, ly(0.69))], 1.0), 132, 1.0)
        r.shade(r.rect(x - 19, ly(0.71), x + 19, ly(0.665)), 224, 1.0)
        r.shade(r.line([(x - 19, ly(0.665)), (x + 19, ly(0.665))], 1.4), 126, 1.0)
        r.own(r.ellipse(x, ly(0.684), 1.8, 1.8), (80, 70, 50))
    folds(r, lx(0), ly(0.50), 50, 8, 8, 28, 0.0, 160, 232)
    folds(r, 128, ly(0.15), 126, 9, 24, 22, 0.1, 160, 232)
    r.shade(r.line([(0, ly(0.085)), (256, ly(0.085))], 1.0), 148, 0.9)
    r.noise(0.035, 1.3, 1.3)
    return r


def shorts():
    """Shorts end at y 0.53; the leg below is bare (the mesh colours it skin)."""
    r = Region(256, 256)
    end = ly(0.53)
    r.shade(r.rect(0, 0, 256, ly(0.82)), 172, 0.7, 8)
    for deg in (90, -90):
        r.shade(r.line([(lx(deg), 0), (lx(deg), end)], 1.2), 140, 0.9)
        r.own(r.line([(lx(deg) - 4, 0), (lx(deg) - 4, end)], 2.2), (230, 228, 220), 0.9)
    folds(r, lx(0), ly(0.82), 44, 10, 8, 30, 0.4, 158, 232)
    folds(r, 128, ly(0.62), 126, 9, 16, 24, 0.0, 162, 230)
    r.shade(r.line([(0, end - 5), (256, end - 5)], 1.0), 146, 0.95)
    r.shade(r.line([(0, end), (256, end)], 2.4), 140, 0.9)
    # The bare leg: knee and shin.
    r.shade(r.ellipse(lx(0), ly(0.50), 12, 8), 226, 0.8, 4)
    r.shade(r.line([(lx(0) - 14, ly(0.47)), (lx(0), ly(0.455)), (lx(0) + 14, ly(0.47))], 1.6), 172, 0.8, 1.5)
    r.shade(r.line([(lx(0), ly(0.42)), (lx(0), ly(0.15))], 5), 224, 0.7, 4)
    r.shade(r.line([(lx(180), ly(0.50)), (lx(180) - 0, ly(0.40))], 2), 170, 0.7, 2)
    # White socks.
    r.own(r.rect(0, ly(0.17), 256, 256), (226, 224, 216))
    for y in (0.162, 0.148):
        r.own(r.rect(0, ly(y), 256, ly(y) + 2.4), (60, 80, 140))
    for x in range(0, 256, 6):
        r.own(r.line([(x, ly(0.135)), (x, 256)], 1.0), (196, 194, 188), 0.8)
    r.noise(0.02, 1.6, 1.6)
    return r


def pleats():
    """A skirt: v runs from the waist (0) to the hem (1) over the whole region."""
    r = Region(256, 256)
    for k in range(20):
        x = k * 12.8
        r.shade(r.poly([(x, 24), (x + 7, 256), (x, 256)]), 158, 0.9, 0.7)
        r.shade(r.line([(x + 1, 24), (x + 8.5, 256)], 1.6), 240, 0.85)
    r.shade(r.rect(0, 0, 256, 26), 184, 1.0)
    r.shade(r.line([(0, 27), (256, 27)], 1.6), 136, 1.0)
    r.shade(r.line([(0, 244), (256, 244)], 1.2), 146, 0.9)
    r.noise(0.035, 1.2, 1.2)
    return r


# ------------------------------------------------------------------ face
# 256 x 256 wrapped round the head, with more pixels at the front.
# v = 0 at the crown, 1 under the chin.

def fx(deg):
    d = max(-180.0, min(180.0, deg))
    return (0.5 - math.copysign(0.5 * (abs(d) / 180.0) ** 0.6, d)) * 256.0


def fy(t):
    return (1.0 - t) * 256.0


def face(female, variant, nose=1.0, lips=1.0, iris=None, age=0):
    r = Region(256, 256)
    # Modelling: jaw, temples, cheeks, the sides of the nose, under the lip.
    r.shade(r.rect(0, fy(0.09), 256, 256), 160, 0.85, 7)
    for s in (-1, 1):
        r.shade(r.ellipse(fx(s * 70), fy(0.30), 16, 30), 180, 0.6, 11)
        r.shade(r.ellipse(fx(s * 62), fy(0.62), 10, 22), 184, 0.55, 8)
        r.own(r.ellipse(fx(s * 36), fy(0.37), 17, 13), (196, 92, 74), 0.20 if female else 0.11, 7, keep=0.55)
        r.shade(r.ellipse(fx(s * 34), fy(0.45), 14, 9), 222, 0.6, 6)  # cheekbone
    r.shade(r.ellipse(fx(0), fy(0.75), 30, 18), 222, 0.7, 10)  # forehead
    # Nose: shade down both sides, a lit bridge, nostrils and the shadow below.
    for s in (-1, 1):
        r.shade(r.line([(fx(s * 5.5), fy(0.57)), (fx(s * 6.5 * nose), fy(0.47)), (fx(s * 10 * nose), fy(0.375))], 3.6), 166, 0.75, 2.2)
        r.shade(r.ellipse(fx(s * 9.5 * nose), fy(0.357), 5.0 * nose, 4.0), 164, 0.85, 1.4)
        r.own(r.ellipse(fx(s * 6.5 * nose), fy(0.338), 3.0 * nose, 1.7), (66, 32, 26), 0.85, 0.6, keep=0.2)
    r.shade(r.line([(fx(0), fy(0.56)), (fx(0), fy(0.40))], 4.0), 232, 0.8, 2.0)
    r.shade(r.ellipse(fx(0), fy(0.315), 9, 3.4), 160, 0.7, 2.0)
    # Eyes.
    for s in (-1, 1):
        ex, ey = fx(s * 21), fy(0.522)
        r.shade(r.ellipse(ex, ey - 2, 15, 11), 164, 0.75, 4.5)  # socket
        white = [(ex - 12.5, ey), (ex - 6.5, ey - 5.2), (ex + 2, ey - 5.8), (ex + 12.5, ey - 0.6),
                 (ex + 5, ey + 4.8), (ex - 4, ey + 5.0)]
        r.own(r.poly(white), (222, 214, 204))
        ix = ex - s * 0.8
        colour = iris or ((70, 46, 28) if variant % 2 == 0 else (58, 78, 64))
        r.own(r.ellipse(ix, ey - 0.6, 4.9, 4.9), colour)
        r.own(r.ellipse(ix, ey - 0.6, 2.3, 2.3), (18, 12, 10))
        r.own(r.ellipse(ix - 1.6, ey - 2.2, 1.2, 1.2), (250, 248, 240))
        lid = [(ex - 12.5, ey + 0.6), (ex - 6, ey - 4.9), (ex + 2, ey - 5.6), (ex + 12.5, ey - 0.8)]
        r.own(r.line(lid, 2.7 if female else 2.0), (44, 26, 20), 0.95)
        r.shade(r.line([(x, y - 4.2) for x, y in lid], 1.3), 158, 0.85, 0.7)  # crease
        r.shade(r.line([(ex - 10, ey + 3.4), (ex, ey + 6.0), (ex + 10, ey + 2.6)], 1.2), 162, 0.8, 0.8)
        if female:
            r.own(r.line([(ex + s * 9, ey - 2), (ex + s * 14.5, ey - 4.5)], 1.6), (40, 24, 18), 0.9)
        # Brows: dark, a shade of the skin.
        lift = (0.0, 1.6, -1.0, 0.8)[variant % 4]
        brow = [(ex - s * -13, ey - 13 + lift), (ex + s * 2, ey - 16.5), (ex - s * 12, ey - 13.5)]
        r.own(r.line(brow, 3.4 if female else 5.6), (50, 32, 22), 0.92, 0.45, keep=0.1)
        for k in range(14):
            t = k / 13.0
            bx = brow[0][0] + (brow[2][0] - brow[0][0]) * t
            r.own(r.line([(bx, ey - 13.5 - math.sin(t * math.pi) * 2.5), (bx + s * 1.6, ey - 16.5 - math.sin(t * math.pi) * 2.0)], 0.8),
                  (48, 30, 20), 0.55)
    # Mouth.
    mx, my = fx(0), fy(0.232)
    half = 24.0 + (0, 2, -1, 1)[variant % 4]
    smile = (1.2, 2.6, -0.3, 1.8)[variant % 4]
    upper = [(mx - half, my - smile), (mx - 8, my - 6.0 * lips), (mx, my - 4.0 * lips), (mx + 8, my - 6.0 * lips), (mx + half, my - smile), (mx, my + 0.6)]
    lower = [(mx - half + 2, my - smile + 0.8), (mx, my + 0.6), (mx + half - 2, my - smile + 0.8), (mx + 11, my + 7.5 * lips), (mx - 11, my + 7.5 * lips)]
    lip = (164, 78, 76) if female else (146, 84, 72)
    r.own(r.poly(upper), lip, 0.80 if female else 0.55, 0.5, keep=0.2)
    r.own(r.poly(lower), lip, 0.66 if female else 0.40, 0.8, keep=0.3)
    r.own(r.line([(mx - half - 1, my - smile - 0.4), (mx - 6, my + 0.2), (mx, my - 0.4), (mx + 6, my + 0.2), (mx + half + 1, my - smile - 0.4)], 1.4),
          (76, 34, 30), 0.92)
    r.shade(r.ellipse(mx, my + 2.6, 6, 2), 236, 0.7, 1.5)
    r.shade(r.ellipse(mx, my + 12, 15, 3.6), 164, 0.7, 2.6)
    r.shade(r.line([(mx - 2.5, fy(0.305)), (mx - 3.5, my - 5)], 1.2), 180, 0.6, 0.8)
    r.shade(r.line([(mx + 2.5, fy(0.305)), (mx + 3.5, my - 5)], 1.2), 180, 0.6, 0.8)
    r.shade(r.ellipse(mx, fy(0.085), 10, 6), 228, 0.7, 4)  # chin
    if age:
        # Lines of a grown-up face: forehead, under the eyes, beside the mouth.
        for k in range(3):
            y = fy(0.70 + k * 0.045)
            r.shade(r.line([(fx(-30), y + 1), (fx(0), y - 1.5), (fx(30), y + 1)], 1.1), 172, 0.6, 0.6)
        for s in (-1, 1):
            ex, ey = fx(s * 21), fy(0.522)
            r.shade(r.line([(ex - 9, ey + 9), (ex, ey + 11), (ex + 9, ey + 8)], 1.2), 166, 0.75, 0.7)
            for k in range(3):
                r.shade(r.line([(ex + s * 13, ey + k * 3 - 2), (ex + s * 20, ey + k * 5 - 4)], 0.9), 170, 0.7, 0.5)
            r.shade(r.line([(fx(s * 11), fy(0.36)), (fx(s * 21), my - 4), (fx(s * 20), my + 7)], 1.8), 164, 0.8, 0.9)
        if age == 2:  # a grey moustache
            r.own(r.poly([(mx - 26, my - 4), (mx - 8, my - 12), (mx, my - 9), (mx + 8, my - 12), (mx + 26, my - 4), (mx, my - 6)]),
                  (150, 144, 138), 0.9, 0.6)
    if not female and variant == 2 and not age:  # the first shadow of a moustache
        r.own(r.ellipse(mx, my - 8, 15, 3), (70, 52, 44), 0.20, 1.5, keep=0.4)
    if variant == 1:  # freckles
        for _ in range(46):
            x = fx(rng.uniform(-42, 42))
            y = fy(rng.uniform(0.37, 0.47))
            r.shade(r.ellipse(x, y, 0.8, 0.8), 164, 0.75)
    r.noise(0.018, 1.4, 1.4)
    return r


# ------------------------------------------------------------------ the rest

def shoes():
    """256 x 160: u goes round the shoe (0.25 = top), v from heel to toe."""
    r = Region(256, 160)
    top = 64.0
    r.shade(r.rect(top - 14, 40, top + 14, 120), 190, 1.0)  # tongue
    for k in range(5):
        y = 56 + k * 13
        r.own(r.line([(top - 15, y), (top + 15, y + 9)], 3.0), (232, 230, 222))
        r.own(r.line([(top + 15, y), (top - 15, y + 9)], 3.0), (232, 230, 222))
        for sx in (-17, 17):
            r.own(r.ellipse(top + sx, y + 1, 2.0, 2.0), (90, 88, 84))
    for u in (0.0, 0.5, 1.0):  # side panels and a plain stripe
        x = u * 256
        r.own(r.poly([(x - 14, 40), (x + 14, 62), (x + 14, 108), (x - 14, 86)]), (70, 84, 132), 0.9)
        r.own(r.line([(x - 14, 44), (x + 14, 66)], 2.0), (220, 60, 48))
        r.shade(r.line([(x - 26, 20), (x - 26, 150)], 1.2), 150, 0.9)
    r.shade(r.rect(0, 132, 256, 160), 180, 0.8)  # toe cap
    r.shade(r.line([(0, 132), (256, 132)], 1.6), 132, 1.0)
    r.shade(r.rect(0, 0, 256, 22), 178, 0.9)  # heel counter
    r.shade(r.line([(0, 22), (256, 22)], 1.4), 140, 1.0)
    # The sole, under the shoe (u 0.75).
    r.own(r.rect(168, 0, 216, 160), (74, 68, 62))
    for k in range(0, 160, 9):
        r.own(r.line([(170, k), (214, k + 3)], 2.0), (40, 36, 34))
    r.noise(0.03, 1.2, 1.2)
    return r


def hair():
    """Strands that run from top to bottom of the region."""
    r = Region(256, 256)
    for _ in range(1500):
        x = rng.uniform(-4, 260)
        y = rng.uniform(-30, 250)
        ln = rng.uniform(18, 60)
        bend = rng.uniform(-5, 5)
        v = int(rng.choice([128, 150, 172, 214, 240, 255], p=[0.16, 0.2, 0.2, 0.2, 0.16, 0.08]))
        r.shade(r.line([(x, y), (x + bend, y + ln * 0.5), (x + bend * 1.3, y + ln)], rng.uniform(0.7, 1.7)), v, 0.85)
    r.shade(r.rect(0, 40, 256, 80), 244, 0.28, 14)  # sheen
    return r


def arm():
    """128 x 256: shoulder (top) to wrist, then the hand; u 0.5 is the front."""
    r = Region(128, 256)
    r.shade(r.rect(0, 0, 128, 30), 184, 0.6, 7)
    r.shade(r.ellipse(64, 56, 20, 36), 224, 0.6, 9)
    r.shade(r.line([(20, 118), (64, 124), (108, 118)], 3), 172, 0.6, 2.5)  # elbow
    r.shade(r.ellipse(64, 150, 20, 26), 222, 0.55, 8)
    for u in (0.25, 0.75):
        r.shade(r.line([(u * 128, 20), (u * 128, 230)], 14), 186, 0.45, 6)
    r.shade(r.line([(10, 208), (64, 211), (118, 208)], 1.6), 176, 0.7, 1)  # wrist
    r.noise(0.018, 1.5, 1.5)
    return r


def hand():
    """64 x 128: a finger or palm, knuckle creases and a nail at the tip."""
    r = Region(64, 128)
    for y in (40, 82):
        r.shade(r.line([(8, y), (56, y)], 2.0), 172, 0.7, 0.8)
        r.shade(r.line([(10, y + 4), (54, y + 4)], 1.2), 180, 0.6, 0.6)
    r.shade(r.ellipse(32, 112, 11, 12), 232, 0.9, 0.8)
    r.shade(r.line([(21, 106), (32, 100), (43, 106)], 1.2), 168, 0.8)
    r.noise(0.02, 1.5, 1.5)
    return r


def watch():
    r = Region(64, 128)
    r.own(r.rect(0, 0, 64, 128), (34, 30, 28))
    for u in (0.25, 0.75):
        r.own(r.ellipse(u * 64, 64, 13, 46), (168, 170, 176))
        r.own(r.ellipse(u * 64, 64, 9, 32), (214, 220, 208))
        r.own(r.line([(u * 64, 64), (u * 64, 44)], 2), (30, 30, 30))
        r.own(r.line([(u * 64, 64), (u * 64 + 7, 70)], 2), (30, 30, 30))
    return r


def bag():
    """256 x 256: u goes round the bag (0.25 = the side away from the back)."""
    r = Region(256, 256)
    c = 64.0
    r.shade(r.rect(0, 0, 256, 256), 196, 1.0)
    r.shade(r.ellipse(c, 70, 46, 40), 236, 0.8, 14)
    # Main zip, over the top.
    zip_line = [(c - 56, 150), (c - 50, 70), (c - 26, 42), (c, 36), (c + 26, 42), (c + 50, 70), (c + 56, 150)]
    r.shade(r.line(zip_line, 8), 130, 1.0)
    r.own(r.line(zip_line, 1.8), (176, 178, 180))
    r.own(r.rect(c - 2, 36, c + 2, 56), (200, 202, 204))
    # Front pocket.
    pocket = [(c - 40, 122), (c + 40, 122), (c + 44, 214), (c + 30, 228), (c - 30, 228), (c - 44, 214)]
    r.shade(r.poly(pocket), 222, 1.0)
    r.shade(r.line(pocket + [pocket[0]], 2.4), 128, 1.0)
    r.shade(r.line([(c - 36, 140), (c + 36, 140)], 6), 134, 1.0)
    r.own(r.line([(c - 36, 140), (c + 36, 140)], 1.6), (176, 178, 180))
    r.own(r.rect(c - 14, 176, c + 14, 196), (226, 222, 206))
    r.own(r.rect(c - 10, 181, c + 10, 185), (40, 62, 112))
    r.own(r.rect(c - 10, 188, c + 4, 191), (236, 142, 40))
    for x in (c - 72, c + 72, 192 - 30, 192 + 30):  # side seams
        r.shade(r.line([(x, 0), (x, 256)], 2.0), 142, 0.9)
    folds(r, c, 232, 60, 8, 8, 26)
    folds(r, 192, 128, 50, 100, 14, 30, 1.2)
    r.noise(0.06, 1.0, 1.0)
    return r


def plain():
    r = Region(128, 128)
    r.noise(0.02, 1.5, 1.5)
    return r


def main():
    atlas = Image.new("RGBA", (WIDTH, HEIGHT), (N, N, N, 255))
    for i, make in enumerate((top_tee, top_shirt, top_sweatshirt, top_striped)):
        make().put(atlas, i * 256, 0)
    for i, make in enumerate((jeans, cargo, shorts, pleats)):
        make().put(atlas, i * 256, 256)
    for i, (female, variant) in enumerate(((False, 0), (False, 2), (True, 0), (True, 1))):
        face(female, variant).put(atlas, i * 256, 512)
    hips().put(atlas, 0, 768)
    shoes().put(atlas, 0, 864)
    hair().put(atlas, 256, 768)
    arm().put(atlas, 512, 768)
    bag().put(atlas, 640, 768)
    plain().put(atlas, 896, 768)
    hand().put(atlas, 896, 896)
    watch().put(atlas, 960, 896)
    # The second half: more clothes, shoes and faces.
    for i, make in enumerate((top_flannel, top_denim_jacket, top_windbreaker, top_polo)):
        make().put(atlas, 1024 + i * 256, 0)
    track_pants().put(atlas, 1024, 256)
    hightops().put(atlas, 1536, 256)
    boots().put(atlas, 1792, 256)
    more = (dict(female=False, variant=0, nose=1.22, lips=1.35, iris=(52, 32, 20)),
            dict(female=False, variant=1, nose=0.85, lips=0.8, iris=(74, 112, 150)),
            dict(female=True, variant=0, nose=1.18, lips=1.3, iris=(48, 30, 20)),
            dict(female=True, variant=3, nose=0.82, lips=0.85, iris=(104, 122, 134)))
    for i, spec in enumerate(more):
        face(**spec).put(atlas, 1024 + i * 256, 512)
    face(False, 0, nose=1.1, iris=(70, 50, 34), age=2).put(atlas, 1024, 768)
    face(True, 2, iris=(84, 68, 46), age=1).put(atlas, 1280, 768)
    atlas.save(os.path.join(OUT, "people.png"), optimize=True)
    print("people.png", os.path.getsize(os.path.join(OUT, "people.png")) // 1024, "kB")


if __name__ == "__main__":
    main()
