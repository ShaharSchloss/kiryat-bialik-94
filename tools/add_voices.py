#!/usr/bin/env python3
"""Add recordings of spoken lines to the game, any number in one go.

    tools/add_voices.py voices.zip more.zip folder/ KB94_013.mp3

Each file is named by its line in game/talk/speech.txt (KB94_013.mp3; also wav,
ogg, m4a). A new recording replaces an older one of the same line. Every file is
trimmed of silence at its ends, brought to one loudness, stripped of all tags and
written to web/voices/, and game/talk/recorded.txt is written afresh. A file that
cannot be read, or whose length does not fit its words, is left out and named;
--force takes those of an odd length too. Needs ffmpeg.
"""
import argparse
import re
import subprocess
import sys
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SPEECH = ROOT / "game/talk/speech.txt"
LIST = ROOT / "game/talk/recorded.txt"
VOICES = ROOT / "web/voices"
NAME = re.compile(r"(KB94_\d{3})\.(mp3|wav|ogg|m4a)$", re.I)
LOUDNESS = -17.0  # LUFS
BIGGEST = 20_000_000
LETTERS = (7.0, 22.0)  # letters a second that a person can be reading at
EDGE = "silenceremove=start_periods=1:start_threshold=-48dB:start_silence=0.08"
TRIM = f"{EDGE},areverse,{EDGE},areverse"


def words():
    out = {}
    for row in SPEECH.read_text(encoding="utf-8").splitlines():
        if row and not row.startswith("#"):
            name, _, rest = row.partition("|")
            out[name] = rest.rsplit("|", 1)[-1]
    return out


def gather(sources, folder):
    """Copy every named recording into `folder`; returns {line: path} and the rest."""
    found, other = {}, []

    def take(label, size, read):
        match = NAME.fullmatch(label.replace("\\", "/").rsplit("/", 1)[-1])
        if not match or size > BIGGEST:
            other.append(label)
            return
        name = match[1].upper()
        if name in found:
            other.append(f"{label} (the same line twice, the later one is used)")
        found[name] = folder / f"{name}.{match[2].lower()}"
        found[name].write_bytes(read())

    for source in map(Path, sources):
        if source.is_dir():
            for path in sorted(p for p in source.rglob("*") if p.is_file() and not p.is_symlink()):
                take(str(path), path.stat().st_size, path.read_bytes)
        elif zipfile.is_zipfile(source):
            with zipfile.ZipFile(source) as archive:
                for item in archive.infolist():
                    if not item.is_dir():
                        take(item.filename, item.file_size, lambda: archive.read(item))
        else:
            take(str(source), source.stat().st_size, source.read_bytes)
    return found, other


def ffmpeg(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-y", *map(str, args)],
                          capture_output=True, text=True)


def length(path):
    run = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                          "-of", "csv=p=0", str(path)], capture_output=True, text=True)
    return float(run.stdout.strip() or 0)


def loudness(path, before=""):
    run = ffmpeg("-i", path, "-af", f"{before}ebur128", "-f", "null", "-")
    values = re.findall(r"^\s+I:\s+(-?[\d.]+) LUFS", run.stderr, re.M)
    return float(values[-1]) if run.returncode == 0 and values else None


def prepare(name, source, text, folder, force):
    """Returns the finished file, or the reason why there is none."""
    level = loudness(source, TRIM + ",")
    if level is None or level < -60:
        return "cannot be read, or silent"
    done = folder / f"done_{name}.mp3"
    run = ffmpeg("-i", source, "-map", "0:a:0", "-map_metadata", "-1", "-map_chapters", "-1",
                 "-af", f"{TRIM},volume={LOUDNESS - level:.2f}dB,alimiter=limit=0.72:level=disabled",
                 "-ac", "1", "-ar", "24000", "-b:a", "64k", "-id3v2_version", "0",
                 "-write_id3v1", "0", "-fflags", "+bitexact", "-flags:a", "+bitexact", done)
    if run.returncode != 0:
        return "cannot be converted"
    seconds = length(done)
    rate = len(re.findall("[א-ת]", text)) / max(seconds, 0.01)
    if not force and not LETTERS[0] <= rate <= LETTERS[1]:
        return f"{seconds:.1f} s does not fit its words ({rate:.0f} letters a second)"
    return done


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("sources", nargs="+")
    parser.add_argument("--force", action="store_true", help="take files of an odd length too")
    args = parser.parse_args()
    lines = words()
    VOICES.mkdir(parents=True, exist_ok=True)
    refused = {}
    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        found, other = gather(args.sources, folder)
        for name in [n for n in found if n not in lines]:
            refused[name] = "no such line in the game"
            del found[name]
        with ThreadPoolExecutor(4) as pool:
            results = pool.map(lambda n: prepare(n, found[n], lines[n], folder, args.force), found)
            for name, result in zip(found, results):
                if isinstance(result, str):
                    refused[name] = result
                else:
                    (VOICES / f"{name}.mp3").write_bytes(result.read_bytes())
    ready = sorted(p for p in VOICES.glob("KB94_*.mp3") if p.stem in lines)
    LIST.write_text("# Lines that have a recording in web/voices, and its length in seconds.\n"
                    "# Written by tools/add_voices.py.\n"
                    + "".join(f"{p.stem}|{length(p):.2f}\n" for p in ready), encoding="utf-8")
    print(f"added {len(found) - sum(n in refused for n in found)}, now {len(ready)} of {len(lines)} lines")
    for name, why in sorted(refused.items()):
        print(f"LEFT OUT {name}: {why}")
    for label in other:
        print(f"not a recording of a line: {label}")
    missing = [n for n in lines if not (VOICES / f"{n}.mp3").exists()]
    print("still missing:", " ".join(missing) or "none")
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main())
