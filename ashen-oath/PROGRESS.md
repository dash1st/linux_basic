# 잿빛 던전의 맹세 — 진행 현황

## 현재 단계: M1 전투 코어 완료 → 다음 M2 (액션: 구르기·패링·스킬·궁극기)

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

## 다음 할 일 (M2 액션)
- [ ] 구르기 (Space): 무적 프레임, 쿨타임, 회피 스택
- [ ] 막기·패링 (Shift): 정면 피해 감소, 타이밍 패링 → 기절·슬로우·확정 치명타
- [ ] 직업 스킬 Q/E (방패기사: 돌진, 도발 함성)
- [ ] 궁극기 R (분노 게이지, 성벽)
- [ ] 손맛 연출: 히트스톱, 섬광, 잔상
- [ ] 효과음 (무료 CC0 효과음 검토)
- [ ] 정식 타이틀 (미정)

## 코드 구조
| 경로 | 역할 |
|---|---|
| `src/game/main.tscn`, `main.gd` | 한 층 씬 조립 (조명·던전·y정렬 Actors·카메라·HUD) |
| `src/player/player.gd` | 이동 (가속/감속, 바라보는 방향), 영웅 스프라이트·등불 |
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
| `src/fx/` | 피해 숫자·사망 연기·충격파·휩쓸기 연출 |
| `src/ui/` | `Hud`, `LevelUpScreen`, `GameOverScreen`, `UiKit` |
| `assets/data/{enemies,weapons,passives}/` | 적·무기·패시브 수치 (.tres) |
| `tools/scripts/smoke_test.gd` | 이동 스모크 테스트 (+ `--shot`) |
| `tools/scripts/combat_test.gd` | 전투 테스트 (+ `--shot` 전투·레벨업 캡처) |

## 확정된 규칙
- Godot 4.7.2, GDScript, GL Compatibility, 16:9 가로.
- 내부 해상도 480x270 픽셀아트, 창 1440x810, `viewport` + 정수 배율, nearest 필터.
- 수치는 `GameConfig` 리소스에. 코드에 숫자를 하드코딩하지 않음.
- 입력 액션은 `input_setup.gd`에서 코드로 등록 (키 배치: `design/actions.md` §1).
- 한글 폰트: 갈무리11 (OFL, `THIRD_PARTY_NOTICES.md`).
- 그림: 0x72 DungeonTileset II (CC0). 이름으로 꺼낸다 (`SpriteAtlas.texture("column")`). 외부 에셋은 `THIRD_PARTY_NOTICES.md`에 기록.
- 캐릭터·소품 노드 원점 = 발 위치, `Actors`(y_sort) 아래에 둔다.
- 충돌 레이어: 1 벽·장애물, 2 플레이어, 3 적. 플레이어·적은 레이어 1에만 막힌다 (서로 통과, 접촉 피해는 거리로 판정).
- 새 무기·패시브·적은 `.tres` 추가 + `Registry`(또는 `WaveSpawner.DEFS`)에 한 줄.
- 검증: `--import` → `tools/scripts/godot-parse-check.gd` → `smoke_test.gd` → `combat_test.gd`.

## 결정 기록
| 날짜 | 결정 | 이유 |
|---|---|---|
| 2026-12-05 | `my-game`(슬링 가드)과 별도 프로젝트로 분리 | 장르·조작·세계관이 달라 코드 공유 이점이 적음 |
| 2026-12-05 | 엔진 Godot 4.7.2 | 기존 프로젝트 경험·도구 재활용, 설치되어 있음 |
| 2026-12-05 | 아트 확정 전까지 `_draw()` 도형으로 임시 표현 | 에셋 없이 게임플레이 먼저 검증 |
| 2026-12-05 | 적 이동은 EnemyManager가 일괄 처리 (격자로 이웃 검색) | 수백 마리에서도 가볍게, 무기 범위 검색 재사용 |
| 2026-12-05 | 메인 아트로 0x72 DungeonTileset II 채택 | CC0, 16px 타일 일치, 영웅·몬스터 다수(대기/달리기). 공격·사망 애니는 없어 이펙트로 보완 예정 |
