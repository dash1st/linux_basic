# Story 016: 골드와 무기고 (영구 성장·해금·스킬 선택)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §7
**Requirement**: Brief MVP feature v2 — 골드와 무기고 (영구 성장·해금·스킬 선택)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §7:*

- [ ] 처치 시 골드 획득(종류별, 보스 50), HUD 표시, 게임오버 후에도 저장(user://)
- [ ] 타이틀/출전 준비 화면 '무기고': 영구 강화(시작 성벽·시작 TP·기본 화력·골드 획득, 상한)와 해금(테슬라·발리스타·눈보라·낙뢰·처형·황금손)
- [ ] 출전 전 해금된 액티브 중 2개 선택
- [ ] 게임오버 화면에 이번 판 골드, 그 뒤 무기고로
- [ ] 저장 파일이 없거나 깨져도 0부터 시작, 오류 없음

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/meta/meta_progress.gd`
- `src/ui/armory_screen.gd`
- `src/game/save_data.gd`
- `assets/data/armory/*.tres`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: retained screenshots of each screen touched in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-015-active-skills.md`
- Unlocks: None
