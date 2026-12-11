# 그림 부탁 목록 (제미나이 등 이미지 AI용)

잿빛 군주 컨셉 시트를 잘라 쓸 때 걸렸던 점: 칸 테두리 선, 바닥 격자, "FRAME 01" 같은 글자, 옆 자세 날개가 칸 밖으로 넘어온 것,
발밑 그림자. 아래 조건대로 받으면 잘라 붙이는 작업이 훨씬 깨끗해진다.

## 모든 그림에 붙일 공통 조건 (그대로 복사)

```
Pixel art sprite sheet for a top-down 2D dungeon game.
- Solid flat background, single color #FF00FF (pure magenta), no gradient, no texture.
- NO text, NO labels, NO frame borders, NO grid lines, NO UI, NO palette swatches.
- NO ground shadow under the character, no glow or particles outside the character silhouette.
- All poses in ONE horizontal row, evenly spaced, with at least 40px of empty background between poses.
- Every pose at the SAME scale, feet on the same baseline, character facing the viewer (3/4 front view).
- Wings, weapons and tails must stay inside each pose's own space (never overlap the next pose).
- Crisp hard pixel edges, no anti-aliasing, no blur, limited palette (max 16 colors).
- Each pose drawn as true pixel art at {SIZE} pixels, then upscaled 8x with nearest neighbor.
```

`{SIZE}`: 보스는 `64x72`, 큰 보스는 `80x80`, 영웅·작은 적은 `16x28`.

---

## 1순위: 균형의 심판자 (협동 7층 최종 보스)

지금은 예전 잿빛 군주와 같은 큰 악마 그림을 색만 바꿔 쓰고 있다. 잿빛 군주가 새 그림이 되면서 둘이 전혀 다르게 생겨야 한다.
모습을 4가지로 바꾸는 보스라 **모습마다 한 칸**이 필요하다.

```
Final boss "Arbiter of Balance" for a co-op dungeon game. A tall, floating celestial judge:
a faceless golden mask, long white-and-gold robes, a large balance scale held in one hand,
a ring of 4 glowing symbols orbiting behind its head. Calm, majestic, slightly ominous.
6 poses in one row, 64x72 pixels each:
1. Idle (floating, scale held level)
2. Beast aspect: same body, robes turn green, mask grows antlers and fangs
3. Armored aspect: same body, covered in heavy silver plate armor, mask becomes a helmet visor
4. Undead aspect: same body, robes tattered and purple, mask cracked showing a skull
5. Demon aspect: same body, robes crimson, mask with horns and burning eyes
6. Judgment: arms raised, scale tipping, blinding light from the mask (attack pose)
(+ 공통 조건, SIZE = 64x72)
```

## 2순위: 다른 보스들 (각 5자세: 서 있기 / 공격 준비 / 대표 공격 / 두 번째 공격 / 쓰러짐)

| 보스 | 층 | 지금 쓰는 그림 | 부탁할 모습 |
|---|---|---|---|
| 돌 골렘 | 2층 | 0x72 오우거를 회색으로 | 이끼 낀 돌덩이 거인, 가슴에 푸른 룬. 공격: 주먹으로 땅 내리치기, 바위 던지기 |
| 리치 | 3층 | 0x72 강령술사 | 해골 마법사, 보랏빛 망토, 떠 있는 성물함. 공격: 해골 소환, 저주 구슬 |
| 타락한 기사 | 4층 | 0x72 기사를 빨갛게 | 검게 녹슨 갑옷, 부러진 붉은 깃털, 큰 양손검. 공격: 돌진 베기, 칼을 땅에 꽂기 |
| 역병 거인 | 5층 | 0x72 큰 좀비를 초록으로 | 부풀어 오른 초록 거인, 등에 고름 주머니. 공격: 독 토하기, 배 터뜨리기 |

예시 (돌 골렘):

```
Boss "Stone Golem": a hulking moss-covered rock giant with a glowing blue rune on its chest.
5 poses in one row, 64x72 pixels each:
1. Idle  2. Wind-up (fist raised high)  3. Ground slam (fist hitting the floor, rock debris)
4. Throwing a boulder  5. Defeated (crumbling into rubble, kneeling)
(+ 공통 조건, SIZE = 64x72)
```

## 3순위: 영웅 (레인저·연금술사)

지금 영웅은 모두 0x72 시트의 16x28짜리 작은 그림이다. 큰 그림을 받으면 다른 영웅과 크기·화풍이 안 맞으니
**반드시 16x28, 0x72 DungeonTileset II와 같은 화풍**으로 부탁한다. 걷기 4칸 + 서 있기 4칸.

```
Tiny pixel art hero, 16x28 pixels, style matching "0x72 DungeonTileset II".
Elf ranger girl, green hood, leather armor, longbow on her back.
8 frames in one row: 4 idle frames (subtle breathing), 4 run frames.
(+ 공통 조건, SIZE = 16x28)
```

연금술사는 같은 틀로 "Dwarf alchemist, brown apron, goggles on forehead, glass flasks on his belt".

---

받은 그림은 `production/art/source/`에 넣고 말하면, `tools/sprites/cut_ashen_lord.gd`처럼 잘라 붙이는 도구를 만들어 넣는다.
