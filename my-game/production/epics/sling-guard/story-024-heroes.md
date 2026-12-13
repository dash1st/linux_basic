# Story 024: 영웅 고용·자율 전투·스킬 업그레이드

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §7
**Requirement**: Brief MVP feature v3 — 영웅 고용·자율 전투·스킬 업그레이드

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §7:*

- [ ] 무기고에서 골드로 영웅 3명(기사·레인저·마법사)을 고용하고 영구 보유한다
- [ ] 출전 칸은 1칸, 3스테이지마다 +1(최대 3)
- [ ] 영웅은 필드를 스스로 돌아다니며 가까운 몬스터를 골라 싸운다
- [ ] 체력 0이면 쓰러지고 hero_revive_time 뒤 다시 나온다
- [ ] 정비 화면에서 TP로 영웅 레벨과 스킬 1개를 올리고 판마다 초기화된다
- [ ] 영웅 픽셀 아트와 공격 연출, 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-024-heroes/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-023-*.md

## Files

[code root: src/]

- src/heroes/hero.gd (new — roaming, targeting, attacks, skill, contact damage, knock-out/revive)
- src/heroes/hero_roster.gd (new — deploy slots, levels, skill levels, TP costs; per run)
- src/heroes/hero_data.gd (attack/skill vfx fields)
- src/fx/hero_streak.gd (new — ranger arrow streak)
- src/ui/service_screen.gd (Heroes tab)
- src/ui/armory_screen.gd (5 unlock tiles per line for the hire tiles)
- src/game/main.gd (roster, hero nodes, hero damage/vfx, service handlers)
- src/config/game_config.gd (Heroes group)
- assets/data/heroes/knight.tres, ranger.tres, mage.tres (new)
- assets/data/armory/hire_knight.tres, hire_ranger.tres, hire_mage.tres (new)
- assets/data/game_config.tres (heroes, hire items)
- assets/vfx/sword_slash, spin_slash, arrow_rain (new pixelfx renders)
- Evidence: production/qa/evidence/story-024-heroes/ (heroes, service_heroes, app_hired, hero_down, stamp.txt)
