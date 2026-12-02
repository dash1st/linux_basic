# Story 009: 신규 몬스터 6종 + 보스 3종 순환

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §2
**Requirement**: Brief MVP feature v2 — 신규 몬스터 6종 + 보스 3종 순환

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §2:*

- [ ] 불꽃 임프(매우 빠름, 약 FROST, 저 FIRE)
- [ ] 얼음 정령(약 FIRE, 저 FROST, 성벽에 닿으면 대포 1초 빙결)
- [ ] 철갑 딱정벌레(느리고 단단함, 약 SHOCK, 저 PHYSICAL·FIRE)
- [ ] 유령(약 FIRE, 저 PHYSICAL, 주기적으로 투명 — 그동안 포탄이 통과하고 피해 없음, 반투명 표시)
- [ ] 주술사(약 PHYSICAL, 저 SHOCK, 주기적으로 주변 몬스터 회복 + 회복 연출)
- [ ] 해골 궁수(약 PHYSICAL, 저 FROST, 필드 중간에서 멈춰 성벽에 화살을 쏨 — 화살이 보이고 성벽 피해)
- [ ] 보스 3종 순환(오우거 약 FROST 저 FIRE / 리치 약 FIRE 저 FROST·PHYSICAL / 강철 거인 약 SHOCK 저 PHYSICAL), 5웨이브마다
- [ ] 모든 신규 몬스터·보스는 픽셀 아트(기존 팔레트·외곽선)로 한눈에 구별되고, 첫 등장 웨이브·가중치·HP 등은 데이터

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `tools/sprites/make_sprites.py`
- `assets/sprites/*`
- `assets/data/enemies/*.tres`
- `src/enemies/enemy.gd`
- `src/enemies/arrow.gd`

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

- Depends on: `production/epics/sling-guard/story-008-elements-and-hp.md`
- Unlocks: None
