#!/usr/bin/env python3
"""Writes assets/emoji.json for the launcher: [[character, words], …].

Everything comes from this machine: names from Python's Unicode tables, limited
to what the emoji font can draw. Words people really type are added by hand.
Run again after a font update:  python3 scripts/emoji.py
"""
import json, os, subprocess, unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = "Noto Color Emoji"

EXTRA = {
    "😂": "lol laugh haha crying", "🤣": "lol lmao rofl laugh", "😭": "cry sob sad", "🥲": "sad smile happy cry", "🥹": "aww touched",
    "😍": "love heart eyes", "🥰": "love adore", "😘": "kiss", "❤": "love red heart", "💔": "broken heart sad", "🔥": "lit hot flame",
    "✨": "sparkle shiny magic", "👍": "yes ok like good thumbs up", "👎": "no bad dislike thumbs down", "🙏": "please thanks pray namaste",
    "👏": "clap bravo", "🎉": "party celebrate congrats tada", "🥳": "party birthday", "😎": "cool", "🤔": "think hmm", "🫠": "melt",
    "😅": "phew sweat nervous", "😊": "happy blush smile", "🙂": "smile fine", "🙃": "irony upside", "😉": "wink", "😏": "smirk",
    "😴": "sleep zzz tired", "😡": "angry mad", "😤": "huff", "🤯": "mind blown", "😱": "scream shock omg", "🫡": "salute yes sir",
    "🤝": "deal handshake", "💀": "dead skull", "👀": "look eyes watching", "🤷": "shrug idk", "🤦": "facepalm", "💯": "hundred perfect",
    "🚀": "launch ship rocket", "🐛": "bug", "✅": "done check yes tick", "❌": "no cross wrong", "⚠": "warning", "💡": "idea light",
    "☕": "coffee chai tea", "🍕": "pizza", "🍜": "ramen noodles", "🍵": "matcha tea", "🌸": "cherry blossom sakura spring", "🌙": "moon night",
    "🌧": "rain", "☀": "sun sunny", "🎧": "music headphones", "🎵": "music note", "🎶": "music notes", "🐱": "cat", "🐶": "dog", "🦊": "fox",
    "💻": "laptop computer code", "🎮": "game controller", "🙈": "monkey see no evil shy", "🫶": "heart hands love", "✌": "peace victory",
    "👋": "wave hi hello bye", "💪": "strong flex muscle", "🥺": "please puppy eyes", "😇": "angel innocent", "🤗": "hug", "🏏": "cricket",
}
# what comes first when nothing is typed
FIRST = "😂❤😭🔥✨👍🙏🥹😍🥰😊😅🤣💀👀🎉😎🤔🫡🥺😴😡😱🤯🙃😉💔👏💯🚀✅☕🌸🌙🎧🐱"
RANGES = [(0x1F600, 0x1F64F), (0x1F910, 0x1F92F), (0x1F970, 0x1F97A), (0x1FAE0, 0x1FAEF), (0x1F440, 0x1F4AF), (0x1F930, 0x1F93E),
          (0x1FAF0, 0x1FAFF), (0x1F980, 0x1F9FF), (0x1F400, 0x1F43F), (0x1F300, 0x1F3FF), (0x1F4B0, 0x1F5FF), (0x1F680, 0x1F6FF),
          (0x1F7E0, 0x1F7EB), (0x1F940, 0x1F96F), (0x1FA70, 0x1FADF), (0x2600, 0x27BF), (0x2B00, 0x2BFF), (0x2190, 0x23FF)]
FLAGS = {"IN": "india", "US": "usa america united states", "GB": "uk britain england", "JP": "japan", "KR": "korea", "DE": "germany", "FR": "france",
         "CA": "canada", "AU": "australia", "AE": "uae dubai emirates", "SA": "saudi arabia", "PK": "pakistan", "BD": "bangladesh", "NP": "nepal", "LK": "sri lanka",
         "SG": "singapore", "IT": "italy", "ES": "spain", "BR": "brazil", "TR": "turkey", "PS": "palestine", "ID": "indonesia", "MY": "malaysia"}
KAOMOJI = [("(｡♥‿♥｡)", "love heart"), ("(づ｡◕‿‿◕｡)づ", "hug"), ("ʕ•ᴥ•ʔ", "bear"), ("(=^･ω･^=)", "cat neko"), ("(¬‿¬)", "smirk"), ("¯\\_(ツ)_/¯", "shrug idk"),
           ("(╯°□°)╯︵ ┻━┻", "table flip angry"), ("┬─┬ノ( º _ ºノ)", "table put back calm"), ("(ಥ﹏ಥ)", "cry sad"), ("ಠ_ಠ", "disapprove stare"), ("(≧◡≦)", "happy joy"),
           ("(ﾉ◕ヮ◕)ﾉ*:･ﾟ✧", "sparkle magic yay"), ("(•_•) ( •_•)>⌐■-■ (⌐■_■)", "deal with it cool glasses"), ("(⁄ ⁄•⁄ω⁄•⁄ ⁄)", "blush shy"), ("(๑•̀ㅂ•́)و✧", "fight go determined"),
           ("(ง'̀-'́)ง", "fight"), ("(－‸ლ)", "facepalm"), ("(ᵔᴥᵔ)", "dog"), ("(・_・;)", "nervous sweat"), ("(°ロ°) !", "shock surprise"), ("ᕕ( ᐛ )ᕗ", "walk happy"),
           ("(⇀‸↼‶)", "angry pout"), ("(-_-) zzz", "sleep tired"), ("ヾ(•ω•`)o", "wave hi hello"), ("(*^▽^*)", "smile happy"), ("(｡•́︿•̀｡)", "sad pout"), ("♪～(￣ε￣)", "whistle music"),
           ("d(・∀・)b", "thumbs up good"), ("( ˘ ³˘)♥", "kiss"), ("(✿◠‿◠)", "flower cute"), ("(⊙_⊙)", "stare shock"), ("(｀・ω・´)ゞ", "salute yes sir")]


def covered():
    out = subprocess.run(["fc-match", "-f", "%{charset}", FONT], capture_output=True, text=True).stdout
    have = set()
    for part in out.split():
        a, _, b = part.partition("-")
        have.update(range(int(a, 16), int(b or a, 16) + 1))
    return have


def main():
    have, seen, rows = covered(), set(), []

    def add(ch):
        if ch in seen or ord(ch) not in have:
            return
        name = unicodedata.name(ch, "").lower()
        if not name or unicodedata.category(ch) == "Sk":      # skin tones
            return
        seen.add(ch)
        rows.append([ch + ("\ufe0f" if ord(ch) < 0x1F000 else ""), (name + " " + EXTRA.get(ch, "")).strip()])

    for ch in FIRST:
        add(ch)
    for a, b in RANGES:
        for c in range(a, b + 1):
            add(chr(c))
    for code, words in FLAGS.items():
        rows.append(["".join(chr(0x1F1E6 + ord(c) - 65) for c in code), "flag " + words])
    path = os.path.join(ROOT, "assets", "emoji.json")
    with open(path, "w") as f:
        json.dump({"emoji": rows, "kaomoji": KAOMOJI}, f, ensure_ascii=False, separators=(",", ":"))
    print(len(rows), "emoji,", len(KAOMOJI), "kaomoji →", path)


main()
