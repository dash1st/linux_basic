# Story 022: 웨이브 중 지형이 생기고 사라짐

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §5
**Requirement**: Brief MVP feature v3 — 웨이브 중 지형이 생기고 사라짐

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §5:*

- [x] 웨이브 중 terrain_spawn_interval마다 빈 자리에 지형이 생긴다
- [x] 지형은 terrain_lifetime 뒤 사라지고, 생길 때와 사라질 때 1.5초 깜빡인다
- [x] 성벽·대포·몬스터·다른 지형 위에는 생기지 않는다
- [x] 테마별 지형 가중치를 따른다
- [x] 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-022-living-terrain/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-021-*.md

## Files

[code root: src/]

- `src/stage/living_terrain.gd` (new) — LivingTerrain node: spawn every terrain_spawn_interval during waves, expire after terrain_lifetime, free-spot rules + monster check
- `src/stage/terrain.gd` — life_left, appear_left, is_blinking()
- `src/stage/terrain_field.gd` — theme_types/theme_weights helpers, clear_zone_top()
- `src/stage/terrain_view.gd` — blink alpha for appearing/expiring features
- `src/game/main.gd` — LivingTerrain wiring (wave_started on, wave_cleared off, frozen with the field)
- `src/config/game_config.gd` — terrain_spawn_interval, terrain_lifetime, terrain_blink_time/period/alpha, terrain_spawn_monster_margin
- Evidence: `production/qa/evidence/story-022-living-terrain/living_blink.png`, `living_settled.png`
