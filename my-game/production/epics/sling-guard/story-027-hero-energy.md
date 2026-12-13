# Story 027: 영웅 에너지와 재고용

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v4.md` §1
**Requirement**: Brief MVP feature v4 — 영웅 에너지와 재고용

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v4.md` §1:*

- [ ] 영웅 3명이 처음부터 무기고에 보이고 해금 없이 골드로 고용한다(200/250/300)
- [ ] 고용한 영웅의 에너지(체력)가 저장되어 스테이지와 판을 넘어 이어진다
- [ ] 에너지 0이면 그 판에서 빠지고 고용이 풀려 다시 고용해야 한다(시간 부활 없음)
- [ ] 스테이지를 깨면 살아 있는 출전 영웅이 hero_stage_heal(25%) 회복
- [ ] 무기고 영웅 카드에 에너지 바와 '고용 N' / '출전 중 · 에너지 a/b' 표시
- [ ] v3 세이브의 고용 영웅은 가득 찬 에너지로 고용된 상태로 읽힌다

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-027-hero-energy/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-026-feel-fx-music.md

## Files

[code root: src/]

- src/meta/armory_item_data.gd
- src/meta/meta_progress.gd
- src/game/save_data.gd
- src/heroes/hero.gd
- src/heroes/hero_roster.gd
- src/game/main.gd
- src/ui/armory_screen.gd
- src/config/game_config.gd
- assets/data/game_config.tres
- assets/data/armory/hire_*.tres
