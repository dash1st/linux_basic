# Story 008: 속성·상성과 몬스터 체력/웨이브 성장

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §1–2
**Requirement**: Brief MVP feature v2 — 속성·상성과 몬스터 체력/웨이브 성장

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §1–2:*

- [ ] 모든 피해원(대포·서브 무기·스킬·지형)은 FIRE/FROST/SHOCK/PHYSICAL 중 하나의 속성을 가진다 (데이터)
- [ ] 몬스터 데이터에 약점(×2)과 저항(×0.5) 속성이 있고, 피해 = 기본 피해 × 상성 배율로 계산된다 (순수 함수, 배율은 설정값)
- [ ] 모든 몬스터가 HP를 가지며, HP = base_hp × hp_growth^(wave−1) (hp_growth 1.10, 설정값)로 웨이브마다 강해진다
- [ ] 대포 기본 피해 10(PHYSICAL), 한 발이 같은 몬스터에 한 번만 피해 (기존 관통 유지)
- [ ] 피격 시 떠오르는 피해 숫자: 약점은 크고 노란색에 '!', 저항은 작고 회색
- [ ] 피해를 입은 몬스터는 작은 HP 바를 보여 준다
- [ ] 기존 6종(+작은 슬라임)과 오우거 보스에 combat-v2 §2 표의 HP/약점/저항이 데이터로 들어간다
- [ ] 상태효과 구조(지속시간·중첩 규칙)가 있고 FIRE 화상(지속 피해)·FROST 둔화가 동작한다

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/combat/element.gd`
- `src/combat/damage.gd`
- `src/combat/status_effects.gd`
- `src/fx/damage_number.gd`
- `src/enemies/enemy.gd`
- `src/enemies/enemy_data.gd`
- `assets/data/enemies/*.tres`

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

- Depends on: None
- Unlocks: None
