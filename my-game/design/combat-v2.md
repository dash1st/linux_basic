# Sling Guard v2 — Combat, Growth and Stages

Design record for the v2 rework (approved by the user 2026-12-02). The one-page brief
(`design/game-brief.md`) points here; stories 008–017 in `production/epics/sling-guard/` trace to the
numbered sections below. All numbers are starting tuning values and live in data/config, never in code.

## In the user's words (2026-12-02, after play)

> 게임을 해봤는데 넘 쉬어 몬스터가 에너지가 있어여 하고 매번 웨이브 마다 에너지 가 점점 강해져야되 그리고
> 업그레이드 하는 무기도 한계치가 있어야되 무한정으로 업그레이드가 되면 안될거 같아. 그리고 메인 캐릭터인
> 대포도 업그레이드가 되어야 할거 같아 대포의 테크 트리를 탈수 있고 테크트리에 따라 업그레이드 되는 것들이
> 여러갈래로 어떤 테크 트리로 가야 할지 중요 하고 몬스터와 무기 간의 상성도 있어야 할거 같아. 그리고 몬스터의
> 종류가 더 다양 해야 하거. 몬스터는 상성이라는게 존재 해야되. 메인 무기 대포뿐만이 아닌 서브 무기를 둘수
> 있거 패시브 스킬 과 액티브 시킬 개념도 두고. 메인 무기의 상성이 안좋더라도. 서브 무기에서 그걸 커버 할수
> 있게 만들어줘

> 스테이지 그림이 하나면 재미가 없고 여러 스테이지 테마가 있고 각 스테이지 마다 지형 요소가 게임을 좌우 할수
> 있어야되 그리고 지형은 매번 랜덤이여야 하고

Choices: 4-element cycle · growth both in-run and permanent · 2 auto turrets on the wall · 2 active buttons with
cooldowns · Korean UI with the Galmuri font.

---

## 1. Elements and matchups

- Four elements: **FIRE, FROST, SHOCK, PHYSICAL**. Every damage source (cannon, sub-weapon, skill, terrain) has one.
- Each monster has a **weakness** (damage ×2) and zero to two **resistances** (×0.5). No immunities except where a
  row says so. Neutral = ×1.
- Element riders (on hit):
  - FIRE: burn, damage over time
  - FROST: slow
  - SHOCK: chains to nearby enemies
  - PHYSICAL: pierce, already the cannon's behaviour
- Feedback: floating damage numbers. A weakness hit is big and yellow with "!", a resisted hit small and grey.
  Every monster shows a small HP bar once damaged.

## 2. Monster HP and roster

- `hp = base_hp × hp_growth^(wave−1)`, with `hp_growth` = 1.10 (wave 10 ≈ 2.4×, wave 20 ≈ 6.1×). Bosses use the same curve.
- Base cannon damage 10 (PHYSICAL).

| Monster | Base HP | Weak | Resist | Trait |
|---|---|---|---|---|
| Slime | 10 | FIRE | FROST | — |
| Big slime | 22 | FIRE | FROST | splits into 2 small slimes (6 HP) |
| Goblin | 8 | FROST | — | fast |
| Shield bearer | 14 | SHOCK | PHYSICAL | blocks frontal balls (kept) |
| Golem | 40 | PHYSICAL | FIRE, SHOCK | slow, tanky |
| Bat | 8 | SHOCK | PHYSICAL | zigzag |
| **Fire imp** | 10 | FROST | FIRE | very fast |
| **Ice wisp** | 12 | FIRE | FROST | reaching the wall freezes the cannon 1 s |
| **Armored beetle** | 45 | SHOCK | PHYSICAL, FIRE | slow, tanky |
| **Ghost** | 16 | FIRE | PHYSICAL | periodically phases out (untargetable, balls pass) |
| **Shaman** | 18 | PHYSICAL | SHOCK | heals nearby monsters periodically |
| **Skeleton archer** | 14 | PHYSICAL | FROST | stops mid-field and shoots arrows at the wall |

Bosses, every 5th wave, in rotation:

| Boss | Base HP | Weak | Resist |
|---|---|---|---|
| Ogre (existing art) | 300 | FROST | FIRE |
| Lich | 500 | FIRE | FROST, PHYSICAL |
| Iron giant | 700 | SHOCK | PHYSICAL |

## 3. Stages, themes and random terrain

- **A run is a chain of stages.** Each boss kill ends the stage, and the run moves to the next stage. Theme order is
  shuffled per run.
- The run seed is random by default (`random_seed` 0); a fixed seed reproduces a run.
- Five themes. Each sets the art, the monster mix weights and an elemental environment modifier:

| Theme | Common monsters | Environment |
|---|---|---|
| Meadow | slime, goblin | none |
| Desert | skeleton archer, beetle | FIRE damage +20% |
| Snowfield | ice wisp, goblin | FROST slow +50% duration, FIRE −20% |
| Volcano | fire imp, golem | FIRE-weak monsters rarer, FROST +20% |
| Swamp | ghost, shaman, slime | SHOCK chains reach 2× as far over water |

- **Procedural map per stage** (seeded):
  - 2–4 winding monster paths from the top edge to the wall, drawn as path tiles.
  - Monsters follow their path instead of walking straight down.
  - Paths never cross the cannon's firing origin and leave a clear zone above the wall.
- **Terrain features**, placed at random off the paths, 4–9 per stage, theme-weighted:

| Feature | Effect |
|---|---|
| Boulder | Solid; cannonballs bounce off it (counts as a bounce) |
| Tree / cactus | Blocks shots; destructible (HP), then gone |
| Water / bog | Monsters in it are slowed 30%; a SHOCK hit on a monster in water chains to all monsters in the same water body |
| Ice patch | Monsters on it move 25% faster; FROST freeze/slow lasts 2× on them |
| Lava pool | Monsters walking through take FIRE damage per second (fire monsters immune) |
| Explosive barrel | Hit by a ball → area explosion (FIRE), removed |
| Crystal (fire/frost/shock) | A cannonball passing through takes the crystal's element for the rest of that shot |

- Terrain may sit on a path only if it is water, ice or lava, which monsters walk through.
- Solid features (boulder, tree, cactus, barrel) never sit on a path.

## 4. Cannon tech tree (in-run)

- **Tech points (TP):** +1 per cleared wave, +2 on a boss wave. They are spent on the TECH screen, which opens after
  the card pick when TP > 0 and can be skipped (TP carries over).
- **Core branch** (always open, capped):
  - Power: +15% damage per level, Lv 5
  - Reload: −10% cooldown per level, Lv 3
  - Caliber: +4 px ball radius per level, Lv 3
  - Ricochet: +1 bounce per level, Lv 2
  - Multishot: +1 ball per level, Lv 2
- **Element branch.** Choose ONE per run; taking its tier 1 locks the other three for the run.
  - Tier 2 is a choice of A or B (exclusive). Tier 3 is the capstone.

| Branch | Tier 1 | Tier 2 A | Tier 2 B | Tier 3 |
|---|---|---|---|---|
| FIRE shells | cannon becomes FIRE | Searing: burn 3 s | Blast: splash 60 px | Inferno: kills leave a 3 s fire patch |
| FROST shells | cannon becomes FROST | Frostbite: slow 40% | Freeze: 15% chance to freeze 1 s | Shatter: frozen/slowed take ×1.5 |
| SHOCK shells | cannon becomes SHOCK | Chain: arcs to 2 nearby | Overcharge: 10% stun 0.8 s | Storm: chain 4, wall bounces emit an arc |
| HEAVY (PHYSICAL) | ball +2 px, damage +10% | Breaker: ignore PHYSICAL resist | Impact: knockback | Siege: +50% vs HP > 50% |

## 5. Cards between waves (capped)

After each cleared wave: choose 1 of 3. Every card has a max level; maxed cards leave the pool.

- **Sub-weapons:** two turret slots on the wall, left and right. They auto-target the nearest monster in range.
  - Flamethrower: FIRE, short cone, burn
  - Frost crossbow: FROST, bolts, slow
  - Tesla coil: SHOCK, chain
  - Ballista: PHYSICAL, piercing bolt
  - A card either equips a new sub-weapon (only while a slot is free) or levels an owned one, up to Lv 5
    (damage, rate, rider strength).
  - Design intent: pick sub-weapons whose element covers the cannon's bad matchups.
- **Passives** (max 4 owned, each Lv 3):
  - Wall regen
  - Critical (chance for ×2)
  - Exploit (weakness multiplier +0.25 per level)
  - Execute (monsters under 8/12/15% HP die)
  - Cooldown (actives −10% per level)
  - Midas (gold +15% per level)
- **Repair:** +3 wall HP. Offered only while the wall is damaged.
- The v1 stat cards (big ball, bounce, reload, double shot, power, max wall) move into the tech tree's core branch
  and the armory. They are no longer cards.

## 6. Active skills

- Two buttons at the bottom of the screen, with radial cooldown. Loadout: choose 2 of the unlocked skills in the
  armory before a run.

| Skill | Element | Effect | Cooldown |
|---|---|---|---|
| Meteor | FIRE | Tap the button, then tap the field: 120 px blast, 5× cannon damage | 25 s |
| Bulwark | — | Wall takes no damage for 5 s | 40 s |
| Blizzard | FROST | All monsters slowed 50% for 6 s + FROST damage | 35 s |
| Thunder | SHOCK | Strikes the 5 highest-HP monsters for 4× cannon damage | 30 s |

## 7. Gold and the armory (permanent)

- Kills drop gold: base by monster type, boss 50. Gold is shown in the HUD and kept after game over, saved under `user://`.
- **Armory screen** (title / pre-run): spend gold on permanent upgrades and unlocks, and pick the 2-skill loadout,
  then START. All upgrades are capped:
  - Wall +2 start HP: Lv 5
  - Start TP +1: Lv 3
  - Base power +5%: Lv 5
  - Gold gain +10%: Lv 5
  - Unlocks: Tesla coil, Ballista, Blizzard, Thunder, the Execute and Midas passives
- Starts unlocked: Flamethrower, Frost crossbow, Meteor, Bulwark; the other four passives.
- Game over shows the gold earned this run, then returns to the armory.

## 8. Text and font

UI text becomes Korean using **Galmuri** (OFL 1.1, https://github.com/quiple/galmuri), bundled under
`assets/fonts/` with its license; credited in `THIRD_PARTY_NOTICES.md`.

## 9. Balance target

- Without upgrades the run should fall around waves 6–8. With a sensible build, a boss should take 3–6 well-placed
  hits on its weakness.
- Story 017 adds `tools/balance/sim.py`, which prints effective DPS vs monster HP per wave so the curve can be tuned.

### Balance pass (2026-12-03)

Tool: `python tools/balance/sim.py` (stdlib only; reads `assets/data/*.tres` and the `GameConfig` defaults;
`--summary`, `--build`, `--theme`, `--hit-rate`, `--aim`, `--set key=value` what-ifs). It is a fluid model:
ball-hits needed per wave (ceil of HP / hit damage, per type, matchups, riders, sub-weapon share) against the
hits a player lands in the time the wave takes to reach the wall. Its key assumptions: 70% hit rate, 0.35 s
re-aim on top of the cooldown, the player gets the card/tech they want each wave, no theme modifiers.

Knob changes:

| Knob | Before | After | Why |
|---|---|---|---|
| `GameConfig.boss_hp_growth` (new; 0 = use `hp_growth`) | — (bosses on `hp_growth` 1.10) | 1.07 | Bosses outgrew capped upgrades (44 hits at wave 5) |
| Ogre `base_hp` | 300 | 115 | Wave 5: 151 HP |
| Lich `base_hp` | 500 | 160 | Wave 10: 294 HP |
| Iron giant `base_hp` | 700 | 140 | Wave 15: 361 HP |
| `wave_count_growth` | 1.5 | 1.7 | More pressure from normal waves so a no-upgrade run still falls once bosses are no longer the wall |
| `hp_growth` (normals) | 1.10 | 1.10 (kept) | Already gives 1–2 neutral hits early, ~3.5 at wave 9–10 |

Sim summary (after):

- **No upgrades:** falls at wave 7 (6 at a 60% hit rate, 8 at 80%). Normal monsters take 1–2 neutral hits in waves 1–4,
  2.9–3.5 by waves 7–9, 4.3 by wave 11.
- **Boss weakness hits to kill** (one landed ball + tech riders + sub-weapon chip), matched builds:
  wave 5 ogre 3.5–4.9, wave 10 lich 2.8–5.7, wave 15 iron giant 3.4–5.8, wave 20 ogre 4.8–6.6.
  Neutral is about 2–3× that and resisted about 2× neutral, so matchups still matter. Second-cycle bosses get harder
  (wave 25 lich: about 8–13 weakness hits).
- **Builds:** core-only and single-branch builds without a sub-weapon go to about waves 20–25; branch + covering
  sub-weapon builds pass 25 in the model. Before, the boss walls (wave 5: 10–14 weakness hits, wave 15: 25–43)
  ended core/FIRE runs at wave 15.
