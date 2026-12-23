#!/usr/bin/env python3
"""Turn an OpenStreetMap XML export (.osm) into game/map/area.json.

Usage:
  python3 tools/osm_to_map.py export.osm [--radius 250] [--center LAT,LON]
                              [--match TEXT] [--out game/map/area.json]

Without --center the script looks for a school whose name contains --match
(default: אורט / Ort). It stops if it finds none or more than one, rather than
guessing where the school is.

Data (c) OpenStreetMap contributors, ODbL: https://www.openstreetmap.org/copyright
"""
import argparse
import json
import math
import re
import sys
import xml.etree.ElementTree as ET

ROAD_WIDTH = {
    "motorway": 14, "trunk": 12, "primary": 11, "secondary": 9.5, "tertiary": 8.5,
    "unclassified": 7, "residential": 7, "living_street": 5.5, "service": 4,
    "pedestrian": 4, "track": 3, "cycleway": 2, "footway": 1.8, "path": 1.5,
    "steps": 1.8,
}
DEFAULT_HEIGHT = {
    "school": 9.0, "kindergarten": 4.0, "apartments": 13.0, "residential": 10.0,
    "house": 6.0, "detached": 6.0, "semidetached_house": 6.0, "terrace": 6.0,
    "commercial": 7.0, "retail": 5.0, "synagogue": 7.0, "industrial": 7.0,
    "garage": 3.0, "shed": 3.0, "roof": 3.5,
}
LEVEL_M = 3.0


def parse(path):
    root = ET.parse(path).getroot()
    nodes, ways, relations = {}, {}, []
    tagged_nodes = []
    for el in root:
        tags = {t.get("k"): t.get("v") for t in el.findall("tag")}
        if el.tag == "node":
            nodes[el.get("id")] = (float(el.get("lat")), float(el.get("lon")))
            if tags:
                tagged_nodes.append((el.get("id"), tags))
        elif el.tag == "way":
            ways[el.get("id")] = ([n.get("ref") for n in el.findall("nd")], tags)
        elif el.tag == "relation":
            members = [(m.get("type"), m.get("ref"), m.get("role")) for m in el.findall("member")]
            relations.append((el.get("id"), members, tags))
    return nodes, ways, relations, tagged_nodes


def is_school(tags):
    return tags.get("amenity") == "school" or tags.get("building") == "school"


def find_school(nodes, ways, relations, tagged_nodes, match):
    """Return [(label, lat, lon)] of schools whose name contains `match`."""
    words = [match] if match else ["אורט", "Ort", "ORT"]

    def named(tags):
        names = " ".join(v for k, v in tags.items() if k.startswith(("name", "alt_name", "official_name", "operator")))
        for w in words:
            if w.isascii():
                if re.search(r"\b%s\b" % re.escape(w), names, re.IGNORECASE):
                    return True
            elif w in names:
                return True
        return False

    def centroid(refs):
        pts = [nodes[r] for r in refs if r in nodes]
        if not pts:
            return None
        return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))

    found = []
    for nid, tags in tagged_nodes:
        if is_school(tags) and named(tags):
            found.append(("node/%s %s" % (nid, tags.get("name", "")), *nodes[nid]))
    for wid, (refs, tags) in ways.items():
        if is_school(tags) and named(tags) and centroid(refs):
            found.append(("way/%s %s" % (wid, tags.get("name", "")), *centroid(refs)))
    for rid, members, tags in relations:
        if is_school(tags) and named(tags):
            refs = [r for t, ref, _ in members if t == "way" and ref in ways for r in ways[ref][0]]
            if centroid(refs):
                found.append(("relation/%s %s" % (rid, tags.get("name", "")), *centroid(refs)))
    return found


def projector(lat0, lon0):
    """Local metres: x grows east, z grows south (Godot's -Z is north)."""
    kx = 111320.0 * math.cos(math.radians(lat0))
    kz = 110950.0

    def to_xz(latlon):
        return (round((latlon[1] - lon0) * kx, 2), round(-(latlon[0] - lat0) * kz, 2))

    return to_xz


def number(text):
    m = re.match(r"\s*(\d+(?:\.\d+)?)", text or "")
    return float(m.group(1)) if m else None


def height_of(tags):
    """(height in metres, True if it comes from OSM and not from a default)."""
    h = number(tags.get("height"))
    if h:
        return h, True
    levels = number(tags.get("building:levels"))
    if levels:
        return levels * LEVEL_M + 0.5, True
    return DEFAULT_HEIGHT.get(tags.get("building"), 7.0), False


def rings(way_lists):
    """Join member ways of a multipolygon into closed node-id rings."""
    pending = [list(w) for w in way_lists if len(w) > 1]
    out = []
    while pending:
        ring = pending.pop(0)
        while ring[0] != ring[-1]:
            for i, other in enumerate(pending):
                if other[0] == ring[-1]:
                    ring += other[1:]
                elif other[-1] == ring[-1]:
                    ring += other[-2::-1]
                else:
                    continue
                pending.pop(i)
                break
            else:
                break
        if ring[0] == ring[-1] and len(ring) >= 4:
            out.append(ring)
    return out


def clean_ring(pts):
    """Drop the closing point and near-duplicate vertices."""
    out = []
    for p in pts:
        if not out or math.dist(out[-1], p) > 0.15:
            out.append(p)
    if len(out) > 1 and math.dist(out[0], out[-1]) <= 0.15:
        out.pop()
    return out


def clip_segment(a, b, r):
    """Part of segment a-b inside the square [-r, r]^2, or None."""
    t0, t1 = 0.0, 1.0
    d = (b[0] - a[0], b[1] - a[1])
    for axis in (0, 1):
        for sign in (-1, 1):
            p, q = sign * d[axis], r - sign * a[axis]
            if p == 0:
                if q < 0:
                    return None
            elif p < 0:
                t0 = max(t0, q / p)
            else:
                t1 = min(t1, q / p)
    if t0 > t1:
        return None
    at = lambda t: (round(a[0] + d[0] * t, 2), round(a[1] + d[1] * t, 2))
    return at(t0), at(t1)


def clip_line(pts, r):
    pieces, current = [], []
    for a, b in zip(pts, pts[1:]):
        seg = clip_segment(a, b, r)
        if seg is None:
            current = []
            continue
        if not current or math.dist(current[-1], seg[0]) > 0.01:
            current = [seg[0]]
            pieces.append(current)
        current.append(seg[1])
    return [p for p in pieces if len(p) > 1]


def convert(path, radius, center=None, match=None):
    nodes, ways, relations, tagged_nodes = parse(path)
    if center is None:
        found = find_school(nodes, ways, relations, tagged_nodes, match)
        if not found:
            sys.exit("No matching school in this file. Pass --center LAT,LON.")
        spread = max(math.dist(projector(*found[0][1:])(f[1:]), (0, 0)) for f in found)
        if spread > 150:
            sys.exit("Several matching schools, pass --match or --center:\n"
                     + "\n".join("  %s  %.6f,%.6f" % f for f in found))
        center = found[0][1:]
        source = found[0][0].strip()
    else:
        source = "--center"
    to_xz = projector(*center)

    def pts_of(refs):
        return [to_xz(nodes[r]) for r in refs if r in nodes]

    buildings, areas, roads = [], [], []
    stats = {"height_from_osm": 0, "height_assumed": 0, "holes_ignored": 0}

    def add_building(refs, tags):
        ring = clean_ring(pts_of(refs))
        if len(ring) < 3:
            return
        cx = sum(p[0] for p in ring) / len(ring)
        cz = sum(p[1] for p in ring) / len(ring)
        if abs(cx) > radius or abs(cz) > radius:
            return
        h, real = height_of(tags)
        stats["height_from_osm" if real else "height_assumed"] += 1
        kind = "school" if is_school(tags) else tags.get("building", "yes")
        buildings.append({"pts": ring, "h": h, "kind": kind, "name": tags.get("name", "")})

    def add_area(refs, tags):
        kind = None
        if tags.get("amenity") in ("school", "kindergarten"):
            kind = "school"
        elif tags.get("leisure") in ("park", "garden", "playground"):
            kind = "park"
        elif tags.get("leisure") == "pitch":
            kind = "pitch"
        elif tags.get("amenity") == "parking":
            kind = "parking"
        ring = clean_ring(pts_of(refs))
        if kind and len(ring) >= 3 and any(abs(x) <= radius and abs(z) <= radius for x, z in ring):
            areas.append({"pts": ring, "kind": kind, "name": tags.get("name", "")})

    in_relation = set()
    for _, members, tags in relations:
        if tags.get("type") != "multipolygon":
            continue
        outers = [ref for t, ref, role in members if t == "way" and role != "inner" and ref in ways]
        stats["holes_ignored"] += sum(1 for t, _, role in members if role == "inner")
        for ring in rings([ways[r][0] for r in outers]):
            if "building" in tags:
                add_building(ring, tags)
                in_relation.update(outers)
            else:
                add_area(ring, tags)

    for wid, (refs, tags) in ways.items():
        closed = len(refs) >= 4 and refs[0] == refs[-1]
        if "building" in tags and closed and wid not in in_relation:
            add_building(refs, tags)
        elif "highway" in tags and tags.get("area") != "yes":
            kind = tags["highway"].replace("_link", "")
            if kind not in ROAD_WIDTH or tags.get("tunnel") == "yes":
                continue
            width = number(tags.get("width")) or ROAD_WIDTH[kind]
            for piece in clip_line(pts_of(refs), radius):
                roads.append({"pts": piece, "w": width, "type": kind, "name": tags.get("name", "")})
        elif closed:
            add_area(refs, tags)

    return {
        "attribution": "© OpenStreetMap contributors (ODbL)",
        "center": [round(center[0], 6), round(center[1], 6)],
        "center_from": source,
        "radius": radius,
        "stats": stats,
        "buildings": buildings,
        "areas": areas,
        "roads": roads,
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("osm")
    ap.add_argument("--radius", type=float, default=250.0, help="half side of the square, metres")
    ap.add_argument("--center", help="LAT,LON")
    ap.add_argument("--match", help="text in the school's name")
    ap.add_argument("--out", default="game/map/area.json")
    args = ap.parse_args()
    center = tuple(float(v) for v in args.center.split(",")) if args.center else None
    data = convert(args.osm, args.radius, center, args.match)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
    print("centre %s from %s" % (data["center"], data["center_from"]))
    print("buildings %d, roads %d, areas %d, %s"
          % (len(data["buildings"]), len(data["roads"]), len(data["areas"]), data["stats"]))


if __name__ == "__main__":
    main()
