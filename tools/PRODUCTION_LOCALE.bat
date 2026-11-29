@echo off
cd /d "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
  python production_locale.py
) else (
  py -3 production_locale.py
)
pause
