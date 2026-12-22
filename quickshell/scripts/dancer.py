#!/usr/bin/env python3
"""Tiny dancers: turns an animated GIF / WebP into a sprite sheet for the crew.

  dancer.py add <file> [name] [--cut]   add one (--cut: the picture ends at the
                                        waist or knees, so only stand it on an edge)
  dancer.py remove <name>
  dancer.py list

Sheets and crew.json live in quickshell/assets/dancers. The picture needs a
transparent background. The shell picks changes up by itself. Needs ImageMagick.
"""
import json
import math
import re
import subprocess
import sys
import tempfile
from pathlib import Path

DIR = Path(__file__).resolve().parent.parent / "assets" / "dancers"
CREW = DIR / "crew.json"
STEP = 40          # ms per step: the shell's shared 24 fps tick
TALL = 128         # tallest a frame is kept at
COLS = 16
MAX = 320          # steps, about 13 s


def magick(*a):
    r = subprocess.run(["magick", *map(str, a)], capture_output=True, text=True)
    if r.returncode:
        sys.exit("magick: " + r.stderr.strip()[:300])
    return r.stdout


def load():
    return json.loads(CREW.read_text()) if CREW.exists() else []


def save(crew):
    DIR.mkdir(parents=True, exist_ok=True)
    tmp = CREW.with_suffix(".tmp")
    tmp.write_text("[\n" + ",\n".join("  " + json.dumps(c, separators=(",", ":")) for c in crew) + "\n]\n")
    tmp.replace(CREW)


def add(src, name, cut):
    src = Path(src)
    info = magick(src, "-format", "%m %T ", "info:").split()
    # ImageMagick reports GIF delays in hundredths of a second, WebP in milliseconds
    unit = 10 if info[0] == "GIF" else 1
    delays = [max(20, int(x) * unit) for x in info[1::2]]
    if len(delays) < 2:
        sys.exit(f"{src.name}: not animated")
    # which picture is up at every step
    ends, t = [], 0
    for d in delays:
        t += d
        ends.append(t)
    shown, i = [], 0
    for k in range(max(2, min(MAX, round(t / STEP)))):
        while i < len(ends) - 1 and ends[i] <= k * STEP:
            i += 1
        shown.append(i)
    used = sorted(set(shown))
    with tempfile.TemporaryDirectory() as tmp:
        magick(src, "-coalesce", "-background", "none", "-resize", f"x{TALL}>", f"{tmp}/%04d.png")
        files = [f"{tmp}/{i:04d}.png" for i in used]
        # the box that holds every frame, so the feet end up on the bottom edge
        box = magick(*files, "-alpha", "extract", "-threshold", "25%", "-evaluate-sequence", "max",
                     "-trim", "-format", "%w %h %X %Y", "info:").split()
        w, h, x, y = (int(v) for v in box)
        if magick(files[0], "-alpha", "extract", "-format", "%[fx:p{0,0}.r]", "info:").strip() != "0":
            print(f"{src.name}: the background doesn't look transparent")
        rows = math.ceil(len(used) / COLS)
        sheet = DIR / f"{name}.png"
        DIR.mkdir(parents=True, exist_ok=True)
        # a clear 2 px gutter keeps neighbours from bleeding in when scaled
        magick("montage", *files, "-crop", f"{w}x{h}+{x}+{y}", "+repage", "-background", "none",
               "-gravity", "center", "-geometry", f"{w}x{h}+2+2", "-tile", f"{COLS}x{rows}",
               "-define", "png:compression-level=9", f"PNG32:{sheet}")
    at = {f: n for n, f in enumerate(used)}
    entry = {"name": name, "w": w + 4, "h": h + 4, "frames": len(used), "steps": [at[i] for i in shown]}
    if entry["steps"] == list(range(len(used))):
        del entry["steps"]
    if cut:
        entry["cut"] = True
    save([c for c in load() if c["name"] != name] + [entry])
    print(f"{name}: {len(used)} frames, {w}x{h}, {sheet.stat().st_size // 1024} KB")


def main(a):
    cut = "--cut" in a
    a = [x for x in a if x != "--cut"]
    if len(a) >= 2 and a[0] == "add":
        name = re.sub(r"[^a-z0-9]+", "-", (a[2] if len(a) > 2 else Path(a[1]).stem).lower()).strip("-")
        add(a[1], name or "dancer", cut)
    elif len(a) == 2 and a[0] == "remove":
        crew = load()
        if not any(c["name"] == a[1] for c in crew):
            sys.exit(f"no dancer called {a[1]}")
        save([c for c in crew if c["name"] != a[1]])
        (DIR / f"{Path(a[1]).name}.png").unlink(missing_ok=True)
    elif a == ["list"]:
        print("\n".join(c["name"] for c in load()))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
