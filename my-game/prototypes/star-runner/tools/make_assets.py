# PROTOTYPE - NOT FOR PRODUCTION
"""Builds star-runner/assets from the art and font Ashen Oath already ships.

- assets/heroes.png: hero frames cut from the 0x72 DungeonTileset II (CC0),
  one row per hero, columns = run f0..f3, hit, idle f0. Each frame 16x28.
- assets/galmuri11.woff2: Galmuri11 (OFL) cut down to the characters the page
  uses plus ASCII and the 2350 common Hangul syllables (KS X 1001), so typed
  nicknames still render in the pixel font.

Run after changing any text on the page:
    python my-game/prototypes/star-runner/tools/make_assets.py
Needs: pip install fonttools pillow brotli
"""
import os
import sys

from fontTools import subset
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(HERE)
REPO = os.path.abspath(os.path.join(GAME, "..", "..", ".."))
ASHEN = os.path.join(REPO, "ashen-oath", "assets")
OUT = os.path.join(GAME, "assets")

# order must match HEROES[].row in index.html
HEROES = ["knight_m", "wizzard_m", "elf_m", "elf_f", "dwarf_m"]
FRAMES = ["run_anim_f0", "run_anim_f1", "run_anim_f2", "run_anim_f3", "hit_anim_f0", "idle_anim_f0"]


def tile_list():
    rects = {}
    with open(os.path.join(ASHEN, "sprites", "0x72", "tile_list.txt"), encoding="utf-8") as f:
        for line in f:
            parts = line.split()
            if len(parts) == 5:
                rects[parts[0]] = tuple(int(v) for v in parts[1:])
    return rects


def heroes():
    rects = tile_list()
    sheet = Image.open(os.path.join(ASHEN, "sprites", "0x72", "dungeon_tileset_ii.png")).convert("RGBA")
    out = Image.new("RGBA", (16 * len(FRAMES), 28 * len(HEROES)), (0, 0, 0, 0))
    for r, hero in enumerate(HEROES):
        for c, frame in enumerate(FRAMES):
            x, y, w, h = rects[f"{hero}_{frame}"]
            out.paste(sheet.crop((x, y, x + w, y + h)), (c * 16, r * 28 + 28 - h))
    out.save(os.path.join(OUT, "heroes.png"), optimize=True)


def font():
    text = open(os.path.join(GAME, "index.html"), encoding="utf-8").read()
    chars = set(text) | {chr(c) for c in range(0x20, 0x7F)} | set("·…‘’“”★☆♪✕←→↑↓")
    # the 2350 KS X 1001 Hangul syllables: every byte pair B0A1..C8FE in EUC-KR
    for hi in range(0xB0, 0xC9):
        for lo in range(0xA1, 0xFF):
            try:
                chars.add(bytes([hi, lo]).decode("euc-kr"))
            except UnicodeDecodeError:
                pass
    opts = subset.Options()
    opts.flavor = "woff2"
    opts.layout_features = ["*"]
    f = subset.load_font(os.path.join(ASHEN, "fonts", "galmuri", "Galmuri11.ttf"), opts)
    s = subset.Subsetter(opts)
    s.populate(unicodes=[ord(c) for c in chars])
    s.subset(f)
    subset.save_font(f, os.path.join(OUT, "galmuri11.woff2"), opts)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    heroes()
    font()
    for name in ("heroes.png", "galmuri11.woff2"):
        print(name, os.path.getsize(os.path.join(OUT, name)), "bytes")
    sys.exit(0)
