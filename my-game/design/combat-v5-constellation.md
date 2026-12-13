# Combat v5: main weapons and the constellation tree

> Status: approved 2026-12-06; stories 1–7 built (v4.0.0), story 8 checked with a headless bot only. Replaces the in-run cannon tech tree of
> `design/combat-v2.md` §4 (and its endless ranks, `combat-v3.md` §1).

## In the user's words (2026-12-06)

> "메인 테크 트리가 현재 너무 짧게 되어 있는데. 메인 무기가 꼭 대포가 아니여도 될거 같아. 그리고 메인 을
> 선택하고 그게 패스오브 엑자일 의 스킬트리의 구조처럼 아주 여러 갈래로 어떠한 스킬 트리를 하느냐에 따라 게임
> 운영방식이 달라지게. 이건 꼭 메인 무기 뿐만이 아니라 서브 무기 까지도 서로 연관이 될수 있는 걸로 많은
> 사람들이 자기들의 메인과 서브의 스킬 트리를 서로 자랑 할만하게 여러가지 스킬트리가 다 장단점 이 있드록
> 만들어줘."

**Decisions (user, 2026-12-06):** the main weapon is picked at run start (cannon free, the others
unlocked with gold in the armory); the tree resets every run (bought with in-run TP); first version is
4 weapons and about 100 nodes; bragging = the tree on the result screen plus a build code.

## 1. Main weapons

All four use the same input (pull to aim, hold to auto-fire, full ring + release = charged shot,
`combat-v4.md` §6). Each has its own base stats in `assets/data/mains/<id>.tres` (MainWeaponData).

| Main | Shot | Strong at | Weak at | Charged shot | Unlock |
|---|---|---|---|---|---|
| 대포 cannon | ball, bounces off side walls (3) | crowds via bounce angles | plain single-target damage | big ball, ×3 damage | free |
| 쇠뇌 crossbow | fast bolt, pierces 2, no bounce, cooldown 0.3 s | lines of enemies, steady DPS | low damage per bolt (55 %) | fan of 5 bolts | 300 gold |
| 박격포 mortar | shell lands at the aim point (range = pull), explodes r 70 | packs, shields (falls from above) | slow (cooldown 0.9 s), close enemies (min range 220) | 3 shells in a triangle | 400 gold |
| 마력 수정 crystal | beam while held, damage per tick, heat bar | bosses, single target | overheats after 3 s (2 s lock), no bounce or pierce | 1 s wide beam that pierces all | 500 gold |

- The mortar ignores shields and wall bounce; the crystal has no cooldown, it uses heat instead
  (auto-fire = beam on; release = beam off; heat cools when off).
- The run-start pick sits on the armory screen above the start button (4 cards, locked ones show the price).
- Cards between waves stay; cards that only make sense for one weapon (ricochet for the cannon) are
  offered only with it.

## 2. The constellation

One shared graph of about 100 nodes on a round map, bought with TP during the run (one TP each,
keystones 2). A node can be bought when it touches an owned node. Each main has its own start node
on the rim, so its own corner is cheap and the far side costs a long path.

```
                     [냉기 Frost]
        [쇠뇌 start]               [박격포 start]
   [발리스타]      [물리 Physical]          [화염방사기]
 [영웅 Heroes]      ( centre: 공통 )        [화염 Fire]
   [석궁]          [성벽 Wall]              [테슬라]
        [대포 start]               [수정 start]
                     [전격 Shock]
```

- **Regions (10):** 4 elements (fire, frost, shock, physical), 4 sub-weapons (flamethrower, frost
  crossbow, tesla, ballista), heroes and wall. The centre is a ring of general nodes that links them.
- **Node kinds**
  - small (about 70): one stat, e.g. main damage +6 %, reload −4 %, sub-weapon damage +8 %,
    wall HP +5 %, hero damage +6 %, element chance +5 %.
  - notable (about 22, bigger icon): a named effect, e.g. 잿불 탄두 "hits burn; burning enemies take
    +20 % main damage", 영구 동토 "frozen enemies shatter for 30 % of their max HP on a kill".
  - keystone (8, outer ring, cost 2): changes a rule and has a real cost (§3).
- **Elements:** the old rule "one element branch per run" is gone. The element is the region you
  enter first; a second element region is reachable but far, so most builds have one or two.
  The main's element is the first element notable bought (physical by default).
- **Sub-weapon links (the bragging part):** notables that join a main and a sub-weapon, placed between
  the two regions so a build has to walk through both:
  - 불꽃 통과 (cannon/crossbow + flamethrower): a shot that passes through the flamethrower's flames
    becomes a fire shot for the rest of its flight.
  - 피뢰침 (any main + tesla): enemies hit by a charged shot draw a tesla arc each second for 3 s.
  - 표적 지정 (crossbow + ballista): ballista bolts mark the target; main hits on a marked target ×2.
  - 서리 포격 (mortar + frost crossbow): mortar blasts leave ice that slows; frost bolts shatter it.
  - 집속 렌즈 (crystal + ballista): the beam passing a ballista bolt splits into 3 beams.
  - 지휘 사격 (any + heroes): heroes attack the enemy your last shot hit, +25 % hero damage on it.
- **TP income:** 2 per wave, 3 per boss wave (was 1 and 2), so a 10-stage run buys about 100 TP:
  enough for half the tree, never all of it. The TP-to-gold exchange stays. Endless ranks go away.

## 3. Keystones (each has a clear cost)

| Keystone | Gain | Cost |
|---|---|---|
| 유리 대포 Glass Cannon | main damage +60 % | wall max HP −40 % |
| 단 한 발 One Shot | main damage ×3 | only one of your shots can be on the field |
| 끝없는 반사 Endless Echo | unlimited bounces/pierce | −10 % damage per bounce or pierce |
| 지휘관 Commander | sub-weapon attack speed +50 %, +1 sub slot | main damage −30 % |
| 장인 Artisan | charge time halved, charged shot ×5 | no auto-fire |
| 원소 융합 Fusion | your shots carry every element you own | weakness bonus ×2 → ×1.5 |
| 영웅의 깃발 Banner | hero damage and HP +50 % | main cooldown +30 % |
| 철벽 Bulwark Heart | wall regenerates 2 %/s, thorns 20 % | gold from kills −50 % |

## 4. Bragging

- **Result screen:** a small map of the tree with the owned path lit, the main's icon and the
  keystones by name, plus stage reached and score.
- **Build code:** a short text code (main id + owned node bits, base32, about 20 characters),
  copy button on the result screen. The armory has "빌드 보기": paste a code to see that tree
  (view only, it does not change your run).

## 5. Tree screen

Replaces the TECH screen (and the service screen's tech tab): a pannable and zoomable map,
pinch or two-finger drag on phones, mouse wheel on desktop. Tap a node to see its text; tap
"찍기" to buy. Buyable nodes glow; the path from the start is drawn lit. Fits 720x1280 portrait.

## 6. Balance target

- Every main clears stage 3 with only its corner of the tree; no single keystone is in more than
  half of the simulated "best" builds (`tools/balance/sim.py` gets main weapons and the tree).
- Each keystone must have at least one build where taking it is clearly right and one where it hurts.

## 7. Stories (epic `production/epics/combat-v5/`)

1. MainWeaponData and the cannon as data; run-start pick on the armory; unlock prices (Logic + UI)
2. Crossbow and mortar (Feature)
3. Crystal beam and heat (Feature)
4. Constellation data (about 100 nodes, generator script), rules (adjacency, cost, reset), RunStats from
   owned nodes; old tech tree removed (Logic)
5. Tree screen: pan, zoom, buy (UI)
6. Notables, sub-weapon links and keystones (Feature)
7. Result-screen tree, build code, armory "빌드 보기" (UI)
8. Balance pass with sim.py (Config)

## As built (2026-12-06)

- 98 stars from `tools/data/make_constellation.py` → `assets/data/constellation.tres` (`ConstellationData`,
  `ConstellationNodeData`): centre ring 10, 10 regions × 7, keystones 8, links 6, starts 4. Node order = build-code bit order.
- Rules `src/tech/constellation.gd`; stats `RunStats.rebuild(Constellation)`; screen `src/ui/constellation_screen.gd` +
  `constellation_map.gd` (also on the result screen and in the armory's 빌드 보기).
- Build code: 1 main digit + 20 Crockford base32 characters (98 bits), dashes every 5.
- Simplified from §2/§3: 집속 렌즈 splits each beam tick to the 2 nearest enemies (no bolt crossing);
  서리 포격 slows on the blast and frost-crossbow hits on slowed enemies ×1.5 (no ice patch);
  철벽 thorns = a wall hit deals 2 × main damage to enemies within 220 px of the wall.
- `tools/balance/sim.py` not updated; balance was checked with a headless bot (`devlog 2026-12-06`).

## Open

- Save format: the old tech tree had no save (in-run only); the main pick and unlocks are new
  MetaProgress fields, so older saves load with the cannon only.
