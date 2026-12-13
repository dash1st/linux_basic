# Story 026: 명중·처치 이펙트와 배경 음악

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Complete
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-04

## Context

**GDD**: `design/game-brief.md` → `design/combat-v3.md` §9
**Requirement**: Brief MVP feature v3 — 명중·처치 이펙트와 배경 음악

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v3.md` §9:*

- [ ] 속성별 명중·처치 pixelfx 이펙트가 재생된다
- [ ] 테마별 짧은 배경 음악 반복이 나온다(코드로 생성)
- [ ] 소리 끄기가 효과음과 음악 모두에 적용된다
- [ ] 이펙트가 많아도 폰에서 끊기지 않는다

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Retained screenshot in `production/qa/evidence/story-026-feel-fx-music/` (tests waived at qa.level minimal)

## Dependencies

production/epics/sling-guard/story-025-*.md

## Files

[code root: src/]

- src/audio/music.gd — theme music, cross-fade, mute (new)
- tools/audio/make_music.py — procedural loop per theme (new); assets/audio/music_*.wav (+ .import, loop_mode=2)
- src/enemies/enemy.gd — last_hit_element, hit_vfx_cooldown_left
- src/game/main.gd — element hit/kill pixelfx with live caps, music per stage, mute covers music
- src/config/game_config.gd, assets/data/game_config.tres — Element Effects and Music values
- Evidence: production/qa/evidence/story-026-feel-fx-music/ (fx_hits, fx_kills .png, stamp.txt; music is audio, checked by log: theme playing, looping, mute stops it)
