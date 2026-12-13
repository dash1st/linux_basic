# Story 018: 끝없는 테크 강화와 TP→골드 교환

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-03

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §1
**Requirement**: Brief MVP feature v3 — 끝없는 테크 강화와 TP→골드 교환

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §1:*

- [ ] 최대에 이른 테크 갈래는 무한 강화 랭크가 된다(랭크당 +3% 해당 능력치, 비용 min(1+floor(랭크/3),5) TP)
- [ ] 웨이브 20 이후에도 TP를 쓸 곳이 항상 있다
- [ ] 정비 화면(019 전에는 테크 화면)에서 TP를 골드로 바꿀 수 있다(tp_gold_rate)
- [ ] 랭크는 판마다 초기화, 바꾼 골드는 영구 골드에 더해진다
- [ ] 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-018-endless-tech/` (tests waived at qa.level minimal)

## Dependencies

None

## Files

[code root: src/]

- src/tech/tech_tree.gd — endless ranks (rank_of, cost_of, spend_points)
- src/tech/tech_node_data.gd — EndlessStat (DAMAGE / FIRE_RATE)
- src/upgrades/run_stats.gd — ranks folded into damage / fire rate
- src/game/score.gd — add_bonus_gold
- src/game/main.gd — TechTree gets the config; TP → gold exchange
- src/ui/tech_screen.gd, src/ui/tech_node_button.gd — rank display, TP → gold button
- src/config/game_config.gd, assets/data/game_config.tres — tech_endless_*, tp_gold_rate
- assets/data/tech/reload.tres — endless_stat = FIRE_RATE
- Evidence: production/qa/evidence/story-018-endless-tech/01_tech_endless_rank.png
