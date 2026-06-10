# Build public release APK — no embedded LLM API key (local weather cards only unless user adds a key).
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$defines = Join-Path $PSScriptRoot "secrets\dart_defines.public.json"
if (-not (Test-Path $defines)) {
  Write-Host "Missing secrets\dart_defines.public.json"
  exit 1
}

$flutter = "D:\Flutter_SDK\flutter_windows_3.44.0-stable\flutter\bin\flutter.bat"
if (-not (Test-Path $flutter)) {
  $flutter = "flutter"
  if ($env:FLUTTER_ROOT) {
    $candidate = Join-Path $env:FLUTTER_ROOT "bin\flutter.bat"
    if (Test-Path $candidate) { $flutter = $candidate }
  }
}

Write-Host "[FlightBrief] Building PUBLIC release APK (no embedded API key)..."
& $flutter build apk --release --dart-define-from-file=secrets/dart_defines.public.json @args

$apk = Join-Path $PSScriptRoot "build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $apk) {
  $dest = Join-Path (Split-Path $PSScriptRoot -Parent) "taf-metar-mobile-release-public.apk"
  Copy-Item $apk $dest -Force
  Write-Host "[FlightBrief] Public APK ready:"
  Write-Host "  $apk"
  Write-Host "  $dest"
}
