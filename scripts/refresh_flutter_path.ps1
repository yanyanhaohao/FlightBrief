# Run in PowerShell when "flutter" is not found (refreshes PATH for this window only)
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
$flutter = "D:\Flutter_SDK\flutter_windows_3.44.0-stable\flutter\bin"
if ((Test-Path "$flutter\flutter.bat") -and ($env:Path -notlike "*$flutter*")) {
    $env:Path = "$flutter;" + $env:Path
}
Write-Host "Flutter:" -NoNewline
flutter --version
Write-Host "`nUse: cd E:\taf-metar-mobile\mobile; flutter pub get; flutter run"
