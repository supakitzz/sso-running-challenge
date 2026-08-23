@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ========================================
echo  SSO Running Challenge - Deploy
echo ========================================
echo.

REM -- 1. Commit any uncommitted local changes ----------------
git diff --quiet && git diff --cached --quiet
if errorlevel 1 (
  echo [1/4] Committing local changes...
  git add -A
  git commit -m "Update: %DATE% %TIME:~0,5%"
) else (
  echo [1/4] No new file changes to commit.
)
echo.

REM -- 2. Sync with remote (rebase to avoid conflicts) --------
echo [2/4] Syncing with GitHub...
git pull --rebase origin main
if errorlevel 1 (
  echo.
  echo ERROR: Sync failed - resolve conflicts manually, then re-run.
  pause
  exit /b 1
)
echo.

REM -- 3. Push -----------------------------------------------
echo [3/4] Pushing to GitHub...
git push origin main
if errorlevel 1 (
  echo.
  echo ERROR: Push failed. Check internet connection or GitHub credentials.
  pause
  exit /b 1
)
echo.
echo Push complete!  https://supakitzz.github.io/sso-running-challenge/
echo (GitHub Pages takes ~1 minute to rebuild)
echo.

REM -- 4. Local backup ---------------------------------------
echo [4/4] Creating local backup...
set BACKUP_DIR=%~dp0_backups
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

set DT=%DATE:~-4%%DATE:~3,2%%DATE:~0,2%_%TIME:~0,2%%TIME:~3,2%
set DT=%DT: =0%
set BACKUP_FILE=%BACKUP_DIR%\backup_%DT%

mkdir "%BACKUP_FILE%" 2>nul
copy "%~dp0index.html" "%BACKUP_FILE%\" >nul
copy "%~dp0Code.gs"    "%BACKUP_FILE%\" >nul
copy "%~dp0SETUP.md"   "%BACKUP_FILE%\" >nul
echo Backup: %BACKUP_FILE%

REM -- keep only newest 10 backups ---------------------------
set COUNT=0
for /d %%D in ("%BACKUP_DIR%\backup_*") do set /a COUNT+=1
if !COUNT! GTR 10 (
  for /f "skip=10 delims=" %%D in ('dir /b /ad /o-n "%BACKUP_DIR%\backup_*"') do (
    rmdir /s /q "%BACKUP_DIR%\%%D"
  )
)

echo.
echo ========================================
echo  Done! Deployed + backed up.
echo ========================================
echo.
pause
