@echo off
setlocal
set SCRIPT_DIR=%~dp0
py -3 "%SCRIPT_DIR%codex_maintenance.py" %*
set EXIT_CODE=%ERRORLEVEL%
echo.
if %EXIT_CODE% NEQ 0 (
  echo Codex maintenance finished with errors. Exit code: %EXIT_CODE%
) else (
  echo Codex maintenance finished successfully.
)
echo Reports are printed above. This window will stay open so you can read any errors.
pause
exit /b %EXIT_CODE%
