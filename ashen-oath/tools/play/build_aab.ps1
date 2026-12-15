# 구글 플레이용 AAB 만들기 (릴리스 서명). 비밀번호는 실행할 때 직접 넣는다 (화면에 안 보이고 저장도 안 함).
# 쓰는 법:  powershell -ExecutionPolicy Bypass -File tools\play\build_aab.ps1 -Version 0.20.15 -Code 2015
#   Version = 사람이 보는 버전, Code = 올릴 때마다 반드시 커지는 정수 (Play가 같은 번호를 거부)
param(
  [Parameter(Mandatory = $true)][string]$Version,
  [Parameter(Mandatory = $true)][int]$Code
)
$ErrorActionPreference = "Stop"
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$godot = if ($env:GODOT) { $env:GODOT } else { "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" }
$ks = Join-Path $env:USERPROFILE ".ashen-oath\upload.keystore"
if (-not (Test-Path $ks)) { throw "업로드 키가 없습니다. 먼저 tools\play\make_upload_key.ps1 을 실행하세요." }

# 버전을 두 내보내기 설정(APK·Play)과 project.godot에 적는다
$presets = Join-Path $root "export_presets.cfg"
(Get-Content $presets -Raw -Encoding UTF8) -replace 'version/code=\d+', "version/code=$Code" -replace 'version/name="[^"]*"', "version/name=`"$Version`"" |
  Set-Content $presets -Encoding UTF8 -NoNewline
$proj = Join-Path $root "project.godot"
(Get-Content $proj -Raw -Encoding UTF8) -replace 'config/version="[^"]*"', "config/version=`"$Version`"" | Set-Content $proj -Encoding UTF8 -NoNewline

# 안드로이드 빌드 템플릿 (처음 한 번: res://android/build 를 만든다)
if (-not (Test-Path (Join-Path $root "android\build\build.gradle"))) {
  & $godot --headless --path $root --install-android-build-template | Out-Host
}

$sec = Read-Host "업로드 키 비밀번호" -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $ks
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "upload"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $plain
try {
  New-Item -ItemType Directory -Force (Join-Path $root "build\play") | Out-Null
  $out = Join-Path $root "build\play\ashen-oath-$Version.aab"
  & $godot --headless --path $root --export-release "Android Play" $out | Out-Host
  if (-not (Test-Path $out)) { throw "AAB를 만들지 못했습니다 (위 로그 확인)" }
  Write-Host ""
  Write-Host "완료: $out  ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"
  Write-Host "Play Console → 테스트 및 출시 → (비공개 테스트) → 새 버전 만들기 → 이 파일을 올리세요."
} finally {
  Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
  $plain = $null
}
