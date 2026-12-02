# Story 001: 당겨서 쏘기와 벽 반사

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: In Progress
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:2026-12-01

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 1 — 당겨서 쏘기 (조준선, 힘 조절, 벽 반사)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Controls, Hooks, First minute, Build order step 1):*

- [ ] 세로 화면 아래쪽 가운데에 대포가 있고, 프로젝트의 메인 씬으로 실행된다
- [ ] 화면 아무 곳이나 터치(또는 마우스 클릭)하고 끌면, 끈 방향의 반대쪽으로 조준선이 보인다
- [ ] 놓으면 포탄이 조준선 방향으로 발사되고, 당긴 거리가 길수록 빠르다 (최소/최대 힘은 설정값)
- [ ] 너무 짧게 당기고 놓으면 발사되지 않는다 (최소 당김 거리는 설정값)
- [ ] 포탄은 화면 좌우 벽에 맞으면 튕겨 나가고, 튕긴 횟수가 설정값을 넘거나 화면 위/아래로 나가면 사라진다
- [ ] 위쪽에서 천천히 내려오는 기본 슬라임 1마리가 있고, 포탄에 맞으면 사라진다 (포탄은 관통해 계속 날아가 여러 마리를 맞힐 수 있다)
- [ ] 연사 간격(쿨다운)이 있고, 쿨다운 중에는 조준은 되지만 발사되지 않는다
- [ ] 힘, 속도, 반사 횟수, 쿨다운 등 모든 수치는 코드가 아닌 설정 리소스(`assets/data/`)에서 읽는다

---

## Implementation Notes

- GDScript, 정적 타입 사용. 포탄 이동은 직접 계산(속도 벡터 + 벽 반사)이 단순하고 예측 가능함 — 물리 엔진은 필요할 때만.
- 입력은 `InputEventScreenTouch`/`InputEventScreenDrag`와 마우스를 같은 경로로 처리 (프로젝트 설정의 터치↔마우스 에뮬레이션 활용 가능 — 4.7 API는 `docs/engine-reference/godot/modules/input.md` 확인).
- 렌더러는 Compatibility(웹). 화면 비율은 세로(예: 720×1280) 기준, stretch 설정.

---

## Out of Scope

- Story 002: 성벽 체력, 게임오버, 재시작
- Story 003: 웨이브와 여러 갈래
- Story 007: 화면 흔들림, 효과음

---

## Files

- `src/config/game_config.gd`
- `assets/data/game_config.tres`
- `src/game/main.gd`
- `src/game/main.tscn`
- `src/cannon/cannon.gd`
- `src/cannon/cannon.tscn`
- `src/projectile/cannonball.gd`
- `src/projectile/cannonball.tscn`
- `src/enemies/enemy.gd`
- `src/enemies/enemy.tscn`
- `project.godot`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: launch and retain a screenshot in `production/qa/evidence/` per `.claude/docs/run-and-observe.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sling-guard/story-002-wall-hp-game-over.md`, `production/epics/sling-guard/story-003-lane-waves.md`
