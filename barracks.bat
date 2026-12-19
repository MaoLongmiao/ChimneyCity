@echo off
setlocal
call "%~dp0build.bat"
if errorlevel 1 (
  pause
  exit /b 1
)
start "" "D:\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe" --path "%~dp0." -- --barracks
