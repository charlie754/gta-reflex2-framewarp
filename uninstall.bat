@echo off
REM One-click removal: frame_warp off, DLL removed, env variable removed.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup-framewarp.ps1" -Uninstall
echo.
pause