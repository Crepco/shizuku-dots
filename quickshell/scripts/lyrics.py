#!/usr/bin/env python3
"""Synced lyrics for the Shizuku lyrics overlay (quickshell/lyrics/Lyrics.qml).

  lyrics.py ARTIST TITLE ALBUM SECONDS [FILE_URL]

Prints one JSON object: {"lines": [[seconds, "text"], ...]} or {"lines": []}
when no synced lyrics exist. Sources, in order: a .lrc file next to a local
audio file, then lrclib.net (free, no key). Results, misses included, are
cached in ~/.cache/shizuku/lyrics so each song is only looked up once
(misses are retried after a day)."""
import hashlib
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

CACHE = Path.home() / ".cache" / "shizuku" / "lyrics"
API = "https://lrclib.net/api"
UA = "shizuku-lyrics/1.0"
TAG = re.compile(r"\[(\d+):(\d+(?:\.\d+)?)\]")


def parse_lrc(text):
    out = []
    for raw in text.splitlines():
        tags = TAG.findall(raw)
        if not tags:
            continue
        line = TAG.sub("", raw)
        line = re.sub(r"<\d+:\d+(?:\.\d+)?>", "", line).strip()   # word tags
        for m, s in tags:
            out.append([round(int(m) * 60 + float(s), 2), line])
    out.sort(key=lambda x: x[0])
    return out


def clean_title(t):
    t = re.sub(r"\s*[\(\[][^\)\]]*(official|video|audio|lyrics?|visuali[sz]er|remaster|live|hd|4k)[^\)\]]*[\)\]]", "", t, flags=re.I)
    t = re.sub(r"\s+-\s+.*(remaster|version|edit|mix|live|mono|stereo).*$", "", t, flags=re.I)
    t = re.sub(r"\s*[\(\[]\s*(feat|ft|with)\.?\s[^\)\]]*[\)\]]", "", t, flags=re.I)
    return t.strip() or t


def clean_artist(a):
    a = re.sub(r"\s*(VEVO|- Topic|Official)$", "", a, flags=re.I).strip()
    return re.split(r"\s*(?:,|&| feat\.? | ft\.? | x )\s*", a, maxsplit=1, flags=re.I)[0]


def get(path, params):
    url = f"{API}/{path}?{urllib.parse.urlencode(params)}"
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def from_lrclib(artist, title, album, secs):
    a, t = clean_artist(artist), clean_title(title)
    params = {"artist_name": a, "track_name": t}
    if album:
        params["album_name"] = album
    if secs > 0:
        params["duration"] = int(round(secs))
    hit = get("get", params)
    if hit and hit.get("syncedLyrics"):
        return hit["syncedLyrics"]
    # looser: search and take the closest length that has synced lyrics
    found = get("search", {"track_name": t, "artist_name": a}) or []
    found = [f for f in found if f.get("syncedLyrics")]
    if secs > 0:
        found = [f for f in found if abs((f.get("duration") or 0) - secs) < 8] or found[:0]
    found.sort(key=lambda f: abs((f.get("duration") or 0) - secs))
    return found[0]["syncedLyrics"] if found else None


def local_lrc(url):
    if not url.startswith("file://"):
        return None
    stem = os.path.splitext(urllib.parse.unquote(urllib.parse.urlparse(url).path))[0]
    for ext in (".lrc", ".LRC"):
        p = Path(stem + ext)
        if p.is_file():
            return p.read_text(encoding="utf-8-sig", errors="replace")
    return None


def main():
    artist, title, album, secs = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4] or 0)
    url = sys.argv[5] if len(sys.argv) > 5 else ""
    if not title:
        print('{"lines": []}')
        return
    text = local_lrc(url)
    if text:
        print(json.dumps({"lines": parse_lrc(text)}))
        return

    key = hashlib.sha1(f"{artist}\n{title}\n{round(secs)}".encode()).hexdigest()
    cached = CACHE / f"{key}.json"
    if cached.exists():
        data = json.loads(cached.read_text())
        if data["lines"] or time.time() - cached.stat().st_mtime < 86400:
            print(json.dumps(data))
            return
    try:
        text = from_lrclib(artist, title, album, secs)
    except Exception as e:  # offline or the server hiccuped: say so, cache nothing
        print(json.dumps({"lines": [], "error": str(e)[:120]}))
        return
    data = {"lines": parse_lrc(text) if text else []}
    CACHE.mkdir(parents=True, exist_ok=True)
    cached.write_text(json.dumps(data))
    print(json.dumps(data))


if __name__ == "__main__":
    main()
