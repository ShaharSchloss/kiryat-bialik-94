#!/usr/bin/env python3
"""Bake the map of the whole world (Kiryat Bialik and around it, as in 1994).

    python3 tools/world_map.py north.osm map.osm      # -> game/map/world.bin

Input: exports from openstreetmap.org (today's map, (c) OpenStreetMap
contributors, ODbL). The export has no building dates, so what was not there in
1994 is left out by area: see GONE below for each area and what dates it.
The main witness is Landsat 5 (USGS, public domain): five pictures of summer
1994, 30 June to 2 September, compared with summer 2003. One of its pixels is 30 m, so it settles fields against
streets, not single houses.

Map metres: x east and y north of 35.07 E, 32.8085 N.
Needs shapely. The output is read by game/scripts/world_map.gd.
"""
import json
import math
import struct
import sys
import xml.etree.ElementTree as ET
import zlib
from pathlib import Path

from shapely import constrained_delaunay_triangles
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import linemerge, unary_union

LON0, LAT0 = 35.07, 32.8085
KX = 111320 * math.cos(math.radians(32.83))
KY = 111320
# What the two exports cover.
EDGE = unary_union([box(7, 0, 2946, 5168), box(1934, 3997, 3026, 6629)])

# Not there in 1994: open ground, a building site or an army camp.
GONE = {
    # Bare ground in 1994. Sold from 2001: globes.co.il did=547064.
    "HaParpar": [(1945, 4275), (2130, 4225), (2440, 4090), (2560, 4060), (2430, 3500), (2330, 3545), (2075, 3650),
                 (2050, 3760), (2110, 3880), (2085, 4030), (1940, 4080)],
    # The Kurdani army camp, in use until 2007: he.wikipedia.org, Kiryat Motzkin.
    "Mishkenot HaOmanim": [(1040, 4600), (1230, 4900), (1330, 5060), (1420, 5250), (1640, 5160), (1690, 4960),
                           (1750, 4830), (1960, 4735), (2090, 4720), (2075, 4600), (2015, 4520), (1935, 4380),
                           (1790, 4400), (1660, 4440), (1540, 4330), (1430, 4160), (1400, 4040), (1280, 4110),
                           (1180, 4250), (1080, 4480)],
    # South edge of the camp: trees and bare ground in the 1994 picture.
    "south of the camp": [(1400, 4040), (1430, 4160), (1540, 4330), (1660, 4440), (1790, 4400), (1935, 4380),
                          (1885, 4290), (1862, 4200), (1800, 4140), (1740, 4010), (1665, 3905), (1640, 3925), (1510, 3975)],
    "by the zoo": [(830, 4680), (980, 4640), (960, 4380), (860, 4380)],
    # Scrub in the 1994 picture.
    "Psagot Yam": [(150, 4170), (280, 4220), (420, 4170), (330, 3920), (520, 3790), (480, 3560), (400, 3380),
                   (250, 3340), (200, 3480), (180, 3680), (60, 3800), (100, 3920)],
    # First residents 2005: he.wikipedia.org, Givat HaRakafot.
    "Givat HaRakafot": [(2560, 2560), (3500, 2560), (3500, 3440), (2560, 3440)],
    # Begun 2015-16: nadlancenter.co.il/article/9858.
    "Neot Afek": [(2560, 4060), (2650, 4300), (2690, 4700), (2730, 5000), (2760, 5200), (2870, 5300), (2900, 5700),
                  (3500, 5700), (3500, 3440), (2430, 3500)],
    # Second stage December 2000: globes.co.il did=458660.
    "Big": [(60, 440), (420, 480), (420, 60), (60, 60)],
    # Opened 10 March 2014: jpost.com, IKEA opens Kiryat Ata store.
    "Ikea": [(430, 140), (820, 140), (820, -220), (430, -220)],
}
# Half a building site in 1994: houses from 1992 on, most of them later.
SITES = {
    "Neve Ganim": [(1690, 4960), (1640, 5160), (1830, 5300), (1900, 5480), (2060, 5520), (2215, 5480), (2215, 4890),
                   (1960, 4880), (1960, 4735), (1750, 4830)],
}
# By name: called after people or things of later years, or laid with them.
GONE_ROADS = {"שדרות רבין", 'האצ"ל', "טיילת שמעון פרס", "כיכר רוטרי", "כיכר הפרפרים", "כיכר יצחק רבין"}
KEEP_ROADS = {"trunk", "secondary", "primary"}
MAJOR = {"trunk": 9.0, "primary": 8.0, "secondary": 7.5, "tertiary": 6.0}
MINOR = {"residential": 4.0, "unclassified": 4.0, "living_street": 4.0, "road": 4.0, "pedestrian": 3.0}

# The part that can be played, in game metres (x, z), and where it lies: fitted
# to nine street corners, all within 5 cm.
PLAYED = [(-142, -52), (-125, -52), (-125, -195), (0, -195), (0, -52), (72.5, -52), (72.5, 29.3), (104, 29.3), (104, 458),
          (-140, 458), (-150, 225), (-142, 12)]


def from_game(p):
    x, z = p
    return (-0.70490 * x + 0.70899 * z + 521.514, 0.71360 * x + 0.70986 * z + 544.169)


def read(paths):
    nodes, ways, rels = {}, {}, {}
    for path in paths:
        for e in ET.parse(path).getroot():
            tags = {t.get("k"): t.get("v") for t in e.findall("tag")}
            if e.tag == "node":
                nodes[e.get("id")] = ((float(e.get("lon")) - LON0) * KX, (float(e.get("lat")) - LAT0) * KY)
            elif e.tag == "way":
                ways[e.get("id")] = ([n.get("ref") for n in e.findall("nd")], tags)
            elif e.tag == "relation":
                rels[e.get("id")] = (tags, [m.get("ref") for m in e.findall("member") if m.get("type") == "way"])
    lines = {}
    for i, (refs, tags) in ways.items():
        points = [nodes[r] for r in refs if r in nodes]
        if len(points) > 1:
            lines[i] = (points, tags)
    return lines, rels


def polygons(shape):
    if shape.is_empty:
        return []
    return [g for g in getattr(shape, "geoms", [shape]) if g.geom_type == "Polygon" and g.area > 1]


def lines_of(shape):
    return [g for g in getattr(shape, "geoms", [shape]) if g.geom_type == "LineString" and g.length > 0.5]


class Fill:
    """Triangles as (points, indices)."""

    def __init__(self):
        self.points, self.indices = [], []

    def add(self, shape):
        for poly in polygons(shape):
            for tri in constrained_delaunay_triangles(poly).geoms:
                first = len(self.points)
                self.points += list(tri.exterior.coords)[:3]
                self.indices += [first, first + 1, first + 2]

    def packed(self):
        # Shared corners once: a third of the size.
        seen, points, indices = {}, [], []
        for i in self.indices:
            p = (round(self.points[i][0], 1), round(self.points[i][1], 1))
            if p not in seen:
                seen[p] = len(points)
                points.append(p)
            indices.append(seen[p])
        flat = [c for x, y in points for c in (x, -y)]  # the screen's y runs down
        return {"v": struct.pack(f"<{len(flat)}f", *flat), "i": struct.pack(f"<{len(indices)}i", *indices)}


class Lines:
    """Ribbons the shader widens: each point twice, with the way to its side."""

    def __init__(self):
        self.v, self.n, self.w, self.i = [], [], [], []

    def add(self, line, half):
        pts = list(line.simplify(0.4).coords)
        pts = [p for k, p in enumerate(pts) if k == 0 or math.dist(p, pts[k - 1]) > 0.05]
        if len(pts) < 2:
            return
        closed = pts[0] == pts[-1]
        dirs = []
        for a, b in zip(pts, pts[1:]):
            d = math.dist(a, b)
            dirs.append(((b[0] - a[0]) / d, (b[1] - a[1]) / d))
        for k, p in enumerate(pts):
            before = dirs[k - 1] if k > 0 else (dirs[-1] if closed else dirs[0])
            after = dirs[k] if k < len(dirs) else (dirs[0] if closed else dirs[-1])
            tx, ty = before[0] + after[0], before[1] + after[1]
            size = math.hypot(tx, ty)
            if size < 0.2:
                tx, ty, size = after[0], after[1], 1.0
            tx, ty = tx / size, ty / size
            stretch = min(1.0 / max(tx * after[0] + ty * after[1], 0.45), 2.0)
            first = len(self.v) // 2
            for side in (1.0, -1.0):
                self.v += [p[0], -p[1]]
                self.n += [-ty * side * stretch, -tx * side * stretch]
                self.w += [half, side]
            if k:
                self.i += [first - 2, first - 1, first, first - 1, first + 1, first]

    def packed(self):
        f = lambda a: struct.pack(f"<{len(a)}f", *a)
        return {"v": f(self.v), "n": f(self.n), "w": f(self.w), "i": struct.pack(f"<{len(self.i)}i", *self.i)}


def main():
    ways, rels = read(sys.argv[1:])
    gone = unary_union([Polygon(p) for p in GONE.values()])
    sites = unary_union([Polygon(p) for p in SITES.values()])
    played = Polygon([from_game(p) for p in PLAYED])
    closed = lambda w: len(w[0]) > 3 and w[0][0] == w[0][-1]
    area = lambda w: Polygon(w[0]).buffer(0)

    towns, parks, schools, houses, site_houses = [], [], [], [], []
    count = {"kept": 0, "gone": 0, "site": 0}
    for w in ways.values():
        points, t = w
        if not closed(w):
            continue
        if "building" in t:
            shape = area(w)
            c = shape.centroid
            if shape.is_empty or not EDGE.buffer(40).contains(c):
                continue
            if gone.contains(c):
                count["gone"] += 1
            elif sites.contains(c):
                count["site"] += 1
            else:
                count["kept"] += 1
                if not played.contains(c):
                    houses.append(shape.simplify(0.5))
                towns.append(shape.buffer(28, quad_segs=2))
        elif t.get("leisure") in ("park", "garden", "pitch", "playground"):
            parks.append(area(w))
        elif t.get("amenity") == "school":
            schools.append(area(w))
    town = unary_union(towns).buffer(-16, quad_segs=2).simplify(3).intersection(EDGE)

    big, small, rail, water, names = Lines(), Lines(), Lines(), Lines(), {}
    bypass = unary_union([LineString(p) for p, t in ways.values() if t.get("highway") == "motorway"]).buffer(170)
    groups = {}
    for points, t in ways.values():
        kind = t.get("highway", "")
        base = kind.replace("_link", "")
        line = LineString(points)
        if t.get("railway") == "rail":
            for piece in lines_of(line.intersection(EDGE)):
                rail.add(piece, 2.2)
        elif t.get("waterway") in ("stream", "river", "canal"):
            for piece in lines_of(line.intersection(EDGE)):
                water.add(piece, 3.0)
        elif base in MAJOR or kind in MINOR:
            if t.get("name") in GONE_ROADS and not line.centroid.x < 1900 or line.intersection(played).length > line.length * 0.5:
                continue
            if kind.endswith("_link") and bypass.contains(line.centroid) and base in ("primary", "trunk"):
                continue
            if base not in KEEP_ROADS:
                line = line.difference(gone)
            line = line.intersection(EDGE).difference(played)
            half = MAJOR.get(base, MINOR.get(kind)) * (0.6 if kind.endswith("_link") else 1.0)
            groups.setdefault((half, t.get("name", ""), base in MAJOR), []).extend(lines_of(line))
    for (half, name, major), parts in groups.items():
        merged = lines_of(linemerge(parts)) if len(parts) > 1 else parts
        for piece in merged:
            (big if major else small).add(piece, half)
        longest = max(merged, key=lambda g: g.length, default=None)
        if name and longest is not None and longest.length > 130 and "כיכר" not in name:
            if name not in names or names[name][0] < longest.length + (1e4 if major else 0):
                names[name] = (longest.length + (1e4 if major else 0), longest, major)

    town_border = []
    for tags, members in rels.values():
        if tags.get("boundary") == "administrative" and tags.get("name") == "קרית ביאליק":
            town_border = lines_of(linemerge([LineString(ways[m][0]) for m in members if m in ways]).intersection(EDGE).difference(played))
    border = Lines()
    for line in town_border:
        # Cut into dashes here: the shader then has nothing to work out.
        at = 0.0
        while at < line.length:
            border.add(LineString([line.interpolate(at + s * 8.0) for s in range(6)]), 1.5)
            at += 75.0

    layers = {}
    def fill(name, shapes, minus=None):
        f = Fill()
        whole = unary_union([s for s in shapes if not s.is_empty])
        f.add(whole.difference(minus) if minus is not None else whole)
        layers[name] = f.packed()
    fill("land", [EDGE])
    fill("town", [town.difference(played)])
    fill("sites", [sites.intersection(EDGE)])
    fill("parks", [p.simplify(1).intersection(EDGE) for p in parks], unary_union([gone, played, sites]))
    fill("schools", [p.simplify(1).intersection(EDGE) for p in schools], unary_union([gone, played]))
    houses_fill = Fill()
    for h in houses:
        houses_fill.add(h)
    layers["houses"] = houses_fill.packed()
    for name, lines in (("water", water), ("border", border), ("rail", rail), ("small", small), ("big", big)):
        layers[name] = lines.packed()

    streets = []
    for name, (_, line, major) in sorted(names.items()):
        p, q = (line.interpolate(f, normalized=True) for f in (0.5, 0.52))
        streets.append([name, round(p.x), round(-p.y), round(math.atan2(-(q.y - p.y), q.x - p.x), 2), int(major), round(line.length)])

    blob, index = b"", {}
    for name, parts in layers.items():
        index[name] = {}
        for key, data in parts.items():
            index[name][key] = [len(blob), len(data)]
            blob += data
    head = json.dumps({"layers": index, "streets": streets}, ensure_ascii=False, separators=(",", ":")).encode()
    raw = struct.pack("<i", len(head)) + head + blob
    out = Path(__file__).resolve().parent.parent / "game/map/world.bin"
    out.parent.mkdir(exist_ok=True)
    out.write_bytes(struct.pack("<i", len(raw)) + zlib.compress(raw, 9))
    print(count, "streets named:", len(streets), "raw", len(raw), "file", out.stat().st_size)


if __name__ == "__main__":
    main()
