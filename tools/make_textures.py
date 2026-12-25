#!/usr/bin/env python3
"""Paint the campus textures. Every pixel is generated here (numpy + Pillow),
so there are no third-party assets or licences to track.

  python3 tools/make_textures.py        # writes game/textures/*.png
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "textures")
rng = np.random.default_rng(1994)


def noise(w, h, scale, sy=None):
    """Seamless noise in 0..1; `scale` is the feature size in pixels."""
    fx = np.fft.fftfreq(w) * scale
    fy = np.fft.fftfreq(h) * (sy or scale)
    k = np.exp(-(fx[None, :] ** 2 + fy[:, None] ** 2) * 8.0)
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((h, w))) * k).real
    n -= n.min()
    return n / n.max()


def fbm(w, h, scale):
    return (noise(w, h, scale) * 0.55 + noise(w, h, scale / 3) * 0.3 + noise(w, h, scale / 9) * 0.15)


def solid(w, h, color):
    return np.ones((h, w, 3)) * np.array(color, float)


def shade(img, field, amount):
    return img * (1.0 + (field - field.mean())[..., None] * amount)


def tint(img, color, mask):
    m = np.clip(mask, 0, 1)[..., None]
    return img * (1 - m) + np.array(color, float) * m


def grain(img, amount):
    return img + rng.standard_normal(img.shape[:2])[..., None] * amount


# Painted in more depth by street.py, which has the last word on these.
BY_STREET = {"hood_front", "hood_side", "hood_stair", "house_facade", "wall_white", "wall_tan", "ribbon_window",
             "asphalt", "sidewalk", "bark", "leaves_card", "concrete"}


def save(name, img, alpha=None):
    if name in BY_STREET:
        return
    os.makedirs(OUT, exist_ok=True)
    a = np.clip(img, 0, 255).astype(np.uint8)
    if alpha is not None:
        a = np.dstack([a, np.clip(alpha, 0, 255).astype(np.uint8)])
    Image.fromarray(a).save(os.path.join(OUT, name + ".png"), optimize=True)


def arr(img):
    return np.array(img, float)


# ------------------------------------------------------------------ walls

def stucco(name, base, streaks=0.5):
    w = h = 512
    img = solid(w, h, base)
    img = shade(img, fbm(w, h, 160), 0.16)
    img = shade(img, noise(w, h, 3), 0.16)
    # rain streaks: noise stretched vertically
    s = np.clip((noise(w, h, 7, 220) - 0.55) * 3, 0, 1) * np.clip(noise(w, h, 180) * 1.6 - 0.4, 0, 1)
    img = tint(img, [110, 100, 82], s * streaks * 0.55)
    img = tint(img, [150, 132, 100], np.clip(fbm(w, h, 90) - 0.62, 0, 1) * 1.2)
    save(name, grain(img, 3.5))


def ribbon_window():
    """12 m of ribbon window, 1.7 m high: eight aluminium sliding panes."""
    w, h, n = 1024, 144, 8
    img = Image.new("RGB", (w, h), (196, 194, 184))
    d = ImageDraw.Draw(img)
    pw = w // n
    for i in range(n):
        x0 = i * pw
        d.rectangle([x0 + 6, 8, x0 + pw - 7, h - 10], fill=(84, 92, 96))
        top = np.array([108, 138, 160])
        bottom = np.array([22, 30, 40])
        kind = rng.integers(0, 6)
        for y in range(12, h - 14):
            t = (y - 12) / (h - 26)
            c = top * (1 - t) + bottom * t
            d.line([x0 + 10, y, x0 + pw - 11, y], fill=tuple(int(v) for v in c))
        if kind == 0:  # curtain
            d.rectangle([x0 + 10, 12, x0 + 10 + pw // 3, h - 15], fill=(205, 188, 150))
            for fx in range(x0 + 14, x0 + 10 + pw // 3, 9):
                d.line([fx, 12, fx, h - 15], fill=(170, 152, 118), width=3)
        elif kind == 1:  # half-closed shutter
            drop = int(rng.integers(40, 80))
            d.rectangle([x0 + 10, 12, x0 + pw - 11, 12 + drop], fill=(188, 182, 166))
            for y in range(15, 12 + drop, 7):
                d.line([x0 + 10, y, x0 + pw - 11, y], fill=(126, 120, 106), width=2)
        else:  # sky reflection
            sx = x0 + int(rng.integers(20, pw - 40))
            d.line([sx, h - 16, sx + 34, 14], fill=(170, 200, 216), width=7)
            d.line([sx + 14, h - 16, sx + 48, 14], fill=(130, 165, 186), width=3)
        d.line([x0 + pw // 2, 10, x0 + pw // 2, h - 12], fill=(188, 190, 188), width=5)
        d.line([x0 + 10, 40, x0 + pw - 11, 40], fill=(168, 172, 172), width=3)
    d.rectangle([0, h - 9, w, h], fill=(150, 146, 134))
    save("ribbon_window", grain(arr(img), 4))


def house_facade():
    """6 m x 6 m of a 1990s apartment block: shutters, sills, stains."""
    w = h = 512
    img = solid(w, h, [214, 196, 160])
    img = shade(img, fbm(w, h, 150), 0.2)
    img = shade(img, noise(w, h, 3), 0.18)
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for floor in range(2):
        y0 = floor * 256
        d.rectangle([0, y0 + 244, w, y0 + 256], fill=(166, 150, 122))
        for i, x0 in enumerate((40, 296)):
            d.rectangle([x0 - 8, y0 + 50, x0 + 184, y0 + 186], fill=(150, 136, 112))
            d.rectangle([x0, y0 + 58, x0 + 176, y0 + 178], fill=(52, 66, 78))
            d.line([x0 + 30, y0 + 170, x0 + 70, y0 + 64], fill=(120, 148, 168), width=8)
            d.line([x0 + 88, y0 + 58, x0 + 88, y0 + 178], fill=(196, 196, 190), width=6)
            if (floor + i) % 3 != 2:
                drop = 60 if (floor + i) % 2 else 100
                d.rectangle([x0, y0 + 58, x0 + 176, y0 + 58 + drop], fill=(208, 204, 188))
                for y in range(y0 + 64, y0 + 58 + drop, 9):
                    d.line([x0, y, x0 + 176, y], fill=(140, 134, 118), width=2)
            d.rectangle([x0 - 12, y0 + 186, x0 + 188, y0 + 198], fill=(232, 222, 198))
            for dx in (6, 170):
                d.line([x0 + dx, y0 + 198, x0 + dx + 2, y0 + 236], fill=(150, 134, 108), width=4)
    save("house_facade", grain(arr(im), 4))


# ------------------------------------------------------------------ ground

def paving(name, size, brick_w, brick_h, tones, zigzag=0, band=1):
    w = h = size
    y, x = np.mgrid[0:h, 0:w]
    zig = np.abs((x % (zigzag * 2)) - zigzag) if zigzag else 0
    v = (y + zig) % h
    row = v // brick_h
    u = (x + (row % 2) * (brick_w // 2)) % w
    col = u // brick_w
    ids = rng.random((h // brick_h + 1, w // brick_w + 1))
    pick = (row // band) % len(tones)
    img = np.array(tones, float)[pick]
    img = img * (0.86 + 0.28 * ids[row, col])[..., None]
    edge = (v % brick_h < 2) | (u % brick_w < 2)
    img = tint(img, [74, 64, 56], edge * 0.65)
    light = (v % brick_h == 2) | (u % brick_w == 2)
    img = img * (1.0 + 0.12 * light)[..., None]
    img = shade(img, noise(w, h, 3), 0.22)
    img = tint(img, [96, 80, 62], np.clip(fbm(w, h, 140) - 0.55, 0, 1) * 1.1)
    save(name, grain(img, 3))


def asphalt():
    w = h = 512
    img = solid(w, h, [78, 76, 76])
    img = shade(img, fbm(w, h, 130), 0.3)
    img = grain(img, 9)
    img = tint(img, [150, 142, 130], (rng.random((h, w)) > 0.985) * 0.6)
    img = tint(img, [44, 42, 42], np.clip(noise(w, h, 90) - 0.72, 0, 1) * 2.4)  # patches, oil
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(12):
        p = rng.random(2) * 512
        a = rng.random() * np.pi * 2
        for _ in range(int(rng.integers(30, 90))):
            a += rng.standard_normal() * 0.35
            q = p + np.array([np.cos(a), np.sin(a)]) * 4
            d.line([tuple(p), tuple(q)], fill=(38, 36, 36), width=2)
            p = q
    save("asphalt", arr(im))


def concrete():
    w = h = 256
    img = solid(w, h, [176, 168, 152])
    img = shade(img, fbm(w, h, 100), 0.26)
    img = shade(img, noise(w, h, 3), 0.2)
    img[:, 0:2] *= 0.7
    img[0:2, :] *= 0.7
    save("concrete", grain(img, 4))


def dry_ground():
    w = h = 512
    img = solid(w, h, [164, 136, 92])
    img = shade(img, fbm(w, h, 120), 0.45)
    img = grain(img, 8)
    img = tint(img, [112, 112, 54], np.clip(fbm(w, h, 100) - 0.52, 0, 1) * 3.2)
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(900):
        x, y = rng.random(2) * 512
        if rng.random() < 0.6:
            c = (int(rng.integers(104, 160)), int(rng.integers(120, 140)), 60)
            for k in range(4):
                d.line([x, y, x + rng.integers(-5, 6), y - rng.integers(3, 9)], fill=c)
        else:
            d.ellipse([x, y, x + 3, y + 2], fill=(190, 176, 150))
    save("dry_ground", arr(im))


def terrazzo():
    """The speckled floor tile of Israeli schools."""
    w = h = 256
    img = solid(w, h, [178, 170, 156])
    img = shade(img, fbm(w, h, 70), 0.14)
    for color, density in (([226, 220, 206], 0.10), ([112, 100, 90], 0.08), ([150, 96, 74], 0.03)):
        chips = noise(w, h, 3.2)
        img = tint(img, color, (chips > np.quantile(chips, 1 - density)) * 0.85)
    for k in (0, 64, 128, 192):  # 30 cm tiles
        img[:, k:k + 2] *= 0.72
        img[k:k + 2, :] *= 0.72
    save("terrazzo", grain(img, 3))


# ------------------------------------------------------------------ plants

def turf():
    """Short, sun-worn grass for the football pitch."""
    w = h = 512
    img = solid(w, h, [88, 122, 52])
    img = shade(img, fbm(w, h, 200), 0.22)
    img = shade(img, noise(w, h, 4), 0.20)
    img = tint(img, [158, 144, 84], np.clip(fbm(w, h, 120) - 0.55, 0, 1) * 1.5)
    save("turf", grain(img, 7))


def cloth():
    """Folds and weave, multiplied over every person's clothes and skin."""
    w = h = 256
    img = solid(w, h, [236, 236, 236])
    img = shade(img, noise(w, h, 40, 90), 0.20)
    img = shade(img, noise(w, h, 3), 0.10)
    save("cloth", grain(img, 3))


def bougain():
    """The leaf card recoloured: bougainvillea in flower."""
    a = arr(Image.open(os.path.join(OUT, "leaves_card.png")).convert("RGBA"))
    bloom = noise(256, 256, 14) > 0.42
    g = a[..., 1:2]
    pink = np.dstack([g[..., 0] * 1.55, g[..., 0] * 0.22, g[..., 0] * 0.78])
    rgb = np.where(bloom[..., None], pink, a[..., :3])
    save("bougain", rgb, a[..., 3])


def tuft():
    """A clump of dry grass for the edges of paths and open ground."""
    w, h = 256, 128
    im = Image.new("RGBA", (w * 2, h * 2), (120, 122, 60, 0))
    d = ImageDraw.Draw(im)
    for i in range(150):
        x = w + rng.standard_normal() * w * 0.32
        top = h * 2 - rng.uniform(70, 240) * np.exp(-((x - w) / (w * 0.9)) ** 2)
        lean = rng.standard_normal() * 46
        g = int(rng.integers(108, 170))
        d.line([x, h * 2, x + lean * 0.4, (h * 2 + top) / 2, x + lean, top],
               fill=(g, int(g * 0.93), int(g * 0.46), 255), width=int(rng.integers(3, 6)))
    a = arr(im.resize((w, h), Image.LANCZOS))
    save("tuft", a[..., :3], a[..., 3])


def leaf_shape(d, x, y, angle, length, width, color):
    c, s = np.cos(angle), np.sin(angle)
    pts = [(0, 0), (length * 0.4, width / 2), (length, 0), (length * 0.4, -width / 2)]
    d.polygon([(x + px * c - py * s, y + px * s + py * c) for px, py in pts], fill=color)


def foliage(name, size, count, spread, alpha_bg=True, bg=(46, 70, 30)):
    ss = size * 2
    im = Image.new("RGBA", (ss, ss), (bg[0], bg[1], bg[2], 0 if alpha_bg else 255))
    d = ImageDraw.Draw(im)
    for i in range(count):
        if alpha_bg:
            r = np.sqrt(rng.random()) * spread * ss
            t = rng.random() * np.pi * 2
            x, y = ss / 2 + np.cos(t) * r, ss / 2 + np.sin(t) * r
        else:
            x, y = rng.random(2) * ss
        light = i / count  # later leaves sit on top and catch more sun
        g = int(62 + 96 * light + rng.integers(-14, 15))
        color = (int(g * 0.62), g, int(g * 0.34), 255)
        offs = [(0, 0)] if alpha_bg else [(dx, dy) for dx in (-ss, 0, ss) for dy in (-ss, 0, ss)]
        angle = rng.random() * np.pi * 2
        ln = rng.uniform(26, 44)
        for dx, dy in offs:
            leaf_shape(d, x + dx, y + dy, angle, ln, ln * 0.55, color)
    im = im.resize((size, size), Image.LANCZOS)
    a = arr(im)
    save(name, a[..., :3], a[..., 3] if alpha_bg else None)


def palm_frond():
    w, h = 256, 1024
    im = Image.new("RGBA", (w, h), (78, 112, 44, 0))
    d = ImageDraw.Draw(im)
    for y in range(40, h - 30, 17):
        t = y / h  # 0 = tip, 1 = base
        span = 122 * np.sin(np.pi * min(0.95, t * 0.85 + 0.1))
        for side in (-1, 1):
            g = int(rng.integers(104, 150))
            d.polygon([(w / 2, y), (w / 2 + side * span, y - 62), (w / 2 + side * span * 0.55, y - 16),
                       (w / 2, y + 13)], fill=(int(g * 0.66), g, int(g * 0.36), 255))
    d.line([w / 2, 8, w / 2, h], fill=(150, 140, 70, 255), width=9)
    a = arr(im.resize((w // 2, h // 2), Image.LANCZOS))
    save("palm_frond", a[..., :3], a[..., 3])


def bark():
    w = h = 128
    img = solid(w, h, [126, 102, 76])
    img = shade(img, noise(w, h, 4, 40), 0.55)
    y = np.arange(h)[:, None] * np.ones((1, w))
    img = img * (1.0 - 0.3 * ((y % 22) < 4))[..., None]
    save("bark", grain(img, 5))


def chain_link():
    s = 128
    im = Image.new("RGBA", (s * 2, s * 2), (170, 176, 180, 0))
    d = ImageDraw.Draw(im)
    for k in range(-s * 2, s * 4, 64):
        d.line([k, 0, k + s * 2, s * 2], fill=(170, 176, 180, 255), width=7)
        d.line([k, s * 2, k + s * 2, 0], fill=(150, 156, 162, 255), width=7)
    a = arr(im.resize((s, s), Image.LANCZOS))
    save("chain_link", a[..., :3], a[..., 3])


# ------------------------------------------------------------------ sky, shadow

def clouds():
    n = np.clip((fbm(512, 512, 130) - 0.45) * 2.6, 0, 1)
    save("clouds", np.dstack([n, n, n]) * 255)


def blob():
    s = 128
    y, x = np.mgrid[0:s, 0:s]
    r = np.hypot(x - 63.5, y - 63.5) / 63.5
    a = np.clip(1 - r, 0, 1) ** 1.2 * 190
    save("blob", solid(s, s, [20, 16, 22]), a)


# ------------------------------------------------------------ neighbourhood
# Apartment blocks of our own design, early-1990s Krayot style. Each picture is
# 6 m wide and two 3 m floors high, on near-white plaster so the game can tint it.

PLASTER = [228, 221, 206]


def _plaster(w, h):
    img = solid(w, h, PLASTER)
    img = shade(img, fbm(w, h, 160), 0.16)
    img = shade(img, noise(w, h, 3), 0.14)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def _window(d, x0, y0, w, h, drop):
    """Window with a sill and a slatted shutter pulled `drop` of the way down."""
    d.rectangle([x0 - 7, y0 - 16, x0 + w + 7, y0 + h + 7], fill=(160, 148, 128))
    d.rectangle([x0 - 4, y0 - 14, x0 + w + 4, y0], fill=(196, 188, 170))  # shutter box
    d.rectangle([x0, y0, x0 + w, y0 + h], fill=(48, 62, 76))
    d.line([x0 + w // 5, y0 + h - 6, x0 + w * 2 // 5, y0 + 6], fill=(112, 142, 166), width=6)
    d.line([x0 + w // 2, y0, x0 + w // 2, y0 + h], fill=(200, 200, 194), width=5)
    low = y0 + int(h * drop)
    if low > y0:
        d.rectangle([x0, y0, x0 + w, low], fill=(206, 202, 186))
        for y in range(y0 + 5, low, 8):
            d.line([x0, y, x0 + w, y], fill=(146, 140, 122), width=2)
    d.rectangle([x0 - 9, y0 + h + 7, x0 + w + 9, y0 + h + 17], fill=(238, 232, 214))
    for x in (x0 - 2, x0 + w):
        d.line([x, y0 + h + 18, x + 1, y0 + h + 44], fill=(176, 164, 138), width=3)


def hood_textures():
    w = h = 512
    # Rooms with shutters: two window sizes.
    im = _plaster(w, h)
    d = ImageDraw.Draw(im)
    for f in range(2):
        y = f * 256
        d.rectangle([0, y + 244, w, y + 256], fill=(184, 174, 152))
        _window(d, 34, y + 70, 190, 118, (0.35, 0.8)[f])
        _window(d, 328, y + 82, 118, 106, (0.6, 0.15)[f])
    save("hood_front", grain(arr(im), 4))
    # Side and gable walls: small kitchen and bathroom windows, a drain pipe.
    im = _plaster(w, h)
    d = ImageDraw.Draw(im)
    for f in range(2):
        y = f * 256
        d.rectangle([0, y + 248, w, y + 256], fill=(196, 188, 168))
        _window(d, 110, y + 92, 74, 80, (0.3, 0.55)[f])
        d.rectangle([362, y + 98, 402, y + 134], fill=(60, 74, 88))
        for k in range(y + 102, y + 134, 9):
            d.line([362, k, 402, k], fill=(190, 186, 172), width=3)
    d.line([476, 0, 476, h], fill=(150, 146, 134), width=9)
    save("hood_side", grain(arr(im), 4))
    # Stairwell: pierced concrete blocks, the mark of these buildings. 2.4 m wide.
    im = _plaster(256, 512)
    d = ImageDraw.Draw(im)
    d.rectangle([34, 0, 222, 512], fill=(198, 190, 170))
    for row in range(16):
        for col in range(5):
            x, y = 42 + col * 36, row * 32 + 4
            d.rectangle([x, y, x + 28, y + 24], fill=(62, 68, 74))
            d.line([x + 2, y + 22, x + 26, y + 2], fill=(188, 182, 164), width=4)
    save("hood_stair", grain(arr(im), 4))
    # Clay roof tiles, 2 m square.
    s = 256
    img = solid(s, s, [172, 86, 52])
    img = shade(img, noise(s, s, 24), 0.35)
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for row in range(8):
        y = row * 32
        d.line([0, y + 30, s, y + 30], fill=(96, 46, 30), width=4)
        for col in range(9):
            x = col * 32 + (16 if row % 2 else 0)
            d.line([x, y, x, y + 30], fill=(118, 58, 38), width=3)
    save("roof_tile", grain(arr(im), 5))


if __name__ == "__main__":
    stucco("wall_white", [232, 224, 202])
    stucco("wall_tan", [208, 188, 150], 0.7)
    ribbon_window()
    house_facade()
    paving("herringbone", 512, 32, 16, [[168, 112, 96], [196, 164, 116], [134, 124, 118]], zigzag=64, band=2)
    paving("sidewalk", 256, 32, 32, [[178, 160, 140], [170, 130, 112]], band=3)
    asphalt()
    concrete()
    dry_ground()
    foliage("leaves_card", 256, 520, 0.42)
    foliage("hedge", 256, 1500, 0.5, alpha_bg=False)
    palm_frond()
    bark()
    chain_link()
    clouds()
    blob()
    terrazzo()
    turf()
    cloth()
    bougain()
    tuft()
    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".png"))
    print("%d kB of PNG" % (total // 1024))
    hood_textures()
