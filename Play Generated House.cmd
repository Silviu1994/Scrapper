@echo off
setlocal
set "SCRAPPER_GENERATED_SIZE="
choice /C SML /N /M "[S] Small  [M] Medium  [L] Large: "
if errorlevel 255 exit /b 1
if errorlevel 3 set "SCRAPPER_GENERATED_SIZE=large"
if not defined SCRAPPER_GENERATED_SIZE if errorlevel 2 set "SCRAPPER_GENERATED_SIZE=medium"
if not defined SCRAPPER_GENERATED_SIZE if errorlevel 1 set "SCRAPPER_GENERATED_SIZE=small"
if not defined SCRAPPER_GENERATED_SIZE exit /b 1
set "SCRAPPER_GENERATED_PLAY=%~dp0Play.cmd"
powershell -NoProfile -Command "$seed = 0L; do { $entry = Read-Host 'Seed (press Enter for a random house)'; if ([string]::IsNullOrWhiteSpace($entry)) { $seed = Get-Random -Minimum 0 -Maximum 2147483647; break }; if ([long]::TryParse($entry, [ref]$seed)) { break }; Write-Host 'Enter a whole number or leave it blank.' } while ($true); Write-Host ('Playing {0} house, seed {1}' -f $env:SCRAPPER_GENERATED_SIZE, $seed); & $env:SCRAPPER_GENERATED_PLAY '--' ('--generated-house={0}:{1}' -f $env:SCRAPPER_GENERATED_SIZE, $seed); exit $LASTEXITCODE"
exit /b %errorlevel%
