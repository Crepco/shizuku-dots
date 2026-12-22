#!/usr/bin/env python3
"""Shizuku icon theme: soft folders and files in the wallpaper's colours.

  icons.py [JOB]      rebuild from JOB ({colors, mode}) or ~/.cache/shizuku/theme.json,
                      then switch GTK over to it

* folders: a rounded folder with a soft gradient front and the paper peeking
  out, in the accent; the glyph (music, downloads, pictures…) is Papirus'
* files: a rounded page with a soft fold and a round badge saying what the
  file is (play, note, picture, </>, PDF, zip, lines…), in palette colours
* everything else (apps, symbolic icons) comes from Papirus / Papirus-Dark

Two copies alternate (Shizuku-icons-a / -b) so GTK notices the change, and
only one is built per run. Run by wallpaper.py in the background."""
import colorsys
import fcntl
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


def tone(h, dL=0.0, cM=1.0):
    """A palette colour made lighter/darker (OKLCH L) and more/less colourful."""
    L, C, H = to_oklch(h.lstrip("#"))
    return "#" + from_oklch(max(0, min(1, L + dL)), C * cM, H)


# ── folders: our own soft shape, Papirus' glyph on the front ──
GLYPH = re.compile(r'<path[^>]*fill:?\s*"?#1d344f[^>]*/>', re.I)


def folder_svg(c, glyph="", desktop=False):
    front, back = c["peach"], tone(c["peach"], -0.09)
    hi = tone(c["peach"], 0.05, 0.9)
    paper = tone(c["cream"], 0.08, 0.35)
    ink = tone(c["bg"], 0.02)
    g = glyph.replace("#1d344f", ink).replace("#1D344F", ink)
    g = re.sub(r'style="fill:[^"]*"', f'style="fill:{ink};opacity:0.82"', g)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
 <defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{hi}"/><stop offset="1" stop-color="{front}"/></linearGradient></defs>
 <rect x="4" y="9" width="40" height="34" rx="8" fill="#000" opacity="0.18"/>
 <path d="M4 13a7 7 0 0 1 7-7h7.2a5 5 0 0 1 3.7 1.6L24 10h13a7 7 0 0 1 7 7v19H4z" fill="{back}"/>
 <rect x="8" y="12" width="32" height="15" rx="4" fill="{paper}"/>
 <rect x="4" y="15" width="40" height="27" rx="7.5" fill="url(#f)"/>
 <rect x="4.5" y="15.5" width="39" height="26" rx="7" fill="none" stroke="#fff" stroke-opacity="0.16"/>
 {g}
</svg>
"""


# ── files: a soft page with a round badge saying what it is ──
BADGES = {
    "video":   '<path d="M21.5 25.6v8.8a.8.8 0 0 0 1.2.7l7.2-4.4a.8.8 0 0 0 0-1.4l-7.2-4.4a.8.8 0 0 0-1.2.7z" fill="{ink}"/>',
    "audio":   '<path d="M25.2 23.5v7.6a2.8 2.8 0 1 1-1.6-2.5v-6.4l5.6 1.4v2z" fill="{ink}"/>',
    "image":   '<circle cx="27.4" cy="26.4" r="1.7" fill="{ink}"/><path d="M18.6 34.2l4.1-5.6 3 3.6 1.9-2 3.8 4z" fill="{ink}" stroke="{ink}" stroke-width="0.8" stroke-linejoin="round"/>',
    "code":    '<path d="M22.4 26.2l-3.6 3.8 3.6 3.8M25.6 26.2l3.6 3.8-3.6 3.8" fill="none" stroke="{ink}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
    "text":    '<g fill="{ink}"><rect x="19" y="25.6" width="10" height="1.8" rx="0.9"/><rect x="19" y="29.1" width="10" height="1.8" rx="0.9"/><rect x="19" y="32.6" width="6.5" height="1.8" rx="0.9"/></g>',
    "pdf":     '<text x="24" y="32.6" text-anchor="middle" font-family="Nunito, sans-serif" font-weight="900" font-size="7.2" fill="{ink}">PDF</text>',
    "archive": '<g fill="{ink}"><rect x="22.7" y="22.6" width="2.6" height="1.6" rx="0.5"/><rect x="24.7" y="24.4" width="2.6" height="1.6" rx="0.5"/><rect x="22.7" y="26.2" width="2.6" height="1.6" rx="0.5"/><rect x="24.7" y="28" width="2.6" height="1.6" rx="0.5"/><rect x="22" y="30.2" width="6" height="5" rx="1.6"/></g>',
    "doc":     '<g fill="{ink}"><rect x="19" y="25.2" width="10" height="2.4" rx="1.2"/><rect x="19" y="29.2" width="10" height="1.6" rx="0.8"/><rect x="19" y="32.4" width="7" height="1.6" rx="0.8"/></g>',
    "sheet":   '<g fill="none" stroke="{ink}" stroke-width="1.5"><rect x="19" y="25" width="10" height="10" rx="2"/><path d="M19 30h10M24 25v10"/></g>',
    "slides":  '<g fill="{ink}"><rect x="18.8" y="25" width="10.4" height="7" rx="1.6"/><rect x="23.2" y="32.6" width="1.6" height="2.6" rx="0.6"/></g>',
    "exec":    '<path d="M19.6 26.4l3.4 3.6-3.4 3.6M24.8 34.2h4.4" fill="none" stroke="{ink}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
    "font":    '<text x="24" y="33.4" text-anchor="middle" font-family="Nunito, sans-serif" font-weight="900" font-size="9" fill="{ink}">Aa</text>',
    "file":    '<circle cx="24" cy="30" r="2.2" fill="{ink}"/>',
}


def file_kind(name):
    """Which badge a Papirus mimetype icon name gets, by the words in it."""
    n = name.lower().removesuffix(".svg")
    w = set(re.split(r"[-._+]", n))
    has = lambda *ks: any(k in w for k in ks)
    part = lambda *ks: any(k in n for k in ks)
    if n.startswith("video"):
        return "video"
    if n.startswith("audio"):
        return "audio"
    if n.startswith("image"):
        return "image"
    if n.startswith("font") or has("font", "ttf", "otf", "woff", "truetype", "opentype"):
        return "font"
    if has("pdf", "postscript", "epub", "djvu"):
        return "pdf"
    if part("spreadsheet", "excel") or has("calc", "csv", "sheet", "ods", "xls", "xlsx"):
        return "sheet"
    if part("presentation", "powerpoint") or has("impress", "odp", "ppt", "pptx", "slides"):
        return "slides"
    if part("compress", "archive", "cd-image", "disk-image", "appimage") or has(
            "zip", "tar", "rar", "7z", "gzip", "bzip", "bzip2", "xz", "zstd", "lzma", "deb", "rpm", "iso", "cpio", "lz4", "lzip"):
        return "archive"
    if part("executable", "sharedlib", "shellscript", "msdos") or has("desktop", "bat", "sh", "appimage"):
        return "exec"
    if has("script", "python", "javascript", "typescript", "json", "xml", "html", "css", "java", "rust", "go",
           "ruby", "perl", "php", "lua", "c", "cpp", "csrc", "chdr", "chdr", "makefile", "cmake", "yaml", "toml",
           "sql", "kotlin", "swift", "haskell", "patch", "diff", "markdown", "tex", "latex", "dart", "vue", "svelte",
           "nix", "meson", "qml", "csharp", "scala", "elixir", "erlang", "fortran", "pascal", "r", "julia", "zig"):
        return "code"
    if part("wordprocessing", "msword", "opendocument.text", "abiword") or has("document", "word", "writer", "rtf", "odt", "doc", "docx"):
        return "doc"
    if n.startswith("text"):
        return "text"
    return "file"


def file_svg(c, kind):
    colour = {"video": c["mauve"], "audio": c["peach"], "image": c["slateBlue"], "code": c["purple"],
              "text": c["muted"], "pdf": c["rose"], "archive": c["cream"], "doc": c["slateBlue"],
              "sheet": c["sage"], "slides": c["gold"], "exec": c["borderMid"], "font": c["mauve"],
              "file": c["muted"]}[kind]
    paper = tone(c["cream"], 0.1, 0.25)
    fold = tone(c["cream"], 0.0, 0.35)
    ink = tone(c["bg"], 0.0) if kind != "exec" else tone(c["fg"], 0.0)
    if to_oklch(colour.lstrip("#"))[0] < 0.6:      # dark badge: light glyph
        ink = paper
    badge = BADGES[kind].replace("{ink}", ink)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
 <path d="M14 5h13.2a4 4 0 0 1 2.9 1.2l8.7 8.7a4 4 0 0 1 1.2 2.9V38a6 6 0 0 1-6 6H14a6 6 0 0 1-6-6V11a6 6 0 0 1 6-6z" fill="#000" opacity="0.18" transform="translate(0 1)"/>
 <path d="M14 4h13.2a4 4 0 0 1 2.9 1.2l8.7 8.7a4 4 0 0 1 1.2 2.9V38a6 6 0 0 1-6 6H14a6 6 0 0 1-6-6V10a6 6 0 0 1 6-6z" fill="{paper}"/>
 <path d="M28 4.6V12a4 4 0 0 0 4 4h7.4" fill="{fold}"/>
 <circle cx="24" cy="30" r="9" fill="{colour}"/>
 {badge}
</svg>
"""


def build(dest, c, inherits):
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)

    # folders: one design per Papirus blue variant, glyph taken from its 48px icon
    variants = {}
    for f in (SRC / "48x48" / "places").iterdir():
        real = f.resolve()
        if "-blue" not in real.name and not real.name.startswith("user-blue"):
            continue
        if "bluegrey" in real.name:
            continue
        if real.name not in variants:
            try:
                svg = real.read_text()
            except OSError:
                continue
            glyph = "\n ".join(GLYPH.findall(svg)) if "desktop" not in real.name else ""
            variants[real.name] = folder_svg(c, glyph)
    kinds = {k: file_svg(c, k) for k in BADGES}

    dirs = []
    for size in sorted(p.name for p in SRC.iterdir() if p.is_dir()):
        for ctx in ("places", "mimetypes"):
            src = SRC / size / ctx
            if not src.is_dir():
                continue
            out = dest / size / ctx
            out.mkdir(parents=True, exist_ok=True)
            dirs.append(f"{size}/{ctx}")
            if ctx == "places":
                for name, svg in variants.items():
                    (out / name).write_text(svg)
                for f in src.iterdir():           # folder.svg, folder-music.svg… → our variants
                    if f.name in variants:
                        continue
                    target = f.resolve().name
                    if target in variants:
                        os.symlink(target, out / f.name)
            else:
                for k, svg in kinds.items():
                    (out / f"shizuku-{k}.svg").write_text(svg)
                for f in src.iterdir():
                    if f.suffix == ".svg":
                        kind = file_kind(f.name)               # its own name says most…
                        if kind == "file" and f.is_symlink():
                            kind = file_kind(f.resolve().name)  # …else what Papirus drew it as
                        os.symlink(f"shizuku-{kind}.svg", out / f.name)

    idx = (SRC / "index.theme").read_text()
    sections = {}
    for block in re.split(r"\n(?=\[)", idx):
        m = re.match(r"\[([^\]]+)\]", block)
        if m:
            sections[m.group(1)] = block.strip()
    lines = ["[Icon Theme]", "Name=Shizuku icons", "Comment=Soft folders and files in the wallpaper's colours (Shizuku rice)",
             f"Inherits={inherits},hicolor", "Directories=" + ",".join(dirs), ""]
    for d in dirs:
        if d in sections:
            lines += [sections[d], ""]
    (dest / "index.theme").write_text("\n".join(lines))
    subprocess.run(["gtk-update-icon-cache", "-qf", str(dest)], capture_output=True)


def main():
    CACHE.mkdir(parents=True, exist_ok=True)
    lock = open(CACHE / "icons.lock", "w")      # one build at a time; the job is read
    fcntl.flock(lock, fcntl.LOCK_EX)            # after the wait, so the newest colours win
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
