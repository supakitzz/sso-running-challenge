@echo off
echo ========================================
echo  SSO Running Challenge - Deploy + Backup
echo ========================================
echo.

cd /d "%~dp0"

REM ── 1. PUSH TO GITHUB ──────────────────────────
echo [1/2] Pushing to GitHub...
echo.

git add index.html Code.gs SETUP.md
git commit -m "Update: %DATE% %TIME:~0,5%"
git push origin main

if %ERRORLEVEL% NEQ 0 (
  echo.
  echo ERROR: Push failed. Check your internet connection or GitHub credentials.
  pause
  exit /b 1
)

echo.
echo GitHub push complete!
echo URL: https://supakitzz.github.io/sso-running-challenge/
echo.

REM ── 2. LOCAL BACKUP ────────────────────────────
echo [2/2] Creating local backup...
echo.

set BACKUP_DIR=%~dp0_backups
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

REM Backup filename with date+time: backup_20260706_1430
set DT=%DATE:~-4%%DATE:~3,2%%DATE:~0,2%_%TIME:~0,2%%TIME:~3,2%
set DT=%DT: =0%
set BACKUP_FILE=%BACKUP_DIR%\backup_%DT%

mkdir "%BACKUP_FILE%"
copy "%~dp0index.html"  "%BACKUP_FILE%\" >nul
copy "%~dp0Code.gs"     "%BACKUP_FILE%\" >nul
copy "%~dp0SETUP.md"    "%BACKUP_FILE%\" >nul

echo Backup saved to:
echo %BACKUP_FILE%
echo.

REM ── Keep only last 10 backups ──────────────────
set COUNT=0
for /d %%D in ("%BACKUP_DIR%\backup_*") do set /a COUNT+=1
if %COUNT% GTR 10 (
  for /f "skip=10 delims=" %%D in ('dir /b /ad /o-n "%BACKUP_DIR%\backup_*"') do (
    rmdir /s /q "%BACKUP_DIR%\%%D"
  )
)

echo ========================================
echo  Done! Deployed + backed up.
echo ========================================
echo.
pause
