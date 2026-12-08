@echo off
rem Copy Japanese fonts bundled with Windows into fonts\windows
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\collect_windows_fonts.ps1"
pause
