# Story 013: 서브 무기 2칸 4종 + 카드 개편(상한)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §5
**Requirement**: Brief MVP feature v2 — 서브 무기 2칸 4종 + 카드 개편(상한)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §5:*

- [ ] 성벽 좌우 2칸에 서브 무기를 장착, 사거리 안 가장 가까운 몬스터를 자동 조준·발사
- [ ] 화염방사기(FIRE 원뿔, 화상), 서리 석궁(FROST, 둔화), 테슬라 코일(SHOCK, 연쇄), 발리스타(PHYSICAL, 관통)
- [ ] 카드로 새 서브 무기 장착(빈 칸이 있을 때만) 또는 보유 무기 강화(Lv5 상한)
- [ ] 모든 카드에 최대 레벨이 있고 최대가 되면 풀에서 빠진다
- [ ] 수리 카드는 성벽이 깎였을 때만 나온다
- [ ] 서브 무기 픽셀 아트와 발사 연출, 카드에 현재/다음 레벨 표시
- [ ] 수치(피해·발사 간격·사거리·부가효과)는 데이터

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/weapons/sub_weapon.gd`
- `src/weapons/sub_weapon_data.gd`
- `assets/data/sub_weapons/*.tres`
- `src/upgrades/*`
- `src/ui/upgrade_picker.gd`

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

- Depends on: `production/epics/sling-guard/story-012-cannon-tech-tree.md`
- Unlocks: None
