# Story 019: 스테이지(4웨이브+보스)·정비 화면·웨이브 진행 바

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-03

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §2
**Requirement**: Brief MVP feature v3 — 스테이지(4웨이브+보스)·정비 화면·웨이브 진행 바

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §2:*

- [ ] 한 스테이지는 웨이브 5개(5번째 보스), 끝나면 다음 테마와 새 랜덤 지도로 넘어간다
- [ ] 보스를 깨면 정비 화면이 뜨고 무기고 탭과 영웅 탭이 있다(영웅 탭은 024 전까지 '준비 중')
- [ ] 판은 성벽이 무너질 때까지 끝없이 이어지고 몬스터 성장은 누적 웨이브 수를 따른다
- [ ] HUD 진행 바가 '스테이지 S · 웨이브 W/5'와 이번 웨이브 처치 비율을 보여준다
- [ ] waves_per_stage 등 수치는 데이터

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-019-stages-service-screen/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-018-*.md

## Files

[code root: src/]

- src/ui/service_screen.gd (new) — service screen: TP, TP → gold, tabs 무기고 / 영웅 (영웅: 준비 중), 다음 스테이지
- src/game/main.gd — boss clear → cards → TECH → service screen → next stage; kills counted for the wave
- src/waves/wave_spawner.gd — wave_progress_changed(killed, total), count_kill()
- src/ui/hud.gd, src/ui/hud.tscn — "스테이지 S · 웨이브 W/N" and the kill progress bar
- Evidence: production/qa/evidence/story-019-stages-service-screen/01_service_armory.png, 02_service_heroes.png, 03_hud_wave_progress.png
