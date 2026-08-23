@echo off
setlocal
cd /d "%~dp0"
title Install SSO Auto-Deploy

echo ============================================
echo  Install SSO Auto-Deploy  (one time only)
echo ============================================
echo.

REM -- 0. Check git is available -------------------------------
git --version >nul 2>&1
if errorlevel 1 (
  echo ERROR: git not found. Install Git for Windows first:
  echo        https://git-scm.com/download/win
  echo.
  pause
  exit /b 1
)

REM -- 1. Verify GitHub credentials by doing the pending push ---
echo [1/3] Testing GitHub push (uses your saved credentials)...
git pull --rebase origin main
git push origin main
if errorlevel 1 (
  echo.
  echo ERROR: Push failed.
  echo   - If a login window appeared, complete it and run this file again.
  echo   - Otherwise check your internet connection.
  echo.
  pause
  exit /b 1
)
echo   OK - push works.
echo.

REM -- 2. Register watcher to start at Windows login ------------
echo [2/3] Adding watcher to Windows Startup...
set STARTUP=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup
set LNK=%STARTUP%\SSO Auto-Deploy.lnk

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$s=(New-Object -ComObject WScript.Shell).CreateShortcut('%LNK%');" ^
  "$s.TargetPath='wscript.exe';" ^
  "$s.Arguments='\"%~dp0auto-deploy-hidden.vbs\"';" ^
  "$s.WorkingDirectory='%~dp0';" ^
  "$s.Description='SSO Running Challenge auto-deploy watcher';" ^
  "$s.Save()"

if exist "%LNK%" (echo   OK - will start automatically at login.) else (echo   WARNING: could not create startup shortcut.)
echo.

REM -- 3. Start it right now (hidden) ---------------------------
echo [3/3] Starting watcher now...
wscript.exe "%~dp0auto-deploy-hidden.vbs"
echo   OK - running in background (no window).
echo.

echo ============================================
echo  Done. From now on everything deploys
echo  automatically within ~20 seconds.
echo.
echo  Check status : auto-deploy.log
echo  Stop watcher : stop-autodeploy.bat
echo ============================================
echo.
pause
