# Story 025: 처음 안내·일시정지·결과 화면

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §8
**Requirement**: Brief MVP feature v3 — 처음 안내·일시정지·결과 화면

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §8:*

- [ ] 첫 판에만 3단계 안내(당겨서 쏘기, 속성 상성, 스킬 버튼)가 나오고 건너뛸 수 있다
- [ ] 일시정지 버튼으로 멈추고 계속하기/그만하기를 고른다
- [ ] 게임오버 결과 화면에 스테이지·웨이브·처치 수·번 골드·최고 기록이 나온다
- [ ] 모든 글자는 한글(갈무리)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-025-flow-polish/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-024-*.md

## Files

[code root: src/]

- src/ui/ui_kit.gd — shared panel/tile/label helpers (new)
- src/ui/guide_overlay.gd — first-run 3-step guide, skippable (new)
- src/ui/pause_menu.gd — 계속하기 / 그만하기 (new)
- src/ui/hud.gd, src/ui/hud.tscn, assets/sprites/pause.png — pause button
- src/ui/game_over.gd, src/ui/game_over.tscn — result: stage, waves, kills, gold earned, best (panel tightened)
- src/game/score.gd — kill count
- src/game/save_data.gd — guide_seen, best_stage
- src/game/main.gd — _end_run, pause / guide handlers, game_ended(stage, waves, kills, score, best, best_stage, new_best, gold)
- Evidence: production/qa/evidence/story-025-flow-polish/ (flow_guide, flow_guide2, flow_guide3, flow_pause, flow_result .png, stamp.txt)
