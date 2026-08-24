@echo off
REM Removes the leftover Startup shortcut that points to the deleted
REM auto-deploy-hidden.vbs (cause of the "Can not find script file" popup).
title Fix Startup Error

cd /d "%~dp0"
set OUT=%~dp0fix-startup-result.txt
set STARTUP=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup

echo ===== fix-startup run at %DATE% %TIME:~0,8% =====>"%OUT%"
echo Startup folder: %STARTUP%>>"%OUT%"
echo.>>"%OUT%"
echo --- BEFORE --->>"%OUT%"
dir /b "%STARTUP%" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo --- DELETING entries that reference auto-deploy ---.>>"%OUT%"
del /f /q "%STARTUP%\SSO Auto-Deploy.lnk" >>"%OUT%" 2>&1
del /f /q "%STARTUP%\auto-deploy*.lnk" >>"%OUT%" 2>&1
del /f /q "%STARTUP%\*SSO*.lnk" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo --- AFTER --->>"%OUT%"
dir /b "%STARTUP%" >>"%OUT%" 2>&1

echo.>>"%OUT%"
echo DONE>>"%OUT%"

echo ============================================
echo  Startup entry cleanup finished.
echo  Result written to: fix-startup-result.txt
echo ============================================
echo.
echo Contents:
type "%OUT%"
echo.
pause
