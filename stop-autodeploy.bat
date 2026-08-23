@echo off
setlocal
title Stop SSO Auto-Deploy

echo Stopping SSO auto-deploy watcher...
echo.

REM Kill only the powershell processes running auto-deploy.ps1
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*auto-deploy.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; 'stopped PID ' + $_.ProcessId }"

echo.
echo Also remove from Windows Startup? (so it won't run at next login)
choice /c YN /m "Remove from startup"
if errorlevel 2 goto :done
del "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\SSO Auto-Deploy.lnk" 2>nul
echo Removed from startup.

:done
echo.
echo Done.
pause
