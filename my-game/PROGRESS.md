# 슬링 가드 — 진행 현황 (2026-12-06, v4.0.0)

> 최신 버전 v3.0.0 (커밋 b36fe81, 태그 v3.0.0, `/v3.0.0/`). 스토리 018–030 포함.
> v3.1.0 (커밋 baabda9): 정비 화면 상점·고용 탭, 무기고 영웅 페이지, 마법사 화염구, 새 영웅 4명 (`design/combat-v4.md` §5).
> v3.2.0 (12-05): 효과음 plinkfx(CC0) 20종 × 4테이크 OGG(`assets/audio/sfx/`, `tools/audio/import_plinkfx.py`, `Sfx` 상수 12개), 몹 골드 ×2(`kill_gold_scale`), 상점 아이템 ~30% 인하. 대포: 누르고 있으면 연사, 링이 차면 놓아서 차지샷(`cannon.gd`, `design/combat-v4.md` §6).
> v4.0.0 (12-06, `design/combat-v5-constellation.md`): 메인 무기 4종(`MainWeaponData`, 무기고 시작 → 무기 선택) + 성좌 트리 98별(`src/tech/constellation*.gd`, 생성기 `tools/data/make_constellation.py`, 화면 `src/ui/constellation_screen.gd`·`constellation_map.gd`), 결과 화면 지도·빌드 코드, 무기 선택의 '빌드 보기'. 옛 테크 트리(`tech_tree.gd`, `assets/data/tech/`) 삭제.

## 1. 구현 완료 시스템과 핵심 경로
- **진입:** `src/game/app.tscn` + `app.gd`가 무기고와 전투(`src/game/main.gd`) 교체.
- **v1–v2 (001–017):** 당겨서 쏘기·벽 반사, 4속성 상성, 몬스터 12+보스 3, 테마 5·지형 7, 서브 무기(`src/weapons/`), 카드(`src/upgrades/`), 패시브·액티브(`src/skills/`), 골드·무기고(`src/meta/`), 한글 UI(`src/ui/`, 갈무리).
- **v3 (018–026):**
  - TP→골드 교환(무한 테크 랭크는 v4에서 성좌로 대체, 서브 무기 랭크는 유지)
  - 스테이지(5웨이브, 5번째 보스)·정비 화면·진행 바: `src/ui/service_screen.gd`, `src/waves/wave_spawner.gd`, `src/ui/hud.gd`
  - 서브 무기 칸 2→6, Lv10 + 랭크: `src/weapons/sub_weapon_loadout.gd`, `src/wall/wall.gd`
  - 몬스터 자유 이동(조향): `src/enemies/enemy.gd`
  - 움직이는 지형: `src/stage/living_terrain.gd`; 박힌 포탄·탭 해제: `src/projectile/cannonball.gd`
  - 영웅 3명: `src/heroes/hero.gd`, `hero_roster.gd`, `assets/data/heroes/*.tres`, 고용 `assets/data/armory/hire_*.tres`
  - 안내·일시정지·결과: `src/ui/guide_overlay.gd`, `pause_menu.gd`, `game_over.gd`, `ui_kit.gd`
  - 이펙트·음악: `assets/vfx/hit_*|kill_*`, `src/audio/music.gd`, `tools/audio/make_music.py`
- **v4 (027–030, `design/combat-v4.md`):** 영웅 에너지·재고용(`meta_progress.gd` hero_energy, Kind.HIRE), 스킬 수동(`hud.gd` 영웅 버튼), 상점·아이템 8종(`src/items/`, `assets/data/items/`), 좀비 9종·적 ×1.25(`src/enemies/enemy_shot.gd`). §5: 정비 화면 3탭(`service_screen.gd`, Main `_pay_gold` 판 골드 먼저), 무기고 페이지 3개(`armory_screen.gd` `_page`), 영웅 7명(도적·서리 궁수·뇌전 술사·성직자 추가, `skill_heal`)
- **도구:** `tools/sprites/make_sprites.py`, `tools/audio/import_plinkfx.py`(효과음; `make_sfx.py`는 옛 것), `tools/balance/sim.py`, pixelfx(`tools/pixelfx/` 5294518)
- **릴리스:** `tools/release.sh`, `tools/releases/make_index.py`, `tools/serve-releases.sh`, 원본 `production/releases/versions.json`

## 2. 확정된 아키텍처 규칙
- Godot 4.7.2, GDScript, Compatibility, 720x1280 세로, `canvas_items`/`keep`, nearest.
- 게임 수치는 데이터: `src/config/game_config.gd`(export 기본값) + `assets/data/*.tres`. 보스 체력 성장 1.07, `wave_count_growth` 1.7, 스테이지 길이는 `boss_wave_interval`(5, sim.py가 읽으므로 이름 유지).
- 고용은 기존 UNLOCK 아이템(unlock_id = 영웅 id)으로 처리해 세이브 형식 유지. 저장은 버전별 `save-v<버전>.json`.
- 판 안 성장(테크 랭크·서브 칸·영웅 레벨)은 판마다 초기화, 골드·고용은 영구.
- 웹: 프리셋 "Web", thread off, for_mobile off; HTTPS/localhost 필요 → Tailscale serve 8060.
- 안드로이드 도구 설치됨(2026-12-04, APK는 아직 안 만듦): JDK 17 `%LOCALAPPDATA%/Programs/Java/jdk-17.0.21.1+2`, SDK `%LOCALAPPDATA%/Android/Sdk`(platform-tools, build-tools 35.0.1, android-35; NDK·CMake 없음 = Gradle/AAB 불가), 템플릿 android_*, 디버그 키 `%APPDATA%/Godot/keystores/debug.keystore`. Android 프리셋 없음.
- 파싱 확인: `--import` 후 `godot-parse-check.gd` (`--check-only` 금지). 화면 바뀐 작업은 `production/qa/evidence/`에 캡처.
- 캡처 스크립트(임시): 스크래치패드 `cap.gd` — 날아갈 수 있으니 필요하면 `tools/`로 옮길 것.
- 금지: Patch Pixel 폰트, 강제 푸시. 커밋은 릴리스 때만(사용자가 요청하면 푸시).
- 미기록: 물리 레이어 배정, 시그널 전체 구조(알려진 것: `game_ended` 인자 변경, service_screen `hero_*_requested`, living_terrain `feature_expired`).

## 3. 손볼 부분
- 실제 플레이 확인 안 됨: 보스→정비→다음 스테이지, 보스·궁수 이동, 밸런스, 음악 음량, 폰 프레임.
- 사용자 확인 필요: 마지막 튕김도 박힘(`lodge_on_last_bounce`), 근접 몬스터는 영웅을 직접 치지 않음(원거리·폭발만), 아이템 가격·영웅 에너지 소모 속도.
- `hero.gd` 회피 계수 2.0 하드코딩. 새 영웅 4명 밸런스·고용가 미확인.
- `sim.py`는 v3·v4를 반영하지 않음. 옛 화살 경로(`arrow.gd`, main `_on_enemy_arrow_shot`) 미사용 잔재. gdUnit4 미설치. 갈무리 TTF 5MB.

## 4. 다음 세션 1순위
- v4.0.0 폰 플레이 피드백: 무기 4종 손맛·수치, 성좌 별 수치·키스톤 균형(봇 점검만 함), 성좌 화면 글자 크기. 원격 v3.2.0 태그는 사용자가 강제 푸시해야 함. APK는 사용자가 원할 때 Android 프리셋 추가 후 내보내기(밸런스·아이템 가격·영웅 에너지 소모), 다음 버전에서 `sim.py` 갱신.
- 먼저 읽을 파일: `design/combat-v5-constellation.md`(As built), `production/devlog/2026-12-06.md`. 별 수치는 생성기에서 고치고 다시 실행.
