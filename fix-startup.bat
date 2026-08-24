@echo off
REM ═══════════════════════════════════════════════════════════
REM  Finds and removes whatever still tries to launch the deleted
REM  auto-deploy-hidden.vbs at Windows startup.
REM  Checks: both Startup folders, registry Run keys, Task Scheduler.
REM  Writes everything found to fix-startup-result.txt
REM ═══════════════════════════════════════════════════════════
title Fix Startup Error

cd /d "%~dp0"
set OUT=%~dp0fix-startup-result.txt
set U_STARTUP=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup
set A_STARTUP=%ProgramData%\Microsoft\Windows\Start Menu\Programs\Startup

echo ===== fix-startup run %DATE% %TIME:~0,8% =====>"%OUT%"

echo.>>"%OUT%"
echo --- [1] USER Startup folder --->>"%OUT%"
dir /b "%U_STARTUP%" >>"%OUT%" 2>&1
del /f /q "%U_STARTUP%\*SSO*.lnk" >nul 2>&1
del /f /q "%U_STARTUP%\*auto-deploy*" >nul 2>&1

echo.>>"%OUT%"
echo --- [2] ALL-USERS Startup folder --->>"%OUT%"
dir /b "%A_STARTUP%" >>"%OUT%" 2>&1
del /f /q "%A_STARTUP%\*SSO*.lnk" >nul 2>&1
del /f /q "%A_STARTUP%\*auto-deploy*" >nul 2>&1

echo.>>"%OUT%"
echo --- [3] Registry Run keys (HKCU) --->>"%OUT%"
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo --- [4] Registry Run keys (HKLM) --->>"%OUT%"
reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Run" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo --- [5] Removing any Run entry that mentions auto-deploy --->>"%OUT%"
for /f "tokens=1,*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" 2^>nul ^| findstr /i "auto-deploy SSO"') do (
  echo Deleting HKCU Run value: %%A>>"%OUT%"
  reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "%%A" /f >>"%OUT%" 2>&1
)

echo.>>"%OUT%"
echo --- [6] Scheduled tasks mentioning auto-deploy / SSO --->>"%OUT%"
schtasks /query /fo LIST 2>nul | findstr /i "auto-deploy SSO-Auto SSO Auto" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo --- [7] Windows 'restart apps after sign-in' --->>"%OUT%"
echo If nothing above was found, the popup comes from Windows restoring>>"%OUT%"
echo apps that were running at shutdown. Turn it off here:>>"%OUT%"
echo   Settings ^> Accounts ^> Sign-in options ^>>>"%OUT%"
echo   "Automatically save my restartable apps and restart them when I sign back in" = OFF>>"%OUT%"

echo.>>"%OUT%"
echo DONE>>"%OUT%"

cls
echo ============================================
echo  Startup cleanup finished.
echo ============================================
echo.
type "%OUT%"
echo.
pause
