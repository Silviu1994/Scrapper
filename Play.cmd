@echo off
setlocal
cd /d "%~dp0"
if defined GODOT4 goto launch
set "GODOT4=%USERPROFILE%\Downloads\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
if exist "%GODOT4%" goto launch
set "GODOT4=godot"
where godot >nul 2>nul
if errorlevel 1 (
    echo Open project.godot in Godot 4.6 and press F5, or set GODOT4 to the path of your Godot executable.
    pause
    exit /b 1
)
:launch
if not exist ".godot\global_script_class_cache.cfg" (
    start "" /wait "%GODOT4%" --headless --path . --import
    if errorlevel 1 exit /b 1
)
start "" "%GODOT4%" --path . %*
