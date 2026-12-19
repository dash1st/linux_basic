<!-- PROTOTYPE - NOT FOR PRODUCTION -->
# 별빛 러너 — 인계 문서 (2026-12-13, 클라우드 세션 → 데스크탑 세션)

## 무엇인가
- 원터치 러너 브라우저 게임. 잿빛 던전의 영웅(지금은 방패기사)이 등불 요정과 함께 밤 지붕을 달리며 굴뚝·까마귀·틈을 피하고 별을 모은다.
- 조작: 탭 점프 / 길게 누르면 높이 / 공중 탭 2단 점프 (PC: Space, ↑, W).
- 순수 HTML + Canvas 2D + JS, 빌드 과정 없음. `index.html`을 열면 실행된다.

## 파일 (저장소 `dash1st/linux_basic`, 브랜치 `claude/game-dev-setup-wmquoc`)
| 파일 | 내용 |
|---|---|
| `my-game/prototypes/star-runner/index.html` | 게임 본체 + 랭킹 코드 |
| `my-game/prototypes/star-runner/config.js` | 모든 튜닝 값 (`window.CONFIG`, value/min/max/step) |
| `my-game/prototypes/star-runner/brief.md` | 기획 요약 |
| `arcade/server.py` | 게임 목록 서버: 정적 파일 + 랭킹 API |
| `arcade/serve.ps1` | 게임 연결(junction) 만들고 server.py를 8060 포트로 띄움 |
| `arcade/index.html` | 게임 목록 페이지. 별빛 러너 카드에 [데스크탑] [claude.ai] 버튼 |

## 실행되는 곳 두 군데 (랭킹은 서로 따로)
1. **claude.ai 링크**: https://claude.ai/artifact/Aq2ZDfHs8KxTcK58eM2xni
   - 랭킹 저장소: claude.ai 아티팩트 db, `scores/<사용자 id>` 문서 하나에 `{entries: {이름키: {nick, best, stars, at}}, best, at}` (이름별 기록). 예전 `{nick, best}` 문서도 읽는다. 순위는 화면에서 모든 문서를 읽어 매긴다.
   - 규칙: 모두 읽기, 각자 자기 문서만 쓰기. 공개 링크·보기 권한 사용자는 볼 수만 있음 (개인 요금제 제한). 편집자로 초대해야 기록 등록 가능.
   - 이 링크를 고치는 것은 claude.ai 아티팩트 게시 도구가 있는 세션에서만 된다. 데스크탑 세션에서 `index.html`을 고친 뒤 claude.ai 링크에도 반영하려면 그 기능이 있는 세션에서 다시 게시해야 한다.
2. **데스크탑 게임 목록 서버**: http://localhost:8060/star-runner/ (휴대폰: https://lg-sean.tailfc29e8.ts.net/star-runner/, Tailscale 기기만)
   - `arcade/serve.ps1`이 `arcade/star-runner` → `my-game/prototypes/star-runner` 연결을 만든다 (늘 최신 파일).
   - 랭킹 API: `GET /api/scores?game=star-runner&nick=<이름>&limit=<1~100>`, `POST /api/scores {game, nick, score, stars}`.
   - 점수 파일: `arcade/data/scores.json` (커밋 안 함, 지우면 초기화). 기록은 **닉네임별** 한 줄(대소문자·띄어쓰기 무시). 같은 이름이면 기기가 달라도 한 줄, 다른 이름이면 새 줄.
- 게임은 `window.claude`가 있으면 claude.ai 랭킹, http로 열리면 서버 랭킹, 파일로 열면 "랭킹 없음" 안내.
- 개인 최고 기록은 브라우저 localStorage에 이름별(`starRunnerBest:<이름>`), 닉네임은 `starRunnerNick`.
- 시작·게임오버 카드의 "전체 랭킹 100위 보기" → 게임 안 전체 화면 TOP 100.

## 지금까지 한 일
1. Claude Code Game Studios 템플릿을 `my-game/`에 설치하고, Web 방식으로 별빛 러너 제작.
2. 버그 수정: 숨겨진 게임오버 카드가 탭을 막던 문제, 세로 화면에서 앞이 거의 안 보이던 문제(최소 460유닛 가로로 보이게 확대), 한글 깨짐(charset, 데스크탑 세션이 수정).
3. 랭킹 TOP 10 + 닉네임 (claude.ai 쪽).
4. 데스크탑 서버 랭킹: `python -m http.server`를 `arcade/server.py`로 교체.
5. 게임 목록 페이지에 claude.ai 링크 버튼 추가.
- 확인: 헤드리스 Chromium(휴대폰 크기)으로 플레이, 오류 없음. 서버 랭킹은 클라우드에서 server.py를 띄워 등록·표시·덮어쓰기 방지·잘못된 요청 거절까지 확인.

## 2026-12-13 데스크탑 세션
- 서버 실행 확인 완료, 닉네임별 기록 + 전체 랭킹 100위 추가, claude.ai 링크 다시 게시. 자세한 것은 `my-game/production/devlog/2026-12-13.md`.

## 2026-12-19 1단계: 디자인·방패기사
- 그림: `assets/heroes.png`(0x72 영웅 5명), 글꼴 `assets/galmuri11.woff2`(갈무리11 줄인 것). 다시 만들기: `python my-game/prototypes/star-runner/tools/make_assets.py`(fonttools·pillow·brotli 필요). 출처 `assets/provenance.yaml`.
- 세상을 1단위 = 1픽셀 버퍼에 그린 뒤 키워서 픽셀이 한 격자. 등불 요정 조명, 방패, 돌진 특수기, 컷인.
- 영웅 데이터: index.html의 `HEROES` 배열. 나머지 4명은 잠긴 상태로 시작 화면에 보인다.
- claude.ai 링크에 올릴 때 `assets/` 파일 3개도 같이 올려야 한다.

## 아직 안 된 것 (다음 세션이 할 일)
1. ~~데스크탑에서 새 서버 실행 확인~~ (12-13 완료). 다시 띄우는 순서:
   - `git pull origin claude/game-dev-setup-wmquoc`
   - `powershell -ExecutionPolicy Bypass -File arcade/serve.ps1`
   - http://localhost:8060/api/scores?game=star-runner 에서 `{"top": ...}` JSON이 나오면 성공. 404면 예전 `http.server`가 떠 있는 것.
   - 주의: `serve.ps1`은 이미 있는 `arcade/star-runner`가 진짜 폴더면 건너뛴다(예전 복사본이 폴더로 있으면 지우거나 옮겨야 함). 예전 복사본 `my-game/build/releases/v0.1.0-star-runner`는 더 이상 연결하지 않는다.
2. 실제 휴대폰에서 두 랭킹 모두 기록 등록되는지 확인.
3. 난이도 체감 미확인. 12-19에 조금 쉽게 함(시작 속도 240, 굴뚝 45%·최대 54, 까마귀 250점부터, 판정 18x38). 조절은 `config.js`.
4. 2단계: 나머지 영웅 4명 특수기, 3단계: 별로 해금·랭킹 영웅 아이콘, 4단계: 구간 변화·보스.
