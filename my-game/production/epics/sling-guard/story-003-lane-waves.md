# Story 003: 여러 갈래로 내려오는 적 웨이브

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 2 — 여러 갈래로 내려오는 적 웨이브

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (First minute, Challenge, Core loop):*

- [ ] 적은 화면 위쪽의 여러 갈래(레인, 개수는 설정값) 중 하나에서 나와 성벽 쪽으로 내려온다
- [ ] 웨이브 1은 슬라임 1마리, 웨이브 2는 3마리가 두 갈래로 나온다 (First minute)
- [ ] 웨이브의 적을 모두 처치하거나 성벽에 닿게 하면 웨이브가 끝나고, 잠깐 쉰 뒤 다음 웨이브가 시작된다
- [ ] 웨이브가 오를수록 적 수와 이동 속도가 늘어난다 (증가 공식은 설정값)
- [ ] 현재 웨이브 번호가 화면에 보인다
- [ ] 같은 시드(설정값, 0이 아니면 고정)로 시작하면 같은 웨이브 구성이 나온다
- [ ] 웨이브 구성과 증가량은 설정 리소스에서 읽는다

---

## Implementation Notes

- 웨이브 생성기는 순수 로직(웨이브 번호 → 스폰 목록)으로 분리해 테스트 가능하게 한다.
- 무작위는 시드가 있는 `RandomNumberGenerator` 하나로만.

---

## Out of Scope

- Story 004: 빠른 적, 방패 적
- Story 005: 웨이브 사이 업그레이드 카드

---

## Files

- `src/waves/wave_spawner.gd`, `src/waves/wave_plan.gd`
- `src/game/main.gd`, `src/ui/hud.tscn`, `src/ui/hud.gd`
- `assets/data/game_config.tres`
- `tests/unit/waves/wave_plan_test.gd` (waived at qa.level minimal)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: retained screenshot of a multi-lane wave in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-001-pull-and-shoot.md`
- Unlocks: `production/epics/sling-guard/story-004-enemy-types.md`, `production/epics/sling-guard/story-005-upgrade-cards.md`
