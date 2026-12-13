# Story 020: 서브 무기 칸 확장과 레벨업

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-03

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §3
**Requirement**: Brief MVP feature v3 — 서브 무기 칸 확장과 레벨업

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §3:*

- [ ] 시작 2칸, 스테이지를 깰 때마다 +1칸(최대 max_sub_slots 6), 판마다 초기화
- [ ] 칸 위치는 성벽 위에 고르게 나뉘고 화면 밖으로 나가지 않는다
- [ ] 서브 무기마다 Lv1–10(피해·연사·특수), 정비 화면에서 TP로 올린다
- [ ] Lv10 뒤에는 018과 같은 무한 랭크
- [ ] 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-020-sub-weapon-slots-levels/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-019-*.md

## Files

[code root: src/]

- src/weapons/sub_weapon_loadout.gd — growing slots, slot_positions(), ranks, TP costs, buy()
- src/game/main.gd — slot +1 at each stage clear, turret/pedestal layout, service-screen purchases, rank damage
- src/wall/wall.gd — pedestals from slot_positions
- src/ui/service_screen.gd — armory rows (장착 / 강화 / ∞ 랭크, TP price)
- src/config/game_config.gd, assets/data/game_config.tres — sub_slots_start, max_sub_slots, sub_slot_*, sub_equip_cost, sub_level_cost_* (turret_slot_positions removed)
- assets/data/sub_weapons/*.tres — max_level 10, per-level arrays extended to 10
- Evidence: production/qa/evidence/story-020-sub-weapon-slots-levels/01_service_armory_levels.png, 02_six_slots_on_wall.png
