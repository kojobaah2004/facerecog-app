@echo off
title Face Recognition System - Local Backup Launcher
cd /d "%~dp0"

echo Starting Face Recognition System on http://127.0.0.1:8000 ...
echo Keep this window open during your presentation.
echo.

REM Open the browser after a short delay while uvicorn loads best.pt
start "" cmd /c "timeout /t 4 /nobreak >nul && start http://127.0.0.1:8000"

python -m uvicorn main:app --host 127.0.0.1 --port 8000
pause
