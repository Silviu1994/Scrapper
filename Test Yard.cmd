@echo off
setlocal
echo Click each fastener once with the matching tool, or select Auto with 0.
choice /C CW /N /M "[C] Clean  [W] Weathered: "
if errorlevel 255 exit /b 1
if errorlevel 2 (
    call "%~dp0Play.cmd" -- --test-yard=weathered
    exit /b
)
if errorlevel 1 call "%~dp0Play.cmd" -- --test-yard=clean
