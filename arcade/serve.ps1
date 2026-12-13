# 게임 목록(허브)을 8060 포트로 띄운다. Tailscale serve가 8060을 https://lg-sean.tailfc29e8.ts.net/ 로 내보낸다.
#   powershell -ExecutionPolicy Bypass -File arcade/serve.ps1
# 1) 각 게임의 빌드 폴더를 arcade/ 아래에 폴더 연결(junction)로 붙인다 (복사 없음, 관리자 권한 불필요)
#      star-runner  -> my-game/prototypes/star-runner        (늘 최신 별빛 러너)
#      sling-guard  -> my-game/build/releases            (슬링 가드 버전 목록)
#      ashen-oath   -> ashen-oath/build/releases          (잿빛 던전 단계 목록)
#    예전 주소(/v3.2.0/ 등)도 계속 열리도록 슬링 가드 버전 폴더를 맨 위에도 연결한다.
# 2) 8060을 쓰던 python 서버(http.server 또는 server.py)가 있으면 끄고, arcade/server.py를 띄운다
#    (창 없이, 이 창을 닫아도 계속). server.py는 정적 파일 + 랭킹 API(/api/scores), 점수는 arcade/data/scores.json.
$ErrorActionPreference = "Stop"
$arcade = $PSScriptRoot
$repo = Split-Path $arcade -Parent
$links = @{
  "star-runner" = "$repo\my-game\prototypes\star-runner"
  "sling-guard" = "$repo\my-game\build\releases"
  "ashen-oath"  = "$repo\ashen-oath\build\releases"
}
Get-ChildItem "$repo\my-game\build\releases" -Directory | Where-Object { $_.Name -like "v*" -or $_.Name -eq "preview" } |
  ForEach-Object { $links[$_.Name] = $_.FullName }

foreach ($name in $links.Keys) {
  $path = Join-Path $arcade $name
  if (Test-Path $path) {
    $item = Get-Item $path -Force
    if ($item.LinkType -ne "Junction") { Write-Output "건너뜀: $name (연결이 아닌 진짜 폴더)"; continue }
    $item.Delete()
  }
  if (Test-Path $links[$name]) {
    New-Item -ItemType Junction -Path $path -Target $links[$name] | Out-Null
    Write-Output "연결: $name -> $($links[$name])"
  } else {
    Write-Output "없음: $($links[$name]) — 빌드를 먼저 만드세요"
  }
}

# 8060의 기존 python 서버 끄기
Get-CimInstance Win32_Process -Filter "Name like 'python%'" |
  Where-Object { $_.CommandLine -match "http\.server\s+8060" -or $_.CommandLine -match "arcade[\\/]server\.py" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force; Write-Output "기존 서버 종료: $($_.ProcessId)" }

# 잿빛 던전 2인 협동 중계 서버 (웹소켓 8061, 창 없는 Godot). 이미 떠 있으면 끄고 다시
Get-CimInstance Win32_Process -Filter "Name like 'Godot%'" |
  Where-Object { $_.CommandLine -match "relay\.gd" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force; Write-Output "기존 중계 서버 종료: $($_.ProcessId)" }
$godot = $env:GODOT
if (-not $godot) { $godot = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter "Godot_v4*_console.exe" -ErrorAction SilentlyContinue | Select-Object -First 1).FullName }
if ($godot) {
  Start-Process -FilePath $godot -ArgumentList "--headless", "--path", "`"$repo\ashen-oath`"", "-s", "res://tools/net/relay.gd", "--", "8061" -WindowStyle Hidden
  Write-Output "중계 서버: ws://localhost:8061 (함께하기)"
} else {
  Write-Output "Godot를 찾지 못해 중계 서버는 띄우지 않음 (GODOT 환경 변수로 경로 지정)"
}

$py = (Get-Command python3 -ErrorAction SilentlyContinue).Source
if (-not $py) { $py = (Get-Command python).Source }
Start-Process -FilePath $py -ArgumentList "`"$arcade\server.py`"", "--port", "8060", "--bind", "0.0.0.0" -WindowStyle Hidden
Write-Output "열림: http://localhost:8060/  (휴대폰: https://lg-sean.tailfc29e8.ts.net/)"
