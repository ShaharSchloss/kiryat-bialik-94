#!/usr/bin/env python3
"""Tests osm_to_map.py on an INVENTED town at 10N 10E (not real map data).

  python3 tools/test_osm_to_map.py                 # run the checks
  python3 tools/test_osm_to_map.py --write X.osm   # also keep the sample file
"""
import math
import os
import random
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from osm_to_map import convert, projector  # noqa: E402

LAT, LON = 10.0, 10.0


def sample():
    nodes, ways, rels = [], [], []

    def node(x, z, tags=None):
        nid = len(nodes) + 1
        lat = LAT - z / 110950.0
        lon = LON + x / (111320.0 * math.cos(math.radians(LAT)))
        nodes.append((nid, lat, lon, tags or {}))
        return nid

    def way(refs, tags):
        ways.append((1000 + len(ways), refs, tags))
        return ways[-1][0]

    def box(x, z, w, d, tags, angle=0.0):
        c, s = math.cos(angle), math.sin(angle)
        refs = [node(x + px * c - pz * s, z + px * s + pz * c)
                for px, pz in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))]
        return way(refs + [refs[0]], tags)

    box(0, 0, 90, 60, {"amenity": "school", "name": "תיכון אורט (בדיקה)"})
    box(-10, -12, 34, 10, {"building": "school", "building:levels": "3"})
    box(22, 8, 10, 20, {"building": "yes"}, angle=0.3)
    rng = random.Random(4)
    for gx in range(-220, 221, 28):
        for gz in range(-220, 221, 34):
            if abs(gx) < 75 and abs(gz) < 65:
                continue
            if abs(gz - 45) < 14:
                continue
            box(gx, gz, rng.uniform(10, 20), rng.uniform(8, 13),
                {"building": rng.choice(["apartments", "house", "yes"])}, rng.uniform(-0.3, 0.3))
    way([node(x, 45) for x in range(-400, 401, 50)], {"highway": "residential", "name": "ניר עם (בדיקה)"})
    way([node(-60, z) for z in range(-240, 241, 40)], {"highway": "service"})
    way([node(-45, 38), node(45, 38)], {"highway": "footway"})
    box(130, 80, 40, 30, {"leisure": "park"})
    outer = box(-150, 90, 24, 24, {})
    inner = box(-150, 90, 8, 8, {})
    rels.append((5000, [("way", outer, "outer"), ("way", inner, "inner")],
                 {"type": "multipolygon", "building": "apartments", "height": "12"}))

    out = ['<?xml version="1.0" encoding="UTF-8"?>', '<osm version="0.6" generator="synthetic-test">']

    def tags_xml(tags):
        return "".join('<tag k="%s" v="%s"/>' % kv for kv in tags.items())

    for nid, lat, lon, tags in nodes:
        out.append('<node id="%d" lat="%.7f" lon="%.7f">%s</node>' % (nid, lat, lon, tags_xml(tags)))
    for wid, refs, tags in ways:
        out.append('<way id="%d">%s%s</way>' % (wid, "".join('<nd ref="%d"/>' % r for r in refs), tags_xml(tags)))
    for rid, members, tags in rels:
        out.append('<relation id="%d">%s%s</relation>' % (
            rid, "".join('<member type="%s" ref="%d" role="%s"/>' % m for m in members), tags_xml(tags)))
    out.append("</osm>")
    return "\n".join(out)


def main():
    xml = sample()
    if len(sys.argv) > 2 and sys.argv[1] == "--write":
        path = sys.argv[2]
    else:
        path = os.path.join(tempfile.mkdtemp(), "sample.osm")
    with open(path, "w", encoding="utf-8") as f:
        f.write(xml)
    data = convert(path, 250)
    x, z = projector(LAT, LON)((LAT + 0.001, LON + 0.001))
    assert x > 0 and z < 0, "east must be +x and north -z"
    assert abs(data["center"][0] - LAT) < 1e-4, data["center"]
    heights = {b["h"] for b in data["buildings"]}
    assert 9.5 in heights and 12.0 in heights, "levels and height tags are used"
    assert data["stats"]["holes_ignored"] == 1
    assert all(abs(c) <= 250 for r in data["roads"] for p in r["pts"] for c in p), "roads clipped"
    assert any(a["kind"] == "school" for a in data["areas"])
    print("OK: %d buildings, %d roads, %d areas" % (
        len(data["buildings"]), len(data["roads"]), len(data["areas"])))


if __name__ == "__main__":
    main()
