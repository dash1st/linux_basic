# 잿빛 던전의 맹세 (가제, 코드명 `ashen-oath`)

> 판타지 던전 × 뱀서라이크 **액션** 서바이벌.
> 자동 무기의 쾌감 위에 **구르기 · 패링 · 직업 스킬 · 궁극기 · 상호작용**을 직접 조작하는 "두 손으로 하는 뱀서".

기존 `my-game/`(슬링 가드)과는 **별개의 새 프로젝트**입니다. 코드·에셋·세이브를 공유하지 않습니다.

## 한 줄 요약
봉인된 용이 깨어나 지하 던전이 지상을 삼키기 시작했다. 맹세를 한 모험가가 되어 층마다 몰려오는 괴물을 버티고, 층의 주인을 쓰러뜨리며 용의 둥지까지 내려간다.

## 문서 구성

변경 내역은 [CHANGELOG.md](CHANGELOG.md), 진행 상황은 [PROGRESS.md](PROGRESS.md).

| 문서 | 내용 |
|---|---|
| [design/game-brief.md](design/game-brief.md) | 콘셉트, 핵심 루프, 차별점, 타깃 |
| [design/actions.md](design/actions.md) | 4단계 액션 체계, 조작, 액션 간 연계 |
| [design/classes.md](design/classes.md) | 직업 5종 (무기·스킬·궁극기·고유 회피) |
| [design/enemies-bosses.md](design/enemies-bosses.md) | 일반·엘리트 몬스터, 층 보스 4종 |
| [design/progression.md](design/progression.md) | 판 안 성장(카드·진화·반지·소모품), 맵 상호작용, 메타 진행 |
| [design/mvp-scope.md](design/mvp-scope.md) | 첫 플레이어블 범위와 마일스톤 |
| [PROGRESS.md](PROGRESS.md) | 진행 현황 |

## 실행
Godot 4.7.2로 `ashen-oath/project.godot`를 열고 F5. 또는 `ashen-oath` 폴더에서:
```powershell
godot --path .
```
타이틀에서 직업(방패기사 / 원소술사)을 고르고 시작.

| 키 | 동작 |
|---|---|
| WASD / 방향키 | 이동 (무기는 자동 공격) |
| Space | 구르기 (무적) |
| Shift | 적 공격 직전에 누르면 패링, 누르고 있으면 막기 |
| Q / E | 돌진 / 도발 함성 |
| R | 궁극기 성벽 (분노 게이지 가득) |
| F | 상자 열기·함정 발동·제단 |
| Esc | 일시정지 |
| F3 | 디버그 정보 |

휴대폰: 화면 왼쪽을 끌어 이동, 오른쪽 아래 버튼(회피·패링·Q·E·R), 위 II 버튼으로 일시정지.

### 휴대폰에서 해보기 (웹 빌드)
```powershell
godot --headless --path . --export-release "Web" build/web/index.html
```
```powershell
python -m http.server 8765 --directory build/web
```
같은 와이파이의 휴대폰 브라우저에서 `http://<PC IP>:8765` 접속 → 가로로 들고 플레이.
PC에서 터치 모드 시험: `godot --path . -- --touch`.
안드로이드 APK: JDK 17 + Android SDK 설치 후 Godot 편집기 설정에 경로 지정 → `--export-release "Android" build/android/ashen-oath.apk`.

테스트 (`ashen-oath` 폴더에서). 한 번에 모두: `powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1` (Godot 경로는 `GODOT` 환경 변수)
```powershell
godot --headless --path . -s res://tools/scripts/smoke_test.gd
godot --headless --path . -s res://tools/scripts/combat_test.gd
godot --headless --path . -s res://tools/scripts/action_test.gd
godot --headless --path . -s res://tools/scripts/content_test.gd
godot --headless --path . -s res://tools/scripts/hero_test.gd
godot --headless --path . -s res://tools/scripts/mobile_test.gd -- --touch
godot --headless --path . -s res://tools/scripts/boss_test.gd
godot --headless --path . -s res://tools/scripts/floor_boss_test.gd
godot --headless --path . -s res://tools/scripts/meta_test.gd
godot --headless --path . -s res://tools/scripts/shadow_test.gd
godot --headless --path . -s res://tools/scripts/mini_test.gd
godot --headless --path . -s res://tools/scripts/polish_test.gd
godot --headless --path . -s res://tools/scripts/evo_test.gd
# 성능 측정
godot --headless --fixed-fps 60 --path . -s res://tools/scripts/perf_test.gd
# 수치 점검 (5분 버틴 뒤 보스 잡는 시간): --fixed-fps 60 으로 빠르게
godot --headless --fixed-fps 60 --path . -s res://tools/scripts/balance_sim.gd -- knight 1
# 3층까지 (자동 패링)
godot --headless --fixed-fps 60 --path . -s res://tools/scripts/balance_sim.gd -- knight 1 3
```
효과음 다시 만들기: `python tools/audio/gen_sfx.py`

## 폴더 구조
```
ashen-oath/
├─ design/            기획 문서
├─ production/devlog/ 개발 일지
├─ production/qa/     테스트 캡처
├─ src/               게임 코드 (Godot 4.7.2, GDScript)
├─ assets/            폰트·스프라이트·효과음·데이터
└─ tools/             테스트·제작 스크립트
```
