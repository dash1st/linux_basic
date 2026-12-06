# 모든 테스트를 차례로 실행하고 결과를 한 줄씩 보여준다. 실패가 있으면 종료 코드 1.
# 실행: ashen-oath 폴더에서  powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1
# Godot 경로는 GODOT 환경 변수 또는 PATH의 godot.
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$tests = @("smoke_test", "combat_test", "action_test", "content_test", "hero_test", "boss_test",
           "floor_boss_test", "meta_test", "shadow_test", "mini_test", "polish_test", "evo_test", "new_boss_test")
$failed = 0
# 스크립트 오류(SCRIPT ERROR)도 실패로 센다: 검사는 통과해도 매 프레임 오류가 쌓이면 웹에서 게임이 멈춘 듯 느려진다 (2026-12-06)
function Test-One($name, $extra) {
    $out = & $godot --headless --path . -s "res://tools/scripts/$name.gd" @extra 2>&1 | Out-String
    $line = ($out -split "`n" | Where-Object { $_ -match "^RESULT" } | Select-Object -Last 1)
    if (-not $line) { $line = "RESULT: 실행 실패" }
    $errs = ([regex]::Matches($out, "SCRIPT ERROR")).Count
    $note = if ($errs -gt 0) { "  (스크립트 오류 $errs)" } else { "" }
    Write-Host ("{0,-16} {1}{2}" -f $name, $line.Trim(), $note)
    return ($line -match "PASS" -and $errs -eq 0)
}
foreach ($t in $tests) {
    if (-not (Test-One $t @())) { $failed++ }
}
# 자동으로 오래 플레이하며 멈춤·오류 찾기 (게임 300초)
if (-not (Test-One "stress_test" @("--fixed-fps", "60", "--", "knight", "300", "3"))) { $failed++ }
if (-not (Test-One "mobile_test" @("--", "--touch"))) { $failed++ }
# 2인 협동: 중계 서버(8071) + 손님 둘을 함께 돌린다
$relay = Start-Process -FilePath $godot -ArgumentList "--headless", "--path", ".", "-s", "res://tools/net/relay.gd", "--", "8071" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
$pairs = @()
foreach ($ct in @("coop_test", "coop2_test")) {
    $a = Start-Job -ScriptBlock { param($g, $d, $t) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/$t.gd" -- a 8071 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, $ct
    Start-Sleep -Milliseconds 300
    $outB = & $godot --headless --path . -s "res://tools/scripts/$ct.gd" -- b 8071 2>&1 | Out-String
    $outA = Receive-Job -Job $a -Wait
    $pairs += ,@("$ct (a)", $outA)
    $pairs += ,@("$ct (b)", $outB)
    Start-Sleep -Seconds 1
}
Stop-Process -Id $relay.Id -Force -ErrorAction SilentlyContinue
foreach ($pair in $pairs) {
    $line = ($pair[1] -split "`n" | Where-Object { $_ -match "RESULT" } | Select-Object -Last 1)
    if (-not $line) { $line = "RESULT: 실행 실패" }
    $errs = ([regex]::Matches($pair[1], "SCRIPT ERROR")).Count
    Write-Host ("{0,-16} {1}{2}" -f $pair[0], "$line".Trim(), $(if ($errs -gt 0) { "  (스크립트 오류 $errs)" } else { "" }))
    if ("$line" -notmatch "PASS" -or $errs -gt 0) { $failed++ }
}
if ($failed -gt 0) { Write-Output "실패 $failed 개"; exit 1 } else { Write-Output "모두 통과" }


