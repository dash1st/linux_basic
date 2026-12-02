# Story 010: 랜덤 지도(구불구불한 길)와 스테이지 테마 5종

> **Epic**: 슬링 가드 (Sling Guard)
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md` → `design/combat-v2.md` §3
**Requirement**: Brief MVP feature v2 — 랜덤 지도(구불구불한 길)와 스테이지 테마 5종

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From `design/combat-v2.md` §3:*

- [ ] 한 판은 스테이지의 연속: 보스를 잡으면 다음 스테이지로 넘어가며 테마 순서는 판마다 섞인다
- [ ] random_seed 0이면 판마다 랜덤, 0이 아니면 같은 판이 재현된다
- [ ] 스테이지마다 2–4개의 구불구불한 길이 위쪽에서 성벽까지 새로 생성되고 길 타일로 그려진다
- [ ] 몬스터는 직선이 아니라 자기 길을 따라 이동한다 (분열·지그재그 등 기존 동작은 길 위에서 유지)
- [ ] 길은 대포 발사 지점을 막지 않고 성벽 위 일정 구역은 비워 둔다
- [ ] 테마 5종(초원·사막·설원·화산·늪) 각각 바닥 타일·장식 픽셀 아트, 몬스터 출현 가중치, 속성 환경 보정(§3 표)을 가진다
- [ ] 스테이지 시작 시 테마 이름이 잠깐 화면에 뜬다

---

## Implementation Notes

- 수치는 전부 데이터/설정(`assets/data/`, `GameConfig`)에, 코드에 숫자 리터럴 금지.
- 기존 동작(조준·쿨다운·취소·스윕 판정·관통·반사·성벽·웨이브·카드·점수·타격감·pixelfx poof)을 깨지 않는다.

---

## Out of Scope

- 다른 v2 스토리(008–017)가 맡은 항목

---

## Files

- `src/stage/map_generator.gd`
- `src/stage/stage_theme.gd`
- `assets/data/themes/*.tres`
- `src/waves/*`
- `src/game/main.gd`
- `tools/sprites/make_sprites.py`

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

- Depends on: `production/epics/sling-guard/story-009-new-monsters-bosses.md`
- Unlocks: None
