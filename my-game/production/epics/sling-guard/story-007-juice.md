# Story 007: 타격감 (화면 흔들림, 효과음)

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 7 — 타격감 (화면 흔들림, 효과음)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/game-brief.md` (Hooks, Look, Who it's for):*

- [ ] 포탄이 적을 맞히면 짧은 화면 흔들림과 적이 터지는 효과가 나온다 (세기·시간은 설정값)
- [ ] 한 발로 여러 마리를 맞히면 흔들림이 더 커지고 "x2", "x3" 같은 표시가 뜬다
- [ ] 포탄 궤적에 하얀 잔상이 남는다 (brief Look)
- [ ] 발사, 벽 반사, 적 처치, 성벽 피격에 각각 효과음이 있다
- [ ] 소리 끄기 버튼이 있고, 설정이 다음 실행에도 유지된다
- [ ] 웹에서 첫 터치 전에는 소리가 나지 않아도 오류 없이 동작한다 (브라우저 오디오 정책)

---

## Implementation Notes

- 효과음은 임시(placeholder) 파일이라도 `assets/audio/`에 두고 출처를 기록한다.
- 흔들림은 Camera2D offset 기반, 누적 시 상한을 둔다.

---

## Out of Scope

- 배경 음악, 보이스

---

## Files

- `src/fx/screen_shake.gd`, `src/fx/hit_effect.tscn`, `src/fx/combo_label.tscn`
- `src/audio/sfx.gd`
- `assets/audio/*`
- `assets/data/game_config.tres`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-007-juice-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sling-guard/story-001-pull-and-shoot.md`, `production/epics/sling-guard/story-004-enemy-types.md`
- Unlocks: None
