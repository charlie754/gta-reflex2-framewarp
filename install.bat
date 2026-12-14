@echo off
REM One-click install: NVIDIA Reflex 2 Frame Warp for GTA (VODKA layer).
REM Verifies the runtime hash, copies nvngx_latewarp.dll into VODKA's dlss folder,
REM sets LARP_FRAME_WARP_WITH_FG=1 and turns frame_warp = on in settings.ini.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup-framewarp.ps1"
echo.
pause