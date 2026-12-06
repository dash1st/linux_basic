"""Writes the cartoon sprites of design/combat-v6-skill-trees.md §5 as SVG files into
assets/sprites/cartoon/, one per old pixel sprite name (same name, .svg), drawn in the old
sprite's pixel units and written cartoon_lib.DENSITY times larger.

    python -P -E tools/sprites/make_cartoon.py

Animated sprites get _0 and _1 frames. The game draws them through the Art helper
(src/fx/art.gd), which divides a cartoon texture's size by the density.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cartoon_chars import CHARACTERS  # noqa: E402
from cartoon_world import WORLD  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "cartoon"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    count = 0
    for name, draw in CHARACTERS.items():
        for t in (0, 1):
            (OUT / f"{name}_{t}.svg").write_text(draw(t).text(), encoding="utf-8")
            count += 1
    for name, (draw, frames) in WORLD.items():
        if frames == 1:
            (OUT / f"{name}.svg").write_text(draw(0).text(), encoding="utf-8")
            count += 1
        else:
            for t in range(frames):
                (OUT / f"{name}_{t}.svg").write_text(draw(t).text(), encoding="utf-8")
                count += 1
    print(f"{count} svg -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
