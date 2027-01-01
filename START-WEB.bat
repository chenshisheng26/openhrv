@echo off
setlocal
cd /d "%~dp0"
set PORT=8765
set URL=http://127.0.0.1:%PORT%/index.html

powershell -NoProfile -Command "try { $c=New-Object Net.Sockets.TcpClient('127.0.0.1',%PORT%); $c.Close(); exit 0 } catch { exit 1 }" >nul 2>&1
if %ERRORLEVEL% EQU 0 goto LAUNCH

echo Starting local web server at %URL% ...
echo Downloads folder: %~dp0..\downloads
if not exist "%~dp0..\downloads" mkdir "%~dp0..\downloads"
start "openhrv Web Server" /MIN powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1"

set TRIES=0
:WAIT
powershell -NoProfile -Command "try { $c=New-Object Net.Sockets.TcpClient('127.0.0.1',%PORT%); $c.Close(); exit 0 } catch { exit 1 }" >nul 2>&1
if %ERRORLEVEL% EQU 0 goto LAUNCH
set /a TRIES+=1
if %TRIES% GEQ 20 goto FAIL
ping -n 2 127.0.0.1 >nul
goto WAIT

:LAUNCH
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
  start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" "%URL%"
) else if exist "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" (
  start "" "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" "%URL%"
) else if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
  start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" "%URL%"
) else if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" (
  start "" "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" "%URL%"
) else (
  start "" "%URL%"
)
echo.
echo Opened %URL%
echo Keep the minimized "openhrv Web Server" window running while using the page.
echo Downloaded H10 files are saved to: %~dp0..\downloads
timeout /t 3 >nul
exit /b 0

:FAIL
echo.
echo [WARN] Local server did not respond. Alternative:
echo   python -m http.server %PORT% --bind 127.0.0.1
echo then open %URL% in Chrome or Edge.
pause
exit /b 1
