# Story 015: 액티브 스킬 4종, 버튼 2개

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §6
**Requirement**: Brief MVP feature v2 — 액티브 스킬 4종, 버튼 2개

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §6:*

- [ ] 화면 아래 버튼 2개, 원형 쿨다운 표시
- [ ] 유성 낙하(버튼 → 필드 탭, 범위 FIRE 5배), 성벽 방벽(5초 무피해), 눈보라(전체 둔화+FROST), 낙뢰(HP 높은 5마리 4배 SHOCK)
- [ ] 스킬 버튼·조준 탭이 대포 발사로 새지 않는다
- [ ] 쿨다운·위력은 데이터, 쿨다운 감소 패시브가 반영된다
- [ ] 각 스킬 연출(pixelfx 이펙트 활용 가능)

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/skills/active_skill.gd`
- `src/skills/active_skill_data.gd`
- `assets/data/actives/*.tres`
- `src/ui/skill_bar.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: tests waived at `qa.level: minimal` (advisory). Player-observable: launch and retain screenshots in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-014-passives.md`
- Unlocks: None
