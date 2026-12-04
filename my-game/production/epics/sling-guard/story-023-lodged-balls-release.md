# Story 023: 바위에 박힌 포탄과 탭 해제

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §6
**Requirement**: Brief MVP feature v3 — 바위에 박힌 포탄과 탭 해제

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §6:*

- [x] 바위 가장자리에서 멈춘 포탄은 박힌 상태가 되어 그 자리에 남는다(피해 없음, 새 발사를 막지 않음)
- [x] 바위 하나에 lodge_release_min(3)개 이상 박히면 바위가 빛난다
- [x] 빛나는 바위를 탭하면 박힌 포탄이 모두 바깥으로 최고 속도로 날아가며 원래 속성을 유지한다
- [x] 바위 탭은 조준(당기기)과 헷갈리지 않는다
- [x] 포탄이 바위 안에서 끝없이 튕기는 버그가 없다

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-023-lodged-balls-release/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-022-*.md

## Files

[code root: src/]

- `src/projectile/cannonball.gd` — lodged state (lodge / release_from_lodge), boulder stall detection (note_boulder_contact), is_last_bounce
- `src/game/main.gd` — inbound-only boulder contacts, _lodge_ball (moved to LodgedBalls node, out of hit tests), glowing-boulder tap = release (tap, not drag), lodged balls dropped on terrain expiry / stage change
- `src/stage/terrain.gd` — lodged_count
- `src/stage/terrain_view.gd` — pulsing glow at lodge_release_min
- `src/config/game_config.gd` — lodge_* values
- Evidence: `production/qa/evidence/story-023-lodged-balls-release/lodged_glow.png`, `released.png`
