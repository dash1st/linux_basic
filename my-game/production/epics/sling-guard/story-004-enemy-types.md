# Story 004: 몬스터 6종 + 보스

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 3 — 몬스터 6종 + 보스 (2026-12-01 플레이 후 3종에서 확장)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Challenge, Look):*

- [ ] 기본(슬라임): 보통 속도, 한 방에 처치
- [ ] 빠른(고블린): 기본보다 빠르고, 한 방에 처치
- [ ] 방패(방패병): 정면(아래쪽)에서 온 포탄은 막고 튕겨 내며, 옆이나 벽에 튕긴 포탄으로 맞혀야 처치된다
- [ ] 단단한(골렘): 느리고 체력 3, 맞을 때마다 깜빡이며 남은 체력이 보인다
- [ ] 분열(큰 슬라임): 처치되면 작은 슬라임 2마리로 나뉜다
- [ ] 지그재그(박쥐): 좌우로 흔들리며 내려온다
- [ ] 보스: 5웨이브마다 등장, 크고 체력이 많으며 체력 바가 보이고, 성벽에 닿으면 큰 피해
- [ ] 모든 종류는 픽셀 아트 모양과 색으로 한눈에 구별된다 (이모지나 단순 원 금지)
- [ ] 종류별 등장 웨이브, 속도, 체력, 성벽 피해량은 설정 리소스의 적 데이터에서 읽는다

---

## Implementation Notes

- 적 종류는 데이터 리소스(`EnemyData`) + 공통 `enemy.gd`로 표현하고, 방패 판정만 종류별 로직으로.
- 방패 판정: 포탄 진행 방향과 적의 정면 방향 사이 각도로 결정 (각도 임계값은 설정값).

---

## Out of Scope

- Story 005: 업그레이드로 인한 포탄 변화
- Story 007: 처치 연출과 소리

---

## Files

- `src/enemies/enemy.gd`, `src/enemies/enemy_data.gd`
- `assets/data/enemies/slime.tres`, `assets/data/enemies/goblin.tres`, `assets/data/enemies/shield.tres`
- `src/waves/wave_plan.gd`
- `tests/unit/enemies/enemy_shield_test.gd` (waived at qa.level minimal)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: retained screenshot showing all three enemy types in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-003-lane-waves.md`
- Unlocks: None
