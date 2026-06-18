@echo off
setlocal
cd /d "%~dp0\.."
powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0publish_tester_release_gui.ps1" %*
set "GUI_EXIT=%ERRORLEVEL%"
echo.
if not "%GUI_EXIT%"=="0" (
  echo Tester release GUI failed to start or hit a launcher error. Code %GUI_EXIT%.
  echo Release-step failures stay inside the GUI log and should not show this message.
  echo Review the message above. This window will stay open.
  pause
)
exit /b %GUI_EXIT%
