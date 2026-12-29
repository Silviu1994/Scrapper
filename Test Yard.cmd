@echo off
setlocal
echo Click each fastener once with the matching tool, or select Auto with 0.
echo Find the small house at the far end of the rows from the washer. Bring the ladder for the roof.
echo To take off the front door, remove the porch roof panels and then the light above the door.
choice /C CW /N /M "[C] Clean  [W] Weathered: "
if errorlevel 255 exit /b 1
if errorlevel 2 (
    call "%~dp0Play.cmd" -- --test-yard=weathered
    exit /b
)
if errorlevel 1 call "%~dp0Play.cmd" -- --test-yard=clean
