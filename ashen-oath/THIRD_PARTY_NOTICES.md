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

## 0x72 DungeonTileset II 확장 (다른 사람들이 만든 무료 확장, 0x72 페이지의 확장 목록에서)

- **16x16 Enchanted Forest Characters** — Superdark — https://superdark.itch.io/enchanted-forest-characters
  - 작가 글: 무료, 무료·상업 프로젝트 어디든 사용·수정 가능, 출처 표시는 필요 없음(해 주면 고맙다)
  - 사용: Golem(석상 골렘), Troll(역병 거인), ForestGuardian(균형의 심판자), Bandit(그림자 암살자),
    0.20.2 숲의 무리: GnollBrute·GnollScout·GnollShaman·GnollOverseer(놀 무리), Large·Normal·SmallMushroom(버섯 사슬),
    Ent(고목 정령), Centaur_M(켄타우로스 궁수), Fairy(요정),
    0.20.3: ElvenKnight·Ranger·Wizard·NormalCleric(용병 동료), TallCleric(타락한 사제)
  - 원본: `production/art/source/ext/forest/`
- **16x16 Free NPC Pack** — Superdark — https://superdark.itch.io/16x16-free-npc-pack (위와 같은 작가·같은 조건: 무료, 상업 가능)
  - 사용: 떠돌이 상인, 사슬에 묶인 사람(마을 사람·아낙·공주·왕·주교·수녀), 대장장이
  - 원본: `production/art/source/ext/npc/npc_characters.png`
- **red demon attack** — gelezo43 (itch.io 댓글 https://itch.io/post/14696304, 0x72가 확장 목록에 올림)
  - 0x72의 큰 악마(CC0)에 공격 동작 9칸을 더한 그림. 따로 라이선스 글은 없고, 쓰고 싶다는 사람에게 작가가 "Of course!"라고 답함
  - 사용: 잿빛 군주 자세 (웅크림·할퀴기·포효·펄쩍·해일)
  - 원본: `production/art/source/ext/red_demon/red_demon_attack.png`
- **Dajeki의 크기별 캐릭터 시트** (itch.io 댓글 https://itch.io/post/7382123, 0x72가 확장 목록에 올림)
  - 0x72(CC0)·Superdark(무료, 상업 가능)·Anritool(CC0, https://anritool.itch.io/cr-tileset) 캐릭터를 16x32·32x32 칸으로 모은 것
  - 사용: 역병 의사(저주 사제), 보라 두건 마법사(어둠 마법사), 키 큰 해골(해골 궁수), 망토 기사(타락한 기사),
    유령·늑대인간·굶주린 늑대·놀 약탈자·동굴 곰 (새 적), 0.20 난이도 전용 적 (붉은 해골·붉은 악귀·버섯·황금 갑옷·몽둥이 오크·쌍검), 미믹
  - 원본: `production/art/source/ext/dajeki/chars_16x32.png`, `chars_32x32.png`
- 합친 시트: `tools/sprites/pack_ext.gd` → `assets/sprites/ext/ext_sheet.png`

## Sound effects

- `assets/audio/sfx/*.wav` are synthesized by this project's own script `tools/audio/gen_sfx.py`
  (Python standard library only). No third-party audio is used.
- Background music `assets/audio/bgm/*.wav` (4 tracks) is composed and synthesized by `tools/audio/gen_bgm.py`
  (melodies written in the script, chiptune synth in the Python standard library). No third-party audio is used.


## 잿빛 군주 그림 (AI 생성, 프로젝트 소유자 제공)

- `production/art/source/ashen_lord_sheet_gemini.webp`: 프로젝트 소유자가 Google Gemini로 만든 컨셉 시트 (2026-12-12)
- `assets/sprites/bosses/ashen_lord.png`: 위 시트에서 `tools/sprites/cut_ashen_lord.gd`로 잘라 배경을 지우고 줄인 것
- 서드파티 저작물이 아니라 프로젝트용으로 만든 그림. Gemini 생성물 이용 조건은 Google 약관을 따른다.
