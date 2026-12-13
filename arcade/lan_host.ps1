# 잿빛 던전 "같은 와이파이" 방장: 이 PC에서 게임을 창으로 띄운다 (브라우저는 서버가 될 수 없어서 방장은 PC·앱).
#   powershell -ExecutionPolicy Bypass -File arcade/lan_host.ps1
# 게임에서: 함께하기 → 오른쪽 위 "같은 와이파이" → 방 만들기 → 화면의 초대 코드를 친구에게.
# 같은 와이파이의 휴대폰은 아래 http 주소로 열고(https 주소는 브라우저가 막음) 함께하기 → 같은 와이파이 → 코드 → 참가.
# 처음 방을 만들 때 Windows 방화벽이 Godot을 허용할지 물으면 "개인 네트워크"를 허용해야 휴대폰이 붙는다.
$repo = Split-Path $PSScriptRoot -Parent
$godot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = "godot" }
$ip = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -like "192.168.*" -or $_.IPAddress -like "10.*" } | Select-Object -First 1).IPAddress
Start-Process -FilePath $godot -ArgumentList "--path", "`"$repo\ashen-oath`""
if ($ip) {
  Write-Output "휴대폰(같은 와이파이)에서 열 주소: http://${ip}:8060/   (허브가 켜져 있어야 함: arcade/serve.ps1)"
} else {
  Write-Output "와이파이 주소를 찾지 못했습니다 — 와이파이에 연결돼 있나요?"
}
