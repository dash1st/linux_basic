# 잿빛 던전의 맹세 — 진행 현황

## 현재 단계: M0 + 아트 1차 완료 → 다음 M1 (전투 코어)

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

## 다음 할 일 (M1 전투 코어)
- [ ] 적 1종 (고블린): 플레이어 추적, 접촉 피해
- [ ] 웨이브 스포너 (화면 밖 생성, 시간에 따라 밀도 증가)
- [ ] 자동 무기 2종 (화염구, 방패 밀치기)
- [ ] 경험치 보석, 레벨업 카드 선택 화면
- [ ] 플레이어 체력·사망·결과 화면
- [ ] 정식 타이틀, 아트 스타일 레퍼런스 (미정)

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
| `tools/scripts/smoke_test.gd` | 스모크 테스트 (+ `--shot` 스크린샷) |

## 확정된 규칙
- Godot 4.7.2, GDScript, GL Compatibility, 16:9 가로.
- 내부 해상도 480x270 픽셀아트, 창 1440x810, `viewport` + 정수 배율, nearest 필터.
- 수치는 `GameConfig` 리소스에. 코드에 숫자를 하드코딩하지 않음.
- 입력 액션은 `input_setup.gd`에서 코드로 등록 (키 배치: `design/actions.md` §1).
- 한글 폰트: 갈무리11 (OFL, `THIRD_PARTY_NOTICES.md`).
- 그림: 0x72 DungeonTileset II (CC0). 이름으로 꺼낸다 (`SpriteAtlas.texture("column")`). 외부 에셋은 `THIRD_PARTY_NOTICES.md`에 기록.
- 캐릭터·소품 노드 원점 = 발 위치, `Actors`(y_sort) 아래에 둔다.
- 검증: `--import` → `tools/scripts/godot-parse-check.gd` → `smoke_test.gd`.

## 결정 기록
| 날짜 | 결정 | 이유 |
|---|---|---|
| 2026-12-05 | `my-game`(슬링 가드)과 별도 프로젝트로 분리 | 장르·조작·세계관이 달라 코드 공유 이점이 적음 |
| 2026-12-05 | 엔진 Godot 4.7.2 | 기존 프로젝트 경험·도구 재활용, 설치되어 있음 |
| 2026-12-05 | 아트 확정 전까지 `_draw()` 도형으로 임시 표현 | 에셋 없이 게임플레이 먼저 검증 |
| 2026-12-05 | 메인 아트로 0x72 DungeonTileset II 채택 | CC0, 16px 타일 일치, 영웅·몬스터 다수(대기/달리기). 공격·사망 애니는 없어 이펙트로 보완 예정 |
