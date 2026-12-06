# 슬링 가드 — 진행 현황 (2026-12-06, v5.0.0)

> v3.0.0–v3.2.0: 스테이지·정비·영웅·상점·효과음·차지샷. v4.0.0: 메인 무기 4종 + 성좌 98별.
> **v5.0.0 (12-06, `design/combat-v6-skill-trees.md` As built):** 무기별 스킬 트리(5단·랭크·변형·궁극, 정비에서 100골드 초기화),
> 영웅 자리 지정·막기·후퇴·재생·상성·최대 4명, 그림 전부 카툰 SVG + 충격파, 폰트 Jua.

## 1. 구현 완료 시스템과 핵심 경로
- **진입:** `src/game/app.tscn`/`app.gd`가 무기고와 전투(`src/game/main.gd`) 교체.
- **전투 기본:** 당겨서 쏘기·반사, 4속성, 몬스터(`src/enemies/`, 특성 `EnemyData.traits`), 서브 무기(`src/weapons/`), 카드(`src/upgrades/`), 패시브·액티브(`src/skills/`), 아이템(`src/items/`).
- **주무기:** `MainWeaponData`(`src/cannon/main_weapon_data.gd`), `assets/data/mains/*.tres`, 모두 처음부터 열림.
- **스킬 트리:** `src/tech/constellation*.gd`(이름은 옛 성좌 그대로), 생성기 `tools/data/make_skill_trees.py` → `assets/data/constellation.tres` 152노드. 화면 `src/ui/constellation_screen.gd`·`constellation_map.gd`. 수치는 생성기에서 고치고 다시 실행. 노드 순서가 빌드 코드.
- **정비:** `src/ui/service_screen.gd` 4탭(무기고·영웅·상점·스킬). 골드는 판 골드 먼저(`_pay_gold`).
- **영웅:** `src/heroes/hero.gd`(자리·막기·후퇴), `hero_data.gd`(block_count·strong_vs·weak_vs), `hero_roster.gd`, HUD 버튼 탭 순환(자리 → 스킬 → 취소).
- **그림:** `tools/sprites/make_cartoon.py` → `assets/sprites/cartoon/*.svg`(4배 밀도). 그릴 때 `Art`(`src/fx/art.gd`), 나인패치 `UiKit.densify_*`. 옛 PNG와 `make_sprites.py`는 남아 있지만 안 씀.
- **이펙트:** pixelfx(`src/fx/pixelfx_effect.gd`, nearest), 충격파 `src/fx/shockwave.gd`.
- **도구:** `tools/audio/import_plinkfx.py`, `tools/balance/sim.py`(v3 이후 미반영), 릴리스 `tools/release.sh`, `tools/releases/make_index.py`, 원본 `production/releases/versions.json`.

## 2. 확정된 아키텍처 규칙
- Godot 4.7.2, GDScript, Compatibility, 720x1280 세로, 기본 텍스처 필터 linear(v5부터).
- 게임 수치는 데이터: `src/config/game_config.gd` + `assets/data/*.tres`.
- 판 안 성장(트리·서브 칸·영웅 레벨)은 판마다 초기화, 골드·고용은 영구. 저장은 `save-v<버전>.json`.
- 웹: 프리셋 "Web", Tailscale serve 8060(허브 `arcade/serve.ps1`).
- 파싱 확인: `--import` 후 `godot-parse-check.gd`. 새 class_name을 만들면 `--import`를 한 번 더.
- 화면 확인: 창 모드 봇에 스크린샷 기능을 넣어 씀(v5 때 임시 `zz_bot.gd`, 릴리스 전 삭제). 다시 필요하면 `tools/`에 정식으로 만들 것.
- 금지: Patch Pixel 폰트, 강제 푸시. 커밋은 릴리스 때만.
- 미기록: 물리 레이어 배정, 시그널 전체 구조(알려진 것: `game_ended`, service_screen `hero_*_requested`·`tree_requested`·`tree_reset_requested`, living_terrain `feature_expired`).

## 3. 손볼 부분
- 사람 손 플레이 확인 안 함: 영웅 막기·후퇴 손맛, 트리 수치(봇: 대포·쇠뇌·박격포 4, 수정 2스테이지 — 수정이 약할 수 있음), 카툰 그림 크기감.
- 트리 화면은 어두운 평면 디자인(카툰 틀 아님). 웨이브 호출 버튼·전역 주문 미구현.
- `hero.gd` 회피 계수 2.0 하드코딩. `sim.py` 미갱신. gdUnit4 미설치.
- 원격 v3.2.0 태그는 사용자가 직접 강제 푸시해야 함.

## 4. 다음 세션 1순위
- v5.0.0 폰 플레이 피드백 반영(영웅·트리 수치·그림 크기).
- 먼저 읽을 파일: `design/combat-v6-skill-trees.md`(As built), `production/devlog/2026-12-06.md`.
