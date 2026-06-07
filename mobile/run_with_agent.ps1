# Run FlightBrief with LLM agent keys from secrets/dart_defines.json (gitignored).
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$secrets = Join-Path $PSScriptRoot "secrets\dart_defines.json"
if (-not (Test-Path $secrets)) {
  Write-Host "Missing secrets\dart_defines.json"
  Write-Host "Copy secrets\dart_defines.example.json to secrets\dart_defines.json and fill AGENT_API_KEY."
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

& $flutter run --dart-define-from-file=secrets/dart_defines.json @args
