@echo off
rem Drop a folder (or font files) onto this file to convert OTF to TTF with FontForge
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\convert_otf.ps1" %*
pause
