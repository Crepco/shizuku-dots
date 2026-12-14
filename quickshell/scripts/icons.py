#!/usr/bin/env python3
"""Shizuku icon theme: Papirus, recoloured to the wallpaper palette.

  icons.py [JOB]      rebuild from JOB ({colors, mode}) or ~/.cache/shizuku/theme.json,
                      then switch GTK over to it

* folders (Papirus' blue set) take the accent: front in the accent, back a
  shade darker, the paper inside cream, the glyph in the background colour
* file-type icons keep their shapes; each colour moves to the palette accent
  (of the wallpaper's own colours) nearest in hue, keeping some of its own
  lightness so shading survives;
  and the white/grey page becomes a softly tinted one
* everything else (apps, symbolic icons) comes from Papirus / Papirus-Dark

Two copies alternate (Shizuku-icons-a / -b) so GTK notices the change, and
only one is rebuilt per run. Run by wallpaper.py in the background."""
import colorsys
import json
import math
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
SRC = Path("/usr/share/icons/Papirus")
OUT = HOME / ".local" / "share" / "icons"
CACHE = HOME / ".cache" / "shizuku"
THEME = CACHE / "theme.json"
CUR = CACHE / "icon-theme"
HEX = re.compile(r"#([0-9a-fA-F]{6})\b")


# ── OKLCH (same maths as wallpaper.py) ──
def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _gam(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def to_oklch(h):
    r, g, b = (_lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360


def from_oklch(L, C, H):
    for _ in range(30):            # pull chroma in until it fits sRGB
        a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
        l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
        m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
        s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
        rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
               -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
               -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
        if all(-0.001 <= v <= 1.001 for v in rgb):
            break
        C *= 0.9
    return "%02x%02x%02x" % tuple(round(max(0, min(1, _gam(max(0, v)))) * 255) for v in rgb)


def hue_dist(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)


def recolour_fn(c):
    """A function hex → hex for file-type icons."""
    # only the wallpaper's own colours, so every icon sits in one family
    accents = [to_oklch(c[k].lstrip("#")) for k in ("peach", "cream", "slateBlue", "mauve", "purple")]
    accents = [a for a in accents if a[1] > 0.03] or [to_oklch(c["peach"].lstrip("#"))]
    base = to_oklch(c["bg"].lstrip("#"))
    paper = to_oklch(c["cream"].lstrip("#"))
    memo = {}

    def f(h):
        h = h.lower()
        if h in memo:
            return memo[h]
        L, C, H = to_oklch(h)
        if C < 0.03:                                   # greys / white pages: a breath of the palette
            out = from_oklch(L, min(0.03, 0.012 + 0.25 * paper[1]), paper[2])
        else:
            aL, aC, aH = min(accents, key=lambda a: hue_dist(a[2], H))
            out = from_oklch(0.55 * L + 0.45 * aL, min(aC * 1.05, max(C * 0.7, aC * 0.8)), aH)
        memo[h] = out
        return out
    return f


def folder_fn(c):
    """Fixed mapping for Papirus' blue folders."""
    acc = to_oklch(c["peach"].lstrip("#"))
    cream = to_oklch(c["cream"].lstrip("#"))
    m = {"5294e2": from_oklch(acc[0], acc[1], acc[2]),                       # front
         "4877b1": from_oklch(acc[0] - 0.12, acc[1] * 0.95, acc[2]),         # back
         "1d344f": c["bg"].lstrip("#").lower(),                               # glyph
         "e4e4e4": from_oklch(max(0.88, cream[0]), min(0.04, cream[1]), cream[2])}   # paper
    fallback = recolour_fn(c)
    return lambda h: m.get(h.lower()) or fallback(h)


def build(dest, c, inherits):
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)
    rec, fold = recolour_fn(c), folder_fn(c)
    dirs = []
    for size in sorted(p.name for p in SRC.iterdir() if p.is_dir()):
        for ctx, fn in (("places", fold), ("mimetypes", rec)):
            src = SRC / size / ctx
            if not src.is_dir():
                continue
            out = dest / size / ctx
            out.mkdir(parents=True, exist_ok=True)
            dirs.append(f"{size}/{ctx}")
            for f in src.iterdir():
                real = f.resolve()
                if ctx == "places" and "-blue" not in real.name and "user-blue" not in real.name:
                    continue                            # only folders that are blue in Papirus
                if f.is_symlink():
                    target = os.readlink(f)
                    if "/" not in target:               # same-folder link: keep it, its target is made too
                        os.symlink(target, out / f.name)
                        continue
                try:
                    svg = real.read_text()
                except (OSError, UnicodeDecodeError):
                    continue
                (out / f.name).write_text(HEX.sub(lambda m: "#" + fn(m.group(1)), svg))
            # drop links whose targets were skipped
            for f in out.iterdir():
                if f.is_symlink() and not f.exists():
                    f.unlink()

    # index.theme: our dirs first, Papirus' metadata for each, inherit the rest
    idx = (SRC / "index.theme").read_text()
    sections = {}
    for block in re.split(r"\n(?=\[)", idx):
        m = re.match(r"\[([^\]]+)\]", block)
        if m:
            sections[m.group(1)] = block.strip()
    lines = ["[Icon Theme]", "Name=Shizuku icons", "Comment=Papirus recoloured to the wallpaper (Shizuku rice)",
             f"Inherits={inherits},hicolor", "Directories=" + ",".join(dirs), ""]
    for d in dirs:
        if d in sections:
            lines += [sections[d], ""]
    (dest / "index.theme").write_text("\n".join(lines))
    subprocess.run(["gtk-update-icon-cache", "-qf", str(dest)], capture_output=True)


def main():
    try:
        data = json.loads(Path(sys.argv[1] if len(sys.argv) > 1 else THEME).read_text())
    except (OSError, ValueError):
        sys.exit("no theme.json yet")
    c = data["colors"]
    light = data.get("mode") == "light"
    try:
        current = CUR.read_text().strip()
    except OSError:
        current = ""
    name = "Shizuku-icons-b" if current == "Shizuku-icons-a" else "Shizuku-icons-a"
    build(OUT / name, c, "Papirus" if light else "Papirus-Dark")
    CUR.write_text(name)
    # switch GTK 4 / libadwaita (live) and GTK 3 (next start)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", name], capture_output=True)
    ini = HOME / ".config" / "gtk-3.0" / "settings.ini"
    if ini.exists():
        t = re.sub(r"^gtk-icon-theme-name=.*$", f"gtk-icon-theme-name={name}", ini.read_text(), flags=re.M)
        ini.write_text(t)
    # the other copy is now unused
    old = OUT / ("Shizuku-icons-a" if name == "Shizuku-icons-b" else "Shizuku-icons-b")
    if old.exists():
        shutil.rmtree(old)


if __name__ == "__main__":
    main()
