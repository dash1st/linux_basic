# Story 005: 웨이브 사이 업그레이드 카드 (3장 중 1장)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 5 — 웨이브 사이 업그레이드 카드 (3장 중 1장)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Core loop, Challenge):*

- [ ] 웨이브를 깨면 게임이 멈추고 업그레이드 카드 3장이 뜬다
- [ ] 카드 한 장을 탭하면 효과가 즉시 적용되고 다음 웨이브가 시작된다
- [ ] 카드 풀에 최소 5종이 있다 (예: 포탄 크기↑, 반사 횟수+1, 쿨다운↓, 동시 2발, 성벽 체력 회복)
- [ ] 한 번에 뜨는 3장은 서로 다르고, 시드가 같으면 같은 카드가 뜬다
- [ ] 효과는 누적되고, 재시작하면 모두 초기화된다
- [ ] 카드 이름, 설명, 효과 수치는 데이터 리소스에서 읽는다

---

## Implementation Notes

- 업그레이드는 `UpgradeData` 리소스(효과 종류 + 수치)로 정의하고, 대포/포탄/성벽은 현재 스탯을 한 곳(런 상태)에서 읽는다.
- 카드 고르기 화면은 터치 영역을 크게 (세로 화면에서 엄지로 누르기 쉬운 크기).

---

## Out of Scope

- 상점, 재화, 영구 업그레이드 (brief Out of scope)
- Story 007: 카드 선택 연출

---

## Files

- `src/upgrades/upgrade_data.gd`, `src/upgrades/upgrade_pool.gd`, `src/upgrades/run_stats.gd`
- `src/ui/upgrade_picker.tscn`, `src/ui/upgrade_picker.gd`
- `assets/data/upgrades/*.tres`
- `tests/unit/upgrades/upgrade_pool_test.gd` (waived at qa.level minimal)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: retained screenshot of the card picker in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-002-wall-hp-game-over.md`, `production/epics/sling-guard/story-003-lane-waves.md`
- Unlocks: None
