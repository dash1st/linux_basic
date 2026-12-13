"""0x72 tile_list.txt -> src/art/atlas_data.gd (이름 -> Rect2i 상수).

실행: python tools/sprites/build_atlas.py
tile_list 형식: <이름> <x> <y> <w> <h>
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/sprites/0x72/tile_list.txt"
OUT = ROOT / "src/art/atlas_data.gd"

lines = []
for raw in SRC.read_text(encoding="utf-8").splitlines():
    parts = raw.split()
    if len(parts) != 5:
        continue
    name, x, y, w, h = parts[0], *map(int, parts[1:])
    lines.append(f'\t"{name}": Rect2i({x}, {y}, {w}, {h}),')

OUT.write_text(
    "class_name AtlasData\n"
    "## 자동 생성 파일 — 직접 편집 금지. tools/sprites/build_atlas.py 로 다시 만든다.\n"
    "## 출처: 0x72 16x16 DungeonTileset II v1.7 (CC0)\n\n"
    'const SHEET := "res://assets/sprites/0x72/dungeon_tileset_ii.png"\n\n'
    "const REGIONS := {\n" + "\n".join(lines) + "\n}\n",
    encoding="utf-8",
)
print(f"{len(lines)} regions -> {OUT.relative_to(ROOT)}")
