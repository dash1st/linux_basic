# Story 017: 한글 UI(갈무리) + 밸런스

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §8–9
**Requirement**: Brief MVP feature v2 — 한글 UI(갈무리) + 밸런스

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §8–9:*

- [ ] 갈무리 폰트(OFL)를 assets/fonts/에 라이선스와 함께 넣고 THIRD_PARTY_NOTICES.md에 고지
- [ ] 모든 UI 텍스트를 한글로 (웹에서 깨지지 않음)
- [ ] tools/balance/sim.py가 웨이브별 몬스터 HP 대비 대포·서브 무기 기대 DPS를 출력
- [ ] 업그레이드 없이 6–8웨이브 전후 패배, 상성 맞춘 빌드로 보스는 약점 3–6발 수준이 되도록 수치 조정
- [ ] 조정 결과를 combat-v2 §9에 기록

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `assets/fonts/*`
- `src/ui/*`
- `tools/balance/sim.py`
- `assets/data/*`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**: smoke check pass; retained screenshots of the Korean UI in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-016-gold-armory.md`
- Unlocks: None
