# Story 012: 대포 테크 트리 (공통 + 속성 4갈래)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §4
**Requirement**: Brief MVP feature v2 — 대포 테크 트리 (공통 + 속성 4갈래)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §4:*

- [ ] 웨이브 클리어 +1 TP, 보스 웨이브 +2 TP
- [ ] 카드 선택 뒤 TP가 있으면 TECH 화면이 열리고 건너뛸 수 있다(TP 이월)
- [ ] 공통 가지: 화력(Lv5), 장전(Lv3), 구경(Lv3), 반사(Lv2), 다연발(Lv2) — 상한 도달 시 더 못 올림
- [ ] 속성 가지 4개 중 하나만: 1단계를 찍으면 나머지 3개는 이번 판 잠김
- [ ] 2단계 A/B는 둘 중 하나만, 3단계는 2단계 이후
- [ ] 4갈래의 노드 효과가 §4 표대로 동작한다 (대포 속성 변경, 화상/폭발, 둔화/빙결, 연쇄/기절, 저항무시/넉백 등)
- [ ] 트리 화면은 노드·연결선·잠김/선택 가능/획득 상태가 한눈에 보이는 픽셀 UI
- [ ] v1 스탯 카드(큰 포탄·반사·장전·더블샷·화력·최대 성벽)는 카드 풀에서 빠진다

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/tech/tech_tree.gd`
- `src/tech/tech_node_data.gd`
- `assets/data/tech/*.tres`
- `src/ui/tech_screen.gd`
- `src/upgrades/run_stats.gd`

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

- Depends on: `production/epics/sling-guard/story-011-terrain-features.md`
- Unlocks: None
