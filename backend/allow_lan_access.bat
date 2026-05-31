@echo off
REM Allow phones on the same WiFi to reach the auth API (port 5984). Run as Administrator once.
net session >nul 2>&1
if %ERRORLEVEL% neq 0 (
    echo Please right-click and Run as administrator.
    pause
    exit /b 1
)

netsh advfirewall firewall delete rule name="TAF-METAR Auth 5984" >nul 2>&1
netsh advfirewall firewall add rule name="TAF-METAR Auth 5984" dir=in action=allow protocol=TCP localport=5984 profile=private,domain
if errorlevel 1 (
    echo [FAIL] Could not add firewall rule.
    pause
    exit /b 1
)

echo [OK] Inbound TCP 5984 allowed on private/domain networks.
echo Keep backend\run.bat running. Phone must use WiFi IP from ipconfig, e.g. http://192.168.1.23:5984
pause
