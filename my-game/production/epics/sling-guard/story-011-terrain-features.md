# Story 011: 지형 요소 7종과 상호작용

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §3
**Requirement**: Brief MVP feature v2 — 지형 요소 7종과 상호작용

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §3:*

- [ ] 바위: 단단함, 포탄이 튕김(반사 횟수에 포함)
- [ ] 나무/선인장: 포탄을 막음, HP가 있어 부서짐
- [ ] 물/늪: 그 안의 몬스터 30% 둔화, 물 속 몬스터에 SHOCK가 맞으면 같은 물의 모든 몬스터에 연쇄
- [ ] 얼음판: 몬스터 25% 가속, FROST 둔화/빙결 2배 지속
- [ ] 용암: 지나가는 몬스터에 초당 FIRE 피해(화염 몬스터 면역)
- [ ] 폭발 통: 포탄에 맞으면 범위 FIRE 폭발 후 사라짐
- [ ] 수정(화염/냉기/전격): 통과한 포탄은 그 발 동안 수정 속성으로 바뀜(포탄 색 변화)
- [ ] 지형은 스테이지마다 테마 가중치로 4–9개 랜덤 배치, 단단한 지형은 길 위에 놓이지 않음, 모든 수치는 데이터

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/stage/terrain.gd`
- `src/stage/terrain_data.gd`
- `assets/data/terrain/*.tres`
- `src/projectile/cannonball.gd`
- `src/game/main.gd`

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

- Depends on: `production/epics/sling-guard/story-010-random-map-themes.md`
- Unlocks: None
