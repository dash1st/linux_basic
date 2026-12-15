# 구글 플레이 "업로드 키" 만들기 (한 번만). 비밀번호는 keytool이 직접 물어본다 — 이 스크립트는 비밀번호를 보거나 저장하지 않는다.
# 만든 파일은 저장소 밖 %USERPROFILE%\.ashen-oath\upload.keystore 에 둔다 (절대 커밋·공유 금지, 따로 백업).
# 쓰는 법:  powershell -ExecutionPolicy Bypass -File tools\play\make_upload_key.ps1
$ErrorActionPreference = "Stop"
$jdk = "$env:LOCALAPPDATA\Programs\Java\jdk-17.0.21.1+2"
$keytool = Join-Path $jdk "bin\keytool.exe"
if (-not (Test-Path $keytool)) { throw "keytool을 찾지 못했습니다: $keytool" }
$dir = Join-Path $env:USERPROFILE ".ashen-oath"
New-Item -ItemType Directory -Force $dir | Out-Null
$ks = Join-Path $dir "upload.keystore"
if (Test-Path $ks) { Write-Host "이미 있습니다: $ks (덮어쓰지 않음)"; exit 0 }
Write-Host "업로드 키를 만듭니다. 비밀번호(6자 이상)와 이름 등을 물어보면 답하세요. 비밀번호는 꼭 따로 적어 두세요."
& $keytool -genkeypair -v -keystore $ks -alias upload -keyalg RSA -keysize 2048 -validity 10000
if ($LASTEXITCODE -ne 0) { throw "keytool 실패" }
Write-Host ""
Write-Host "완료: $ks"
Write-Host "이 파일과 비밀번호를 잃어버리면 Play Console에서 업로드 키 재설정을 요청해야 합니다. USB 등에 백업해 두세요."
