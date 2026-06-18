@echo off
setlocal
cd /d "%~dp0\.."
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0export_windows_test.ps1" %*
echo.
if errorlevel 1 (
  echo Windows test export failed.
) else (
  echo Windows test export finished.
)
pause
