@echo off
title SSO Auto-Deploy Watcher
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0auto-deploy.ps1"
pause
