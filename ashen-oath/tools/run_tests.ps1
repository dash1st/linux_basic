# 모든 테스트를 차례로 실행하고 결과를 한 줄씩 보여준다. 실패가 있으면 종료 코드 1.
# 실행: ashen-oath 폴더에서  powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1
# Godot 경로는 GODOT 환경 변수 또는 PATH의 godot.
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$tests = @("smoke_test", "combat_test", "action_test", "content_test", "hero_test", "boss_test",
           "floor_boss_test", "meta_test", "shadow_test", "mini_test", "polish_test", "evo_test")
$failed = 0
foreach ($t in $tests) {
    $out = & $godot --headless --path . -s "res://tools/scripts/$t.gd" 2>&1 | Out-String
    $line = ($out -split "`n" | Where-Object { $_ -match "^RESULT" } | Select-Object -Last 1)
    if (-not $line) { $line = "RESULT: 실행 실패" }
    Write-Output ("{0,-16} {1}" -f $t, $line.Trim())
    if ($line -notmatch "PASS") { $failed++ }
}
$out = & $godot --headless --path . -s "res://tools/scripts/mobile_test.gd" -- --touch 2>&1 | Out-String
$line = ($out -split "`n" | Where-Object { $_ -match "^RESULT" } | Select-Object -Last 1)
Write-Output ("{0,-16} {1}" -f "mobile_test", "$line".Trim())
if ("$line" -notmatch "PASS") { $failed++ }
if ($failed -gt 0) { Write-Output "실패 $failed 개"; exit 1 } else { Write-Output "모두 통과" }
