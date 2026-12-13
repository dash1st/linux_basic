# Story 028: 영웅 액티브 스킬 직접 사용

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v4.md` §2
**Requirement**: Brief MVP feature v4 — 영웅 액티브 스킬 직접 사용

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v4.md` §2:*

- [ ] 스킬이 시간마다 자동으로 나가지 않는다
- [ ] HUD에 출전 영웅마다 버튼(초상화·에너지 바·쿨다운)이 있다
- [ ] 버튼 탭 → 조준 상태(필드 색조·안내) → 필드 탭 위치로 영웅이 돌진해 스킬 시전
- [ ] 조준 중에는 대포 조준이 막히고, 버튼을 다시 누르면 취소
- [ ] 죽은 영웅 버튼은 회색, 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-028-hero-skill-control/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-027-hero-energy.md

## Files

[code root: src/]

- src/heroes/hero.gd
- src/ui/hud.gd
- src/game/main.gd
- src/config/game_config.gd
