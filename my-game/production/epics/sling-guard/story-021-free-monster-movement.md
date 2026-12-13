# Story 021: 몬스터 자유 이동(정해진 길 제거)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §4
**Requirement**: Brief MVP feature v3 — 몬스터 자유 이동(정해진 길 제거)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §4:*

- [x] 몬스터는 고정 경로 없이 성벽을 향해 오며 좌우로 무작위로 흔들린다
- [x] 단단한 지형(바위·나무·통)은 비켜 가고 서로 심하게 겹치지 않는다
- [x] 지그재그·멈춰 쏘는 궁수·소환 등 종류별 특징은 유지된다
- [x] 바닥 지형(물·늪·얼음·용암)은 여전히 몬스터에 작용한다
- [x] 넉백·둔화 등 기존 효과가 새 이동과 함께 동작한다

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-021-free-monster-movement/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-020-*.md

## Files

[code root: src/]

- `src/enemies/enemy.gd` — paths removed; steering wander, solid-terrain avoidance, separation, wall clamp, knockback up, archer stop line
- `src/enemies/enemy_data.gd` — stop_path_progress now a share of the field height
- `src/waves/wave_spawner.gd` — spawn_enemy(data, at); lane start + jitter; terrain passed to enemies
- `src/game/main.gd` — split/summon spawn around parent; trails no longer drawn (map_draw_trails)
- `src/config/game_config.gd` — Monster Movement group (monster_*), map_draw_trails
- Evidence: `production/qa/evidence/story-021-free-monster-movement/roam_200.png`, `roam_420.png`
