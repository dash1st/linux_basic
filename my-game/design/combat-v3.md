# Sling Guard — v3: stages, heroes, endless growth

Builds on `design/combat-v2.md` (elements, monsters, terrain, tech tree, sub-weapons, armory).
Every number below is a starting value and lives in data (`assets/data/`), never in code.

## In the user's words (2026-12-03, after play)

> "웨이브 15 나 20 을 넘어 가면 [TP를] 쓰지도 못하고 계속 남아돌아 … 끊임없는 업그레이드가 되어야 할거 같아.
> 서브 무기들도 향후에는 업그레이드가 되면 좋겠고 … 더 둘 수 있어야 하고. 영웅 시스템을 둬서 영웅이 스스로
> 필드를 돌아다니면서 스스로 싸울 수 있게 … 고용 … 영웅 스킬도 업그레이드 … 스테이지가 있고 각 스테이지마다
> 웨이브가 몇 개씩 존재하고 스테이지가 끝나면 무기고 혹은 영웅 고용이 뜨는 거지. … 포탄이 달라붙는 지형지물 …
> 많이 달라붙으면 내가 눌러서 릴리즈 … 웨이브 진행 상태 프로그레스 바 … 몬스터가 마음껏 다니게 … 지형지물이
> 랜덤으로 이곳저곳 웨이브 내에 생기면 좋을 것 같아"

Choices: TP → endless upgrades **and** gold exchange; heroes **mixed** (owned forever, levelled per run);
stage = **4 waves + boss, endless**; sub-weapon slots **+1 per cleared stage** (reset per run).

## 1. Endless tech (story 018)
- A tech branch at max turns into an **endless rank**: each rank +3 % damage (or the branch's stat), cost
  `min(1 + floor(rank / 3), 5)` TP. Ranks reset each run.
- Service screen: **TP → gold** at `tp_gold_rate` (start 15 gold per TP).

## 2. Stages and the service screen (story 019)
- Stage = `waves_per_stage` (5): waves 1–4 normal, wave 5 boss. Each stage picks the next theme and a new
  random map. Runs are endless until the wall falls. Monster growth keeps counting total waves.
- After the boss: **service screen** with two tabs — Armory (sub-weapons: equip, level up) and Heroes
  (deploy, level up, skill up). Then the next stage.
- HUD **wave progress bar**: "스테이지 S · 웨이브 W/5" and the share of this wave's monsters already killed.

## 3. Sub-weapons (story 020)
- Start with 2 wall slots; +1 per cleared stage up to `max_sub_slots` (6). Reset each run.
- Each sub-weapon has levels (damage, fire rate, special) bought on the service screen with TP; cap Lv10,
  then endless ranks like §1.

## 4. Free monster movement (story 021)
- No fixed paths. Monsters head for the wall with a steering wander (random lateral drift), avoid solid
  terrain, keep their type traits (zigzag, stop-and-shoot archers, summoners). Area terrain still acts on them.

## 5. Living terrain (story 022)
- During a wave, terrain features appear at random free spots every `terrain_spawn_interval` (8 s) and old
  ones expire after `terrain_lifetime` (20 s). Both blink for 1.5 s first. Never on the wall, cannon or a monster.

## 6. Stuck balls and release (story 023)
- Observed: balls stop at a boulder's edge. Keep it as a feature: a ball that stalls against a boulder becomes
  **lodged** (stays, harmless). When a boulder holds `lodge_release_min` (3) or more, it glows; tapping it
  fires every lodged ball outward at full speed with their element. Lodged balls never block new shots.

## 7. Heroes (story 024)
- Hired forever in the armory with gold (3 heroes first: knight melee, ranger ranged, mage area).
- Deploy slots: 1, +1 every 3 stages (max 3). Heroes roam the field, pick the nearest monster, fight on their own,
  get knocked out at 0 HP and come back after `hero_revive_time` (10 s).
- Level and one skill per hero bought on the service screen with TP; reset each run.

## 8. Flow polish (story 025)
- First-run 3-step guide (pull, elements, skills), pause button (resume / quit), game-over result screen
  (stage, waves, kills, gold earned, best).

## 9. Feel (story 026)
- pixelfx hit and kill effects per element, a short music loop per theme (generated like the SFX), mute covers both.

## Build order
018 → 019 → 020 → 021 → 022 → 023 → 024 → 025 → 026 (foundations before heroes; feel last).
