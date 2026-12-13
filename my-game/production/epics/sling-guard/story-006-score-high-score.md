# Story 006: 점수와 최고 기록

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 6 — 점수, 최고 기록

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Goal & fail state):*

- [ ] 적을 처치하면 점수가 오르고, 한 발로 여러 마리를 맞히면 보너스가 붙는다 (점수·보너스는 설정값)
- [ ] 화면 위쪽 HUD에 점수, 웨이브, 성벽 체력이 보인다
- [ ] 게임오버 화면에 이번 점수, 버틴 웨이브, 최고 기록이 보이고, 새 기록이면 표시된다
- [ ] 최고 기록은 `user://`에 저장되어 웹에서도 새로고침 후 남아 있다
- [ ] 저장 파일이 없거나 깨져 있어도 0으로 시작하고 오류로 멈추지 않는다

---

## Implementation Notes

- 웹 빌드에서 `user://`는 브라우저 저장소(IndexedDB)로 매핑됨 — 4.7 동작은 `docs/engine-reference/godot/` 확인.
- 점수 로직은 HUD와 분리 (시그널로 연결).

---

## Out of Scope

- 온라인 랭킹, 계정 (brief Out of scope)

---

## Files

- `src/game/score.gd`, `src/game/save_data.gd`
- `src/ui/hud.tscn`, `src/ui/hud.gd`, `src/ui/game_over.gd`
- `assets/data/game_config.tres`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: retained screenshots of the HUD and the game-over screen in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-002-wall-hp-game-over.md`
- Unlocks: None
