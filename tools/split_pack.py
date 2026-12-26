#!/usr/bin/env python3
"""Cut a web build's index.pck into pieces named after their contents.

Big files in the pack get a piece of their own and the small ones between them
share one, so an update that touches the scripts only changes a piece or two.
web/keep.js puts them together again and keeps them on the device.
Usage: split_pack.py build/web
"""
import hashlib
import json
import pathlib
import struct
import sys

BIG = 100_000

web = pathlib.Path(sys.argv[1])
pack = (web / "index.pck").read_bytes()
magic, version = struct.unpack_from("<4sI", pack, 0)
assert magic == b"GDPC" and version == 4, "unknown pack format"
base, directory = struct.unpack_from("<QQ", pack, 24)

cuts = {0, len(pack), directory}
at = directory + 4
for _ in range(struct.unpack_from("<I", pack, directory)[0]):
    at += 4 + struct.unpack_from("<I", pack, at)[0]
    offset, size = struct.unpack_from("<QQ", pack, at)
    at += 36
    if size >= BIG:
        cuts |= {base + offset, base + offset + size}

(web / "files").mkdir()


def piece(data, end):
    name = "files/%s.%s" % (hashlib.sha256(data).hexdigest()[:20], end)
    (web / name).write_bytes(data)
    return {"at": name, "size": len(data)}


order = sorted(cuts)
parts = [piece(pack[a:b], "bin") for a, b in zip(order, order[1:])]
lists = {"index.pck": parts, "index.wasm": [piece((web / "index.wasm").read_bytes(), "wasm")]}
page = (web / "index.html").read_text()
mark = '<script src="keep.js"></script>'
assert page.count(mark) == 1
(web / "index.html").write_text(page.replace(mark, "<script>window.kbFiles=%s</script>%s" % (json.dumps(lists), mark)))
# The whole files stay as well: a browser without the store loads those.
print("%d pieces, biggest %d" % (len(parts), max(p["size"] for p in parts)))
