# 게임 목록 (허브)

내가 만든 게임 3개를 한 페이지에서 보여 준다. 게임을 누르면 단계(버전)별 목록이 나오고, 단계마다 그때의 빌드를 그대로 플레이한다.

| 게임 | 주소 | 단계 목록 원본 |
|---|---|---|
| 별빛 러너 | `/star-runner/` | `my-game/prototypes/star-runner` (1단계) |
| 슬링 가드 | `/sling-guard/` | `my-game/production/releases/versions.json` + `my-game/tools/release.sh` |
| 잿빛 던전의 맹세 | `/ashen-oath/` | `ashen-oath/production/releases/versions.json` + `ashen-oath/tools/releases/build_stages.sh` |

띄우기 (8060 포트, Tailscale serve → https://lg-sean.tailfc29e8.ts.net/ , 같은 tailnet 기기만):

    powershell -ExecutionPolicy Bypass -File arcade/serve.ps1

잿빛 던전 2인 협동: serve.ps1이 중계 서버(웹소켓 8061)도 띄운다. 휴대폰(https)은 Tailscale serve의 `/mp` 경로로 접속
(`tailscale serve --bg --set-path /mp http://127.0.0.1:8061`, 한 번만 설정하면 유지됨).

빌드 폴더는 커밋하지 않고 폴더 연결(junction)로 붙인다. 예전 슬링 가드 주소(`/v3.2.0/` 등)도 그대로 열린다.
