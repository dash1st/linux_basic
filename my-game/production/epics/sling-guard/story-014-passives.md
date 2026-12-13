# Story 014: 패시브 스킬 6종

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §5
**Requirement**: Brief MVP feature v2 — 패시브 스킬 6종

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §5:*

- [ ] 성벽 재생, 치명타, 약점 공략, 처형, 쿨다운 감소, 황금손 — 각 Lv3, 카드로 획득·강화
- [ ] 패시브는 최대 4개 보유, 가득 차면 새 패시브 카드는 안 나옴
- [ ] HUD에 보유 패시브 아이콘과 레벨 표시
- [ ] 수치는 데이터

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/skills/passive_data.gd`
- `assets/data/passives/*.tres`
- `src/upgrades/run_stats.gd`
- `src/ui/hud.gd`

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

- Depends on: `production/epics/sling-guard/story-013-sub-weapons-cards.md`
- Unlocks: None
