# Run from any directory. With no arguments, run every suite.
param(
    [ValidatePattern('^(audio|empty_plot|furniture|stacking|lids|bench|family_house|plot_smoke|crafting_smoke|panel_library|countertop_clearance|shredder_feed)$')]
    [string[]] $Suite
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Suite) {
    $Suite = 'audio', 'empty_plot', 'furniture', 'stacking', 'lids', 'bench', 'family_house', 'plot_smoke', 'crafting_smoke', 'panel_library', 'countertop_clearance', 'shredder_feed'
}
$engine = $env:GODOT4
if (-not $engine) {
    $engine = Join-Path $HOME 'Downloads\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe'
    if (-not (Test-Path -LiteralPath $engine)) { $engine = 'godot' }
}
$engine = (Get-Command $engine -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
# Godot's Windows console companion forwards logs and waits for completion.
if ($engine.EndsWith('.exe') -and -not $engine.EndsWith('_console.exe')) {
    $console = $engine -replace '\.exe$', '_console.exe'
    if (Test-Path -LiteralPath $console) { $engine = $console }
}

function Invoke-SalvagerCheck([string] $Label, [string[]] $Options, [switch] $ExpectChecks) {
    # Windows PowerShell wraps native stderr in ErrorRecord objects.
    $ErrorActionPreference = 'Continue'
    $lines = @(& $engine --headless --path $root @Options 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($code -ne 0 -or ($lines -match '^\s*(SCRIPT ERROR|ERROR|FAIL):')) {
        $lines | ForEach-Object { Write-Host $_ }
        throw "$Label failed (Godot exit $code)."
    }
    if (-not $ExpectChecks) {
        Write-Host "$Label passed"
        return
    }
    $summary = @($lines -match '^\d+/\d+ passed$')
    if ($summary.Count -ne 1 -or $summary[0] -notmatch '^([1-9]\d*)/\1 passed$') {
        $lines | ForEach-Object { Write-Host $_ }
        throw "$Label did not report a complete passing run."
    }
    Write-Host "$Label $summary"
    return [int]$Matches[1]
}

Write-Host "Using $engine"
Invoke-SalvagerCheck 'Import' @('--import')
Invoke-SalvagerCheck 'Startup' @('--quit-after', '10')
$total = 0
foreach ($name in ($Suite | Select-Object -Unique)) {
    $options = if ($name -eq 'audio') { '--audio-driver', 'Dummy' } else { '--fixed-fps', '60' }
    $options += '--script', "res://tests/$($name.ToLowerInvariant()).gd"
    $total += Invoke-SalvagerCheck $name $options -ExpectChecks
}
Write-Host "Passed $total checks."
