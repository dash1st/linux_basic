# Story 029: 상점 아이템과 아이템 바

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v4.md` §3
**Requirement**: Brief MVP feature v4 — 상점 아이템과 아이템 바

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v4.md` §3:*

- [ ] 무기고에 상점 탭이 있고 아이템 8종을 골드로 사며 종류마다 최대 3개
- [ ] 보유 수가 저장된다
- [ ] 전투 HUD 아이템 바에서 탭하면 바로 쓰이고 1개 줄어든다(일시정지 중 불가)
- [ ] 핵폭탄·블리자드·파이어월·낙뢰 폭풍·시간 감속·수리 키트·지뢰밭·포격 폭주가 설계대로 동작
- [ ] 아이템마다 아이콘과 연출, 수치는 assets/data/items/*.tres

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-029-shop-items/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-028-hero-skill-control.md

## Files

[code root: src/]
- src/items/item_data.gd (new), src/items/item_effects.gd (new)
- assets/data/items/{nuke,blizzard,firewall,storm,time_slow,repair,mines,barrage}.tres (new); assets/sprites/item_*.png (new, from tools/sprites/make_sprites.py)
- src/config/game_config.gd, assets/data/game_config.tres (shop_items, item_max_stack)
- src/game/save_data.gd (items), src/meta/meta_progress.gd (item stock), src/game/app.gd (buy)
- src/ui/armory_screen.gd (상점 tab), src/ui/hud.gd (item bar), src/game/main.gd (use, barrage pierce)
- src/enemies/enemy.gd (time_scale, frozen vulnerability, lose_health), src/enemies/enemy_shot.gd (time_scale), src/cannon/cannon.gd (cooldown_scale)
