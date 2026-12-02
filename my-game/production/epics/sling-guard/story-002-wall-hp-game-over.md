# Story 002: 성벽 체력, 게임오버, 재시작

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 4 — 성벽 체력과 게임오버, 재시작

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Goal & fail state, Challenge):*

- [ ] 대포 위쪽에 성벽 선이 있고, 성벽 체력이 화면에 보인다 (시작 체력은 설정값)
- [ ] 적이 성벽에 닿으면 그 적은 사라지고 성벽 체력이 적의 피해량만큼 준다
- [ ] 성벽 체력이 0이 되면 게임이 멈추고 게임오버 화면이 뜬다 (버틴 웨이브 수 표시)
- [ ] 게임오버 화면에서 탭 한 번으로 바로 다시 시작되고, 체력·적·포탄이 모두 초기 상태로 돌아간다
- [ ] 게임오버 중에는 발사 입력이 무시된다
- [ ] 체력과 피해량은 설정 리소스에서 읽는다

---

## Implementation Notes

- 성벽 체력 변화는 시그널(`health_changed`, `wall_destroyed`)로 알리고 UI는 구독만 한다.
- 재시작은 씬 리로드 또는 명시적 reset — 상태가 남지 않는 쪽을 택한다.

---

## Out of Scope

- Story 006: 점수와 최고 기록 저장
- Story 007: 피격 연출

---

## Files

- `src/wall/wall.tscn`, `src/wall/wall.gd`
- `src/ui/game_over.tscn`, `src/ui/game_over.gd`
- `src/game/main.gd`
- `assets/data/game_config.tres`
- `tests/unit/wall/wall_health_test.gd` (waived at qa.level minimal)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: retained screenshot of the game-over screen in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-001-pull-and-shoot.md`
- Unlocks: `production/epics/sling-guard/story-005-upgrade-cards.md`, `production/epics/sling-guard/story-006-score-high-score.md`
