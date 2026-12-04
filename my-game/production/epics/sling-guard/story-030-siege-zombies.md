# Story 030: 적 강화와 공성 좀비 9종

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v4.md` §4
**Requirement**: Brief MVP feature v4 — 적 강화와 공성 좀비 9종

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v4.md` §4:*

- [ ] 모든 적 체력·공격 ×1.25 (enemy_hp_multiplier, enemy_damage_multiplier)
- [ ] 원거리 적은 사거리 안의 가장 가까운 영웅을 먼저, 없으면 벽을 노린다
- [ ] 좀비·투석·독침·자폭·방패·파성추·발리스타 공성차·분열 거구·강화 주술사가 설계 특성대로 나온다
- [ ] 새 적마다 픽셀 스프라이트 2프레임, 등장 웨이브와 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-030-siege-zombies/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-029-shop-items.md

## Files

[code root: src/]
- `src/enemies/enemy.gd` — HP/damage multipliers, EnemyShot firing (hero in range, else wall), blast, last-stretch charge, shield aura + barrier
- `src/enemies/enemy_shot.gd` (new) — direct / lobbed area / piercing shots, wall hit + poison, hero helpers
- `src/enemies/enemy_data.gd` — new fields (shot_range, shot_hero_damage, shot_texture, shot_area_radius, shot_pierce(_width), poison_reload_*, charge_after_progress, explode_*, shield_aura_*)
- `src/config/game_config.gd`, `assets/data/game_config.tres` — enemy_hp_multiplier, enemy_damage_multiplier, enemy_lob_height; 9 types in enemy_types
- `src/cannon/cannon.gd` — poison_reload(), group "cannon"; `src/wall/wall.gd` — group "wall"; `src/audio/sfx.gd` — group "sfx"
- `src/fx/heal_pulse.gd` — optional ring colours
- `assets/data/enemies/zombie*.tres` (9 new), `skeleton_archer.tres` (shot_range, shot_hero_damage)
- `tools/sprites/make_sprites.py` → `assets/sprites/zombie_*.png`, `zombie_rock.png`, `poison_glob.png`, `siege_bolt.png`
