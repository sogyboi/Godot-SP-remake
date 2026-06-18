@echo off
cd /d "%~dp0spcode"
python -m http.server 3000
pause
