@echo off
setlocal EnableExtensions
cd /d "%~dp0.."

set "FLUTTER_BIN=D:\Flutter_SDK\flutter_windows_3.44.0-stable\flutter\bin"
if exist "%FLUTTER_BIN%\flutter.bat" (
  set "PATH=%FLUTTER_BIN%;%PATH%"
)

where flutter >nul 2>&1
if errorlevel 1 (
  echo [ERROR] Flutter not found. Add to User Path:
  echo   D:\Flutter_SDK\flutter_windows_3.44.0-stable\flutter\bin
  echo Or in PowerShell first run:
  echo   $env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
  pause
  exit /b 1
)

cd mobile
if not exist "android\app\build.gradle.kts" if not exist "android\app\build.gradle" (
  echo Creating Flutter Android project files...
  call flutter create --project-name taf_metar_mobile --org com.tafmetar .
)

call flutter pub get
if errorlevel 1 (
  echo [ERROR] flutter pub get failed
  pause
  exit /b 1
)

echo.
echo [OK] Dependencies ready.
echo.
echo Start an Android device, then:
echo   cd E:\taf-metar-mobile\mobile
echo   flutter devices
echo   flutter run
echo.
echo Android Studio - Device Manager - Create/start emulator
echo Or USB phone with USB debugging enabled
echo Or build APK: flutter build apk --release
pause
