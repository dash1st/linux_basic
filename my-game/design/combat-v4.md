# Sling Guard — v4: hero energy, shop items, siege zombies

Builds on `design/combat-v3.md`. Every number is a starting value and lives in data, never in code.

## In the user's words (2026-12-04)

> "영웅은 해금이 아니고 디폴트로 풀어 있고 무기고 화면에서 언제든지 고용 될수 있게 해줘. 그리고 핵폭탄 같은 아이템이
> 있으면 좋겠다고 하네 화면을 싹쓸이 하는거고. 1000 골드로 상점에서 사는거지. … 전체를 얼려 버리는 블리자드. 그리고
> 파이어월.. 등등 여러개 … 적도 좀더 강력해져야되. 적들도 공성 병기 발리스타 같은걸 가져오고. 원격무기랑 그외 여러가지
> 특성을 가지는 좀비를 더 넣고 더 강력하게 만들어줘"
> Hiring: "한번 고용하면 영웅의 에너지가 죽을때까지는 계속 출전하는거고 영웅이 죽게되면 다시 고용해야해. 영웅 역시 액티브
> 스킬이 있고 우리가 조정할수 있어야 해"

Choices: items used from an in-battle item bar (max 3 of each); existing enemies +25 %, plus 8 new zombies.

## 1. Hero energy and hiring (story 027)
- All heroes are visible in the armory from the start; there is no unlock. A hero not alive is **hired** for gold
  (knight 200, ranger 250, mage 300), any time on the armory screen.
- A hired hero's **energy** (HP) is saved and carries over between stages and runs. It deploys every run while alive.
- At 0 energy the hero **dies**: it leaves the field for the rest of the run, is no longer hired, and must be hired
  again (back at full energy). No timed revive.
- Clearing a stage heals deployed living heroes by `hero_stage_heal` (25 % of max).
- Armory hero card: portrait, energy bar, "고용 200" or "출전 중 · 에너지 72/90".
- Enemies can now hurt heroes: ranged zombies target the nearest hero in range before the wall (§4).
- Old saves: a hero bought under v3 counts as hired at full energy.

## 2. Hero active skill under control (story 028)
- The hero skill no longer fires on a timer. HUD shows a **hero button** per deployed hero (portrait, energy bar,
  cooldown sweep `skill_interval`).
- Tap the button → the skill is armed (field tinted, hint "스킬 위치를 탭"). Next tap on the field: the hero dashes
  there (`hero_dash_speed`) and casts its skill at that point. Tapping the button again cancels. Aiming cannon is
  blocked while armed. A dead hero's button is grey.

## 3. Shop items (story 029)
- New armory tab **상점**. One-shot items bought with gold, saved, max `item_max_stack` (3) of each.
- HUD **item bar** above the cannon shows owned items with counts; tap to use at once. Not usable while paused.

| Item | Gold | Effect |
|---|---|---|
| 핵폭탄 | 700 | Kills every non-boss enemy on screen; bosses lose 30 % max HP. White flash + shake. |
| 블리자드 | 420 | Freezes every enemy for 5 s (they take +25 % damage while frozen). |
| 파이어월 | 350 | Fire line across the field at 60 % height for 8 s; enemies crossing burn 25 % of their max HP per s (boss 3 %). |
| 낙뢰 폭풍 | 490 | 12 strikes over 3 s on random enemies, each 40 % max HP (boss 4 %), lightning element. |
| 시간 감속 | 280 | Enemies and their shots move at 40 % speed for 10 s. |
| 수리 키트 | 210 | Wall regains 50 % of max HP. |
| 지뢰밭 | 250 | 6 mines at random spots in the lower half; each explodes on touch, radius 90, 60 % max HP (boss 6 %). |
| 포격 폭주 | 320 | 10 s: cannon cooldown ×0.25 and balls pierce. |

Prices cut about 30 % on 2026-12-05 (user: gold felt short). Kill gold is also doubled by `GameConfig.kill_gold_scale` = 2.0; hire prices unchanged.

## 4. Stronger enemies and siege zombies (story 030)
- Global `enemy_hp_multiplier` 1.25 and `enemy_damage_multiplier` 1.25 on every enemy (bosses too).
- Ranged enemies pick the nearest hero within their range, else the wall.
- New zombies (all with their own sprite, first wave in brackets):

| Zombie | Trait |
|---|---|
| 좀비 (6) | basic, slow, tanky melee |
| 투석 좀비 (8) | stops at 45 % of the field, lobs a rock (area 60) at wall or hero |
| 독침 좀비 (11) | ranged; a hit on the wall slows the cannon reload ×1.5 for 3 s |
| 자폭 좀비 (9) | fast; explodes on the wall (heavy damage) or on death (hurts heroes in 80) |
| 방패 좀비 (12) | front shield blocks direct hits, needs a bank shot (existing shield rule) |
| 파성추 (14) | armoured ram, charges the last stretch, heavy wall damage, resists physical |
| 발리스타 공성차 (16) | slow, very tanky, stops at 30 % of the field, fires a piercing bolt (big wall damage, hits heroes on its line) |
| 분열 거구 (18) | huge HP, splits into 3 zombies on death |
| 강화 주술사 (20) | stays back; every 6 s gives allies in 160 a shield of 30 % max HP |

## 5. Service-screen shop and hiring, more heroes (2026-12-04 follow-up)
> "각 스테이지가 끝날때 마다 스테이지 정비 시간때 상점과 영웅 고용이 되어야되. … 마법사가 공격을 안하는거 같이
> 보였는데? … 영웅도 종류가 좀더 많이 나와야 할거 같아."
- Service screen tabs 무기고 / 영웅 / 상점, gold shown next to TP. Hero rows: hire for gold when not alive,
  level/skill for TP when hired. 상점 tab sells the §3 items. Gold paid from this run's gold first, then the bank.
  A hero hired there joins at full energy and takes a free slot of the next stage.
- Armory (start) screen: pages 무기고 / 영웅 / 상점; hero cards moved off the unlock line to the 영웅 page.
- The mage did attack (area, fire) but showed no projectile and fired every 1.4 s: now a red fireball bolt and
  1.1 s. Ranged bolts take the element's colour; `hero_streak_time` 0.22.
- New heroes (hire gold): 도적 250 (fast melee, shock; skill one target big hit), 서리 궁수 300 (ranged frost;
  skill wide slow), 뇌전 술사 350 (area shock; skill 5-target lightning), 성직자 400 (ranged physical; skill
  heals heroes in radius 30 % of max and the wall 8 %).

## 6. Hold to auto-fire, release a charged shot (2026-12-05, v3.2.0)

> User: "매번 손을 당겼따가 떼따 이 과정을 매번 하는게 손가락이 아프다는 피드백 … 반자동이나 편하게 … 손맛이 있게"

- **Quick pull and release** still fires one shot, as before.
- **Hold:** once a valid aim (pull >= `min_pull_distance`) has been held `hold_fire_delay` (0.35 s),
  the cannon fires on its own at every cooldown in the current aim. The hold cooldown is
  `hold_fire_cooldown_scale` (1.2) times the normal one. Sliding the finger only re-aims.
- **Charge:** while a valid aim is held, a ring around the cannon fills over `charge_time` (1.5 s),
  auto-fire included. When full it flashes and plays a ping (`charge_full`).
  Releasing on a full ring fires one charged ball whatever the cooldown (not while frozen):
  full speed, damage x`charge_damage_scale` (3), radius x`charge_radius_scale` (1.6),
  a heavy shot sound and a shake. Releasing early fires a normal shot when the cooldown allows.
  The ring empties on release or when the pull drops under the minimum.
- **Feel:** the barrel kicks back on every shot (`cannon_recoil_pixels`, 0.12 s).
- Later, if wanted: a perfect-release window when the ring fills.

## Build order
027 → 028 → 029 → 030 → §5.
