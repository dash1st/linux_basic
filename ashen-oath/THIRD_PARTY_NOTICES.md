# Third-Party Notices

## Galmuri (갈무리) font

- Author: Lee Minseo (quiple), https://github.com/quiple/galmuri
- Version: release `v2.40.4`. `Galmuri11.ttf` (copied from `my-game/assets/fonts/galmuri/`), `Galmuri9.ttf` and `Galmuri7.ttf`
  (from `Galmuri-v2.40.4.zip`, GitHub release, downloaded 2026-12-05). All unmodified; the zip's `LICENSE.txt` is identical to `OFL.txt`.
- Used for: all UI text (Galmuri11 = default theme font; Galmuri9/7 for small text, chosen by `UiKit.font_for()`)
- License: SIL Open Font License, Version 1.1 — full text in `assets/fonts/galmuri/OFL.txt`
- Copyright (c) 2019–2025 Lee Minseo (quiple@quiple.dev). No Reserved Font Name declared.
  The font is bundled with the game and is not sold by itself.

## 16x16 DungeonTileset II — 0x72

- Author: 0x72 (Robert), https://0x72.itch.io/dungeontileset-ii
- Version: v1.7 (`0x72_DungeonTilesetII_v1.7.zip`, downloaded 2026-12-05)
- Files used: `assets/sprites/0x72/dungeon_tileset_ii.png` (renamed from `0x72_DungeonTilesetII_v1.7.png`, unmodified),
  `tile_list.txt` (from `tile_list_v1.7`), `README.txt`
- Used for: floor, walls, wall decorations, columns, crates, hero sprites (later: monsters, weapons, items)
- License: Creative Commons Zero v1.0 Universal (CC0) — stated on the itch.io page ("Asset license") and
  in the description. No attribution required; credited here anyway.

## Sound effects

- `assets/audio/sfx/*.wav` are synthesized by this project's own script `tools/audio/gen_sfx.py`
  (Python standard library only). No third-party audio is used.


## 잿빛 군주 그림 (AI 생성, 프로젝트 소유자 제공)

- `production/art/source/ashen_lord_sheet_gemini.webp`: 프로젝트 소유자가 Google Gemini로 만든 컨셉 시트 (2026-12-12)
- `assets/sprites/bosses/ashen_lord.png`: 위 시트에서 `tools/sprites/cut_ashen_lord.gd`로 잘라 배경을 지우고 줄인 것
- 서드파티 저작물이 아니라 프로젝트용으로 만든 그림. Gemini 생성물 이용 조건은 Google 약관을 따른다.
