# 구글 플레이용 AAB 만들기 (릴리스 서명). 비밀번호는 실행할 때 직접 넣는다 (화면에 안 보이고 저장도 안 함).
# 쓰는 법:  powershell -ExecutionPolicy Bypass -File tools\play\build_aab.ps1 -Version 0.20.15 -Code 2015
#   Version = 사람이 보는 버전, Code = 올릴 때마다 반드시 커지는 정수 (Play가 같은 번호를 거부)
param(
  [Parameter(Mandatory = $true)][string]$Version,
  [Parameter(Mandatory = $true)][int]$Code,
  # 다른 키 파일을 쓸 때만 (보통은 비워 둠)
  [string]$Keystore = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$godot = if ($env:GODOT) { $env:GODOT } else { "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" }
$env:JAVA_HOME = "$env:LOCALAPPDATA\Programs\Java\jdk-17.0.21.1+2"  # gradlew --stop 에 필요
$ks = if ($Keystore) { $Keystore } else { Join-Path $env:USERPROFILE ".ashen-oath\upload.keystore" }
if (-not (Test-Path $ks)) { throw "업로드 키가 없습니다. 먼저 tools\play\make_upload_key.ps1 을 실행하세요." }

# 편집기 설정에 안드로이드 SDK·Java 경로 (이 창의 사용자 설정에 없으면 채운다 — 없으면 "SDK 경로가 잘못됨"으로 실패)
#   (SDK를 Claude 앱 안에서 설치해 둔 경우 실제 위치는 앱 전용 폴더 Packages\Claude_*\LocalCache 밑에 있다)
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
if (-not (Test-Path "$sdk\build-tools")) {
  $alt = Get-ChildItem "$env:LOCALAPPDATA\Packages" -Directory -Filter "Claude_*" -ErrorAction SilentlyContinue |
    ForEach-Object { Join-Path $_.FullName "LocalCache\Local\Android\Sdk" } | Where-Object { Test-Path "$_\build-tools" } | Select-Object -First 1
  if ($alt) { $sdk = $alt } else { throw "안드로이드 SDK를 찾지 못했습니다: $sdk" }
}
Write-Host "Android SDK: $sdk"
$env:ANDROID_HOME = $sdk
$es = Join-Path $env:APPDATA "Godot\editor_settings-4.7.tres"
if (-not (Test-Path $es)) { & $godot --headless --editor --quit 2>$null | Out-Null }
if (Test-Path $es) {
  $utf8n = New-Object System.Text.UTF8Encoding $false
  $s = [IO.File]::ReadAllText($es, $utf8n)
  $j = $env:JAVA_HOME -replace '\\', '/'
  $a = $sdk -replace '\\', '/'
  $s = $s -replace '(?m)^export/android/java_sdk_path = .*\r?\n', '' -replace '(?m)^export/android/android_sdk_path = .*\r?\n', ''
  $s = $s.TrimEnd() + "`nexport/android/java_sdk_path = `"$j`"`nexport/android/android_sdk_path = `"$a`"`n"
  [IO.File]::WriteAllText($es, $s, $utf8n)
}

# 버전을 두 내보내기 설정(APK·Play)과 project.godot에 적는다 (BOM 없는 UTF-8 — BOM이 붙으면 Godot가 설정을 못 읽음)
$utf8 = New-Object System.Text.UTF8Encoding $false
$presets = Join-Path $root "export_presets.cfg"
$t = [IO.File]::ReadAllText($presets, $utf8) -replace 'version/code=\d+', "version/code=$Code" -replace 'version/name="[^"]*"', "version/name=`"$Version`""
[IO.File]::WriteAllText($presets, $t, $utf8)
$proj = Join-Path $root "project.godot"
$t = [IO.File]::ReadAllText($proj, $utf8) -replace 'config/version="[^"]*"', "config/version=`"$Version`""
[IO.File]::WriteAllText($proj, $t, $utf8)

# 안드로이드 빌드 템플릿 (처음 한 번: res://android/build 를 만든다 — 내보내기와 같이 줘야 동작)
$extra = @()
if (-not (Test-Path (Join-Path $root "android\build\build.gradle"))) { $extra += "--install-android-build-template" }

if ($env:ASHEN_UPLOAD_KEY_PASSWORD) {
  $plain = $env:ASHEN_UPLOAD_KEY_PASSWORD  # 자동 빌드용 (평소엔 안 씀)
} else {
  $sec = Read-Host "업로드 키 비밀번호" -AsSecureString
  $plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
}
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $ks
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "upload"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $plain
try {
  New-Item -ItemType Directory -Force (Join-Path $root "build\play") | Out-Null
  $out = Join-Path $root "build\play\ashen-oath-$Version.aab"
  # Gradle 데몬이 출력을 붙잡아 끝나지 않는 일이 있어, Godot 프로세스만 기다린 뒤 데몬을 끈다
  $gargs = @("--headless", "--path", "`"$root`"") + $extra + @("--export-release", "`"Android Play`"", "`"$out`"")
  $p = Start-Process -FilePath $godot -ArgumentList $gargs -NoNewWindow -PassThru
  $p.WaitForExit()
  $gradlew = Join-Path $root "android\build\gradlew.bat"
  if (Test-Path $gradlew) { & $gradlew --stop | Out-Null }
  if (-not (Test-Path $out)) { throw "AAB를 만들지 못했습니다 (위 로그 확인)" }
  Write-Host ""
  Write-Host "완료: $out  ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"
  Write-Host "Play Console → 테스트 및 출시 → (비공개 테스트) → 새 버전 만들기 → 이 파일을 올리세요."
} finally {
  Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
  $plain = $null
}
