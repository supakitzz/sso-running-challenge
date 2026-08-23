@echo off
REM ═══════════════════════════════════════════════════════════
REM  SSO Running Challenge - Auto Deploy Watcher (pure batch)
REM  No PowerShell / VBS - works even when script hosts are blocked.
REM  Checks every 15s: commits local changes, then pushes.
REM  Log: auto-deploy.log     Stop: close this window
REM ═══════════════════════════════════════════════════════════
title SSO Auto-Deploy Watcher
cd /d "%~dp0"

echo [%DATE% %TIME:~0,8%] watcher started>>auto-deploy.log
echo ==========================================
echo  SSO Auto-Deploy Watcher - RUNNING
echo  Checks every 15 seconds.
echo  Close this window to stop.
echo ==========================================
echo.

:loop

REM -- stage everything; commit only if something is staged ----
git add -A >nul 2>&1
git diff --cached --quiet
if errorlevel 1 (
  git commit -q -m "Auto-deploy: %DATE% %TIME:~0,5%" >>auto-deploy.log 2>&1
  echo [%DATE% %TIME:~0,8%] committed local changes>>auto-deploy.log
  echo [%TIME:~0,8%] committed
)

REM -- how far ahead of GitHub are we? -------------------------
set AHEAD=0
git fetch origin --quiet >nul 2>&1
for /f %%A in ('git rev-list --count origin/main..HEAD 2^>nul') do set AHEAD=%%A

if not "%AHEAD%"=="0" (
  echo [%DATE% %TIME:~0,8%] pushing %AHEAD% commit^(s^)>>auto-deploy.log
  echo [%TIME:~0,8%] pushing %AHEAD% commit(s)...
  git pull --rebase origin main >>auto-deploy.log 2>&1
  git push origin main >>auto-deploy.log 2>&1
  if errorlevel 1 (
    echo [%DATE% %TIME:~0,8%] PUSH FAILED>>auto-deploy.log
    echo [%TIME:~0,8%] push FAILED - see auto-deploy.log
  ) else (
    echo [%DATE% %TIME:~0,8%] DEPLOYED ok>>auto-deploy.log
    echo [%TIME:~0,8%] DEPLOYED -^> https://supakitzz.github.io/sso-running-challenge/
  )
)

timeout /t 15 /nobreak >nul
goto loop
