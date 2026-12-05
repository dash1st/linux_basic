# 잿빛 던전의 맹세 — 진행 현황

## 현재 단계: M2 액션 완료 → 다음 M3 (콘텐츠: 직업 2종, 몬스터·엘리트, 카드 20장, 상호작용)

## 완료
- [x] 2026-12-05 프로젝트 폴더 생성, 기획 문서 초안 6종 (`design/`)
- [x] 2026-12-05 **M0 기반**: Godot 4.7.2 프로젝트, 8방향 이동, 던전 바닥·외벽·기둥, 추적 카메라, 디버그 HUD
  - 스모크 테스트 8항목 통과, 캡처는 아트 적용 후 교체됨
- [x] 2026-12-05 **아트 1차**: 0x72 DungeonTileset II(CC0) 적용
  - 바닥 타일(균열 변형 소량), 윗벽(앞면+윗면)·옆벽·아랫벽, 깃발·분수(애니메이션) 장식
  - 기둥·나무 상자 장애물 (발 기준 y 정렬로 앞뒤 가려짐)
  - 기사 스프라이트 대기/달리기 애니메이션, 좌우 반전, 발밑 그림자
  - 조명: 전체 어둡게(CanvasModulate) + 플레이어 등불 + 분수·깃발 색 조명
  - 캡처 `production/qa/evidence/art-v4.png` (3배 확대)

- [x] 2026-12-05 **M1 전투 코어**
  - 적 3종 (고블린 0초~, 해골 병사 60초~, 오크 전사 150초~): 추적, 서로 밀어내기, 접촉 피해, 넉백, 피격 번쩍임
  - 웨이브: 초당 1 → 7마리 (6분에 걸쳐), 동시 220마리 상한, 화면 밖·장애물 밖 생성
  - 자동 무기 2종: 방패 밀치기(부채꼴, 최대 레벨 사방), 화염구(유도 없음, 폭발 범위) — 각 5레벨
  - 패시브 6종: 힘·집중·범위·이동·체력·흡수 범위 (각 5레벨)
  - 경험치 보석(흡수 범위·자석), 레벨업 카드 3장(일시정지, 클릭/1·2·3), 연속 레벨업 처리
  - 체력·무적 시간(깜빡임)·피격 화면 흔들림·사망 → 결과 화면(시간·처치·레벨) → R로 재시작
  - HUD: 경험치 막대, 레벨, 체력, 시간, 처치 수, 무기 칸
  - 테스트 `tools/scripts/combat_test.gd` 17항목 통과 (+스크린샷 모드 3항목), 캡처 `m1-combat.png`, `m1-combat-levelup.png`

- [x] 2026-12-05 **M2 액션**
  - 적 공격 예고: 붙으면 붉게 빛나며 웅크렸다가(고블린 0.35초, 해골 0.4초, 오크 0.5초) 친다. 공격 거리에서 멈춰 플레이어를 뚫고 지나가지 않음
  - 구르기 (Space): 0.3초 무적·한 바퀴 회전·잔상, 재충전 1.2초. 회피 성공 시 "회피!". 적을 통과한 구르기 3번 → 자동 무기 하나 즉시 재발동
  - 패링 (Shift): 누른 뒤 0.2초 안에 맞으면 패링 → 공격 무효, 공격자 1.5초 기절, 화면 정지 → 0.5초 슬로우, 번쩍임·확대·금속음, 분노 +15, 0.6초 안에 쓰는 스킬은 확정 치명타(2배)+범위 30%
  - 헛손질하면 0.4초 동안 다시 패링 불가. 누르고 있으면 막기(정면 피해 60% 감소, 이동 50%, 바라보는 방향 고정)
  - 방패기사 Q 돌진(밀쳐 1초 기절, 벽·기둥에 박으면 추가 피해), E 도발 함성(주변 밀쳐냄·0.8초 기절, 4초간 받는 피해 -40%)
  - 궁극기 R 성벽: 분노 100%(처치·패링·피격으로 충전, 체력 30% 이하 2배) → 6초 원형 방벽, 닿은 적 튕겨내며 피해, 적 공격 차단, 성벽 중 패링 시 +1초. 금빛 비네트·컷인
  - 효과음 14종을 코드로 합성 (`tools/audio/gen_sfx.py`, 외부 에셋 없음), 같은 소리 연속 재생 제한
  - HUD: 분노 게이지(가득 차면 깜빡임) + 액션 칸 5개(재사용 대기 표시), 통과 스택
  - 타이틀 화면: 게임 이름 + 조작법, 아무 키나 누르면 시작
  - 테스트 `tools/scripts/action_test.gd` 45항목 통과 (+스크린샷 모드), 캡처 `m2-actions.png`, `m2-actions-ult.png`, `title.png`

## 다음 할 일 (M3 콘텐츠)
- [ ] 직업 데이터화 (지금은 `SkillSet.KNIGHT` 상수) + 원소술사 (순간이동, 원소 전환, 유성우)
- [ ] 원거리 적 (투사체 → 패링 반사)
- [ ] 엘리트·미니보스 1종
- [ ] 레벨업 카드 20장 (무기·패시브 추가)
- [ ] 상호작용 3종 (상자, 함정, 제단)
- [ ] 일시정지 메뉴 (Esc), 소리 크기 설정
- [ ] 작은 글씨용 폰트 (갈무리9 등) — 8px에서 복잡한 한글이 뭉개져 지금은 12px로 키워 씀
- [ ] 직접 플레이해 보고 수치 조정 (패링 판정이 너그러운지, 난이도)

## 코드 구조
| 경로 | 역할 |
|---|---|
| `src/game/title.tscn`, `title_screen.gd` | 타이틀 (시작 씬) |
| `src/game/main.tscn`, `main.gd` | 한 층 씬 조립 (조명·던전·y정렬 Actors·카메라·HUD), 패링·회피·통과 스택 연출 |
| `src/player/player.gd` | 이동, 구르기, 패링·막기, 피격 판정(결과 `Player.Hit`), 영웅 스프라이트·등불·잔상 |
| `src/world/dungeon_floor.gd` | 시드 기반 바닥·벽·장식 그리기, 기둥·상자 배치와 충돌, 벽 조명 |
| `src/art/sprite_atlas.gd` | 0x72 시트에서 이름으로 텍스처·SpriteFrames 꺼내기 |
| `src/art/atlas_data.gd` | 자동 생성 좌표표 (`tools/sprites/build_atlas.py`) |
| `src/art/light_tex.gd` | 조명용 원형 그라디언트 |
| `src/game/follow_camera.gd` | 부드러운 추적 + 진행 방향 미리보기 + 맵 경계 제한 |
| `src/ui/hud.gd` | 조작 안내, F3 디버그 정보 |
| `src/config/input_setup.gd` | 입력 액션 등록 (오토로드, 키보드+패드) |
| `src/config/game_config.gd` + `assets/data/game_config.tres` | 모든 수치 |
| `src/enemies/` | `EnemyDef`(데이터), `Enemy`(한 마리), `EnemyManager`(이동·접촉·범위 검색), `WaveSpawner` |
| `src/weapons/` | `WeaponDef`, `Weapon`(쿨타임 공통), `ShieldBash`, `FireballWeapon`+`Fireball` |
| `src/upgrades/` | `Registry`(데이터 목록), `Loadout`(보유 무기·패시브, 카드 뽑기·적용), `PassiveDef` |
| `src/player/player_stats.gd` | 패시브로 쌓이는 배율 |
| `src/pickups/gem_field.gd` | 경험치 보석 전체 (한 노드에서 그림) |
| `src/fx/` | 피해 숫자·알림 글자·잔상·충격파 (`Fx`), 화면 정지·슬로우 (`TimeFx`), 번쩍임·비네트·컷인 (`ScreenFx`) |
| `src/skills/` | `SkillDef`(데이터), `Skill`(대기·치명타 공통), 돌진·도발 함성·성벽, `SkillSet`(Q/E/R 입력·분노·패링 연계) |
| `src/audio/sfx.gd` | 효과음 재생 (`Sfx.play("parry")`) |
| `src/ui/` | `Hud`, `LevelUpScreen`, `GameOverScreen`, `UiKit` |
| `assets/data/{enemies,weapons,passives,skills}/` | 적·무기·패시브·스킬 수치 (.tres) |
| `assets/audio/sfx/` | 합성 효과음 (`tools/audio/gen_sfx.py`로 다시 만듦) |
| `tools/scripts/smoke_test.gd` | 이동 스모크 테스트 (+ `--shot`) |
| `tools/scripts/combat_test.gd` | 전투 테스트 (+ `--shot` 전투·레벨업 캡처) |
| `tools/scripts/action_test.gd` | 액션 테스트 (+ `--shot` 패링·성벽 캡처) |
| `tools/scripts/scene_shot.gd` | 아무 씬이나 띄워 캡처 |

## 확정된 규칙
- Godot 4.7.2, GDScript, GL Compatibility, 16:9 가로.
- 내부 해상도 480x270 픽셀아트, 창 1440x810, `viewport` + 정수 배율, nearest 필터.
- 수치는 `GameConfig` 리소스에. 코드에 숫자를 하드코딩하지 않음.
- 입력 액션은 `input_setup.gd`에서 코드로 등록 (키 배치: `design/actions.md` §1).
- 한글 폰트: 갈무리11 (OFL, `THIRD_PARTY_NOTICES.md`).
- 그림: 0x72 DungeonTileset II (CC0). 이름으로 꺼낸다 (`SpriteAtlas.texture("column")`). 외부 에셋은 `THIRD_PARTY_NOTICES.md`에 기록.
- 캐릭터·소품 노드 원점 = 발 위치, `Actors`(y_sort) 아래에 둔다.
- 충돌 레이어: 1 벽·장애물, 2 플레이어, 3 적. 플레이어·적은 레이어 1에만 막힌다 (서로 통과, 공격은 거리로 판정).
- 적 근접 공격은 반드시 예고(windup) 뒤 `player.hurt(피해, 위치, 공격자)` — 공격자를 넘겨야 패링된다.
- 시간 연출은 `TimeFx`로만 (Engine.time_scale 직접 건드리지 않기). 연출 트윈은 `set_ignore_time_scale()`.
- UI 한글은 12px 이상 (갈무리11은 8px에서 뭉개짐). 숫자·영문은 8px 가능.
- 새 무기·패시브·적은 `.tres` 추가 + `Registry`(또는 `WaveSpawner.DEFS`)에 한 줄.
- 검증: `--import` → `tools/scripts/godot-parse-check.gd` → `smoke_test.gd` → `combat_test.gd` → `action_test.gd`.

## 결정 기록
| 날짜 | 결정 | 이유 |
|---|---|---|
| 2026-12-05 | `my-game`(슬링 가드)과 별도 프로젝트로 분리 | 장르·조작·세계관이 달라 코드 공유 이점이 적음 |
| 2026-12-05 | 엔진 Godot 4.7.2 | 기존 프로젝트 경험·도구 재활용, 설치되어 있음 |
| 2026-12-05 | 아트 확정 전까지 `_draw()` 도형으로 임시 표현 | 에셋 없이 게임플레이 먼저 검증 |
| 2026-12-05 | 적 이동은 EnemyManager가 일괄 처리 (격자로 이웃 검색) | 수백 마리에서도 가볍게, 무기 범위 검색 재사용 |
| 2026-12-05 | 메인 아트로 0x72 DungeonTileset II 채택 | CC0, 16px 타일 일치, 영웅·몬스터 다수(대기/달리기). 공격·사망 애니는 없어 이펙트로 보완 예정 |
| 2026-12-05 | 적 공격을 "접촉 즉시 피해" → "예고 후 공격"으로 변경 | 패링·구르기 타이밍을 눈으로 볼 수 있어야 함 (`design/actions.md` §5) |
| 2026-12-05 | 패링 헛손질 벌칙은 경직 대신 0.4초 재입력 금지 | 누르고 있으면 막기로 이어지므로, 경직을 주면 막기까지 막혀 답답함 |
| 2026-12-05 | 도발 함성의 "시선 고정"은 밀쳐내기 + 짧은 기절로 대신 | 지금은 모든 적이 늘 플레이어만 노려 시선 고정이 의미 없음 (동료·소환수가 생기면 재검토) |
| 2026-12-05 | 효과음은 코드로 합성 | 외부 다운로드·라이선스 없이 바로 넣을 수 있음. 나중에 CC0 에셋으로 교체 가능 |
| 2026-12-05 | 스킬 조준은 이동 방향(마지막 바라본 방향) | 키보드·패드 모두 같은 방식. 마우스 조준은 M3 이후 검토 |
