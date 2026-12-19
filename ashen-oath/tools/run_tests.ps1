# 모든 테스트를 차례로 실행하고 결과를 한 줄씩 보여준다. 실패가 있으면 종료 코드 1.
# 실행: ashen-oath 폴더에서  powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1
# Godot 경로는 GODOT 환경 변수 또는 PATH의 godot.
# 일부만: -Only story_test,tree_test  (협동·스트레스 테스트는 건너뜀) / 시간 제한: -Limit 초
param([string[]]$Only = @(), [int]$Limit = 600)
$Only = @($Only | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })  # -File로 부르면 "a,b"가 한 글자로 들어옴
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$tests = @("smoke_test", "combat_test", "action_test", "content_test", "hero_test", "boss_test",
           "floor_boss_test", "meta_test", "shadow_test", "shadow_skills_test", "mini_test", "polish_test", "evo_test", "new_boss_test", "tree_test", "feel_test", "combo_test", "ranged_test", "oath_test", "stats_test", "terrain_test", "shop_test", "class_test", "asset_test", "difficulty_test", "boss_room_test", "forest_test", "camp_test", "lowspec_test", "feedback_0205_test", "feedback_0208_test", "feedback_0209_test", "knight_skills_test", "elementalist_skills_test", "feedback_02013_test", "android_back_test", "credits_test", "bgm_test", "card_fit_test", "ranger_skills_test", "cleric_skills_test", "cleric_chain_test", "story_test", "oath_trial_test", "weapon4_test", "deep_tree_test", "power_scale_test", "boss_specials_test", "enemy_specials_test", "calamity_test")
$failed = 0
# 테스트 기록 파일은 매번 새로: 도중에 멈춘 테스트가 남긴 해금(예: 시작 선물 카드)이 다음 테스트를 막지 않게 (2026-12-12)
$projName = ([regex]::Match([IO.File]::ReadAllText((Join-Path (Get-Location) "project.godot"), [Text.Encoding]::UTF8), 'config/name="([^"]+)"')).Groups[1].Value
$userDir = Join-Path $env:APPDATA "Godot\app_userdata\$projName"
if ($projName -and (Test-Path $userDir)) { Get-ChildItem $userDir -Filter "test_records*.cfg" | Remove-Item -ErrorAction SilentlyContinue }
# 스크립트 오류(SCRIPT ERROR)도 실패로 센다: 검사는 통과해도 매 프레임 오류가 쌓이면 웹에서 게임이 멈춘 듯 느려진다 (2026-12-06)
# 테스트 하나가 멈추면 전체가 그 자리에서 몇 시간씩 서 있었다 (2026-12-16) → 테스트마다 시간 제한, 넘기면 끄고 실패로
$limitSec = $Limit
function Test-One($name, $extra) {
    $outFile = Join-Path $env:TEMP "ashen_test_$name.out"
    $errFile = Join-Path $env:TEMP "ashen_test_$name.err"
    $argList = @("--headless", "--path", ".", "-s", "res://tools/scripts/$name.gd") + $extra
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $p = Start-Process -FilePath $godot -ArgumentList $argList -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $timedOut = -not $p.WaitForExit($limitSec * 1000)
    if ($timedOut) { & taskkill /T /F /PID $p.Id 2>&1 | Out-Null }
    $out = (Get-Content $outFile -Raw -Encoding UTF8) + "`n" + (Get-Content $errFile -Raw -Encoding UTF8)
    Remove-Item $outFile, $errFile -ErrorAction SilentlyContinue
    $line = ($out -split "`n" | Where-Object { $_ -match "^RESULT" } | Select-Object -Last 1)
    if (-not $line) { $line = if ($timedOut) { "RESULT: 시간 초과 ($limitSec 초)" } else { "RESULT: 실행 실패" } }
    $errs = ([regex]::Matches($out, "SCRIPT ERROR")).Count
    $note = if ($errs -gt 0) { "  (스크립트 오류 $errs)" } else { "" }
    $note += "  [{0:N0}초]" -f $sw.Elapsed.TotalSeconds  # 0.21.1 어느 테스트가 오래 걸리나
    Write-Host ("{0,-16} {1}{2}" -f $name, $line.Trim(), $note)
    # 실패하면 어떤 검사가 틀렸는지 같이 보여 준다
    $out -split "`n" | Where-Object { $_ -match "^FAIL" } | Select-Object -First 5 | ForEach-Object { Write-Host ("    " + $_.Trim()) }
    return ($line -match "PASS" -and $errs -eq 0)
}
if ($Only.Count -gt 0) {
    foreach ($t in $Only) { if (-not (Test-One $t @())) { $failed++ } }
    if ($failed -gt 0) { Write-Output "실패 $failed 개"; exit 1 } else { Write-Output "모두 통과" }
    exit 0
}
foreach ($t in $tests) {
    if (-not (Test-One $t @())) { $failed++ }
}
# 자동으로 오래 플레이하며 멈춤·오류 찾기 (게임 300초)
if (-not (Test-One "stress_test" @("--fixed-fps", "60", "--", "knight", "300", "3"))) { $failed++ }
if (-not (Test-One "mobile_test" @("--", "--touch"))) { $failed++ }
# 2인 협동: 테스트마다 중계 서버(포트 따로) + 손님 둘(a = 방장, b = 손님)을 함께 돌린다
$pairs = @()
$port = 8081
foreach ($ct in @("coop_test", "coop2_test", "coop3_test", "coop4_test", "coop5_test", "coop8_test", "coop9_test", "coop_rez_test")) {
    $relay = Start-Process -FilePath $godot -ArgumentList "--headless", "--path", ".", "-s", "res://tools/net/relay.gd", "--", "$port" -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    $a = Start-Job -ScriptBlock { param($g, $d, $t, $p) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/$t.gd" -- a $p 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, $ct, $port
    Start-Sleep -Seconds 4  # 방장(a)이 먼저 들어가야 한다 (백그라운드 작업은 늦게 뜬다)
    $outB = & $godot --headless --path . -s "res://tools/scripts/$ct.gd" -- b $port 2>&1 | Out-String
    $null = Wait-Job -Job $a -Timeout 200
    $outA = Receive-Job -Job $a
    Remove-Job -Job $a -Force
    Stop-Process -Id $relay.Id -Force -ErrorAction SilentlyContinue
    $pairs += ,@("$ct (a)", "$outA")
    $pairs += ,@("$ct (b)", $outB)
    # 자세한 기록은 build/test-logs/ 에 (실패했을 때 보려고)
    New-Item -ItemType Directory -Force "build/test-logs" | Out-Null
    "$outA" | Set-Content "build/test-logs/$ct-a.log" -Encoding utf8
    $outB | Set-Content "build/test-logs/$ct-b.log" -Encoding utf8
    $port += 1
}
# 방 관리: 세 사람 (a 방장, b 잠듦, c 나중에 합류) + 중계 서버 시간 초과 10초, 최대 2명 (가득 만들기)
$relay = Start-Process -FilePath $godot -ArgumentList "--headless", "--path", ".", "-s", "res://tools/net/relay.gd", "--", "$port", "10", "2" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
$jobs = @{}
foreach ($r in @("a", "b", "c")) {
    $jobs[$r] = Start-Job -ScriptBlock { param($g, $d, $p, $role) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/coop6_test.gd" -- $role $p 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, $port, $r
    Start-Sleep -Seconds 4
}
foreach ($r in @("a", "b", "c")) {
    $null = Wait-Job -Job $jobs[$r] -Timeout 200
    $out = Receive-Job -Job $jobs[$r]
    Remove-Job -Job $jobs[$r] -Force
    $pairs += ,@("coop6_test ($r)", "$out")
    "$out" | Set-Content "build/test-logs/coop6_test-$r.log" -Encoding utf8
}
Stop-Process -Id $relay.Id -Force -ErrorAction SilentlyContinue
# 4인 협동: 네 사람 (a 방장 기사, b 성직자, c 원소술사, d 그림자)
$port += 1
$relay = Start-Process -FilePath $godot -ArgumentList "--headless", "--path", ".", "-s", "res://tools/net/relay.gd", "--", "$port" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
$jobs = @{}
foreach ($r in @("a", "b", "c", "d")) {
    $jobs[$r] = Start-Job -ScriptBlock { param($g, $d, $p, $role) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/coop7_test.gd" -- $role $p 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, $port, $r
    Start-Sleep -Seconds 2
}
foreach ($r in @("a", "b", "c", "d")) {
    $null = Wait-Job -Job $jobs[$r] -Timeout 200
    $out = Receive-Job -Job $jobs[$r]
    Remove-Job -Job $jobs[$r] -Force
    $pairs += ,@("coop7_test ($r)", "$out")
    "$out" | Set-Content "build/test-logs/coop7_test-$r.log" -Encoding utf8
}
Stop-Process -Id $relay.Id -Force -ErrorAction SilentlyContinue
# 0.20.5 같은 와이파이: 중계 서버 없이 a가 방(서버)을 열고 b가 붙는다
$a = Start-Job -ScriptBlock { param($g, $d, $p) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/lan_test.gd" -- a $p 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, 8095
Start-Sleep -Seconds 4
$outB = & $godot --headless --path . -s "res://tools/scripts/lan_test.gd" -- b 8095 2>&1 | Out-String
$null = Wait-Job -Job $a -Timeout 120
$outA = Receive-Job -Job $a
Remove-Job -Job $a -Force
$pairs += ,@("lan_test (a)", "$outA")
$pairs += ,@("lan_test (b)", $outB)
"$outA" | Set-Content "build/test-logs/lan_test-a.log" -Encoding utf8
$outB | Set-Content "build/test-logs/lan_test-b.log" -Encoding utf8
# 0.20.6 협동 전송 최적화 (적 상태 압축·먼 적 빼기·죽은 적만 연기·손님 화면 예측)
$a = Start-Job -ScriptBlock { param($g, $d, $p) Set-Location $d; & $g --headless --path . -s "res://tools/scripts/netperf_test.gd" -- a $p 2>&1 | Out-String } -ArgumentList $godot, (Get-Location).Path, 8097
Start-Sleep -Seconds 4
$outB = & $godot --headless --path . -s "res://tools/scripts/netperf_test.gd" -- b 8097 2>&1 | Out-String
$null = Wait-Job -Job $a -Timeout 120
$outA = Receive-Job -Job $a
Remove-Job -Job $a -Force
$pairs += ,@("netperf_test (a)", "$outA")
$pairs += ,@("netperf_test (b)", $outB)
"$outA" | Set-Content "build/test-logs/netperf_test-a.log" -Encoding utf8
$outB | Set-Content "build/test-logs/netperf_test-b.log" -Encoding utf8
foreach ($pair in $pairs) {
    $line = ($pair[1] -split "`n" | Where-Object { $_ -match "RESULT" } | Select-Object -Last 1)
    if (-not $line) { $line = "RESULT: 실행 실패" }
    $errs = ([regex]::Matches($pair[1], "SCRIPT ERROR")).Count
    Write-Host ("{0,-16} {1}{2}" -f $pair[0], "$line".Trim(), $(if ($errs -gt 0) { "  (스크립트 오류 $errs)" } else { "" }))
    if ("$line" -notmatch "PASS" -or $errs -gt 0) { $failed++ }
}
if ($failed -gt 0) { Write-Output "실패 $failed 개"; exit 1 } else { Write-Output "모두 통과" }
