# Run from any directory. With no arguments, run every suite.
# -Changed runs only the suites that the uncommitted files need (see affected.ps1), never all of them.
param(
    [ValidatePattern('^(audio|empty_plot|furniture|stacking|lids|bench|family_house|pipes|street|plot_smoke|appliance_smoke|crafting_smoke|panel_library|countertop_clearance|shredder_feed|car|ladder|contract|mechanic_view|selling|tool_shop|key_bar|smelter|truck|ramp|radio|cart|throwing|lift|mining_truck|tall_hall|truck_garage|generated_houses|kept_parts|seat|depot|game_start|round_trip|climbing|demo_job|compactor|screws|menu|moving_in)$')]
    [string[]] $Suite,
    [switch] $Changed
)

$ErrorActionPreference = 'Stop'
$pieces = @()
$root = Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'affected_check.ps1')
if ($Changed) {
    if ($Suite) { throw 'Use -Changed or -Suite, not both.' }
    $status = @(git -C $root -c core.quotepath=false status --porcelain --untracked-files=all --no-renames)
    if ($LASTEXITCODE -ne 0) { throw 'Could not ask Git what changed.' }
    $files = @($status | ForEach-Object { $_.Substring(3).Trim('"') })
    $chosen = @()
    if ($files) { $chosen = @(& (Join-Path $PSScriptRoot 'affected.ps1') -Files $files) }
    if ($chosen) {
        Write-Host "Changed files need: $($chosen -join ', ')"
        # Shared code with no suite of its own is tried in the testing mode, on a simple object.
        $pieces = @($chosen -like 'testing:*' -replace '^testing:')
        $named = @($chosen -notlike 'testing:*')
        if ($named) { $Suite = $named }
    } else { Write-Host 'No changed file needs a suite.' }
} elseif (-not $Suite) {
    $Suite = 'audio', 'empty_plot', 'furniture', 'stacking', 'lids', 'bench', 'family_house', 'pipes', 'street', 'plot_smoke', 'appliance_smoke', 'crafting_smoke', 'panel_library', 'countertop_clearance', 'shredder_feed', 'car', 'ladder', 'contract', 'mechanic_view', 'selling', 'tool_shop', 'key_bar', 'smelter', 'truck', 'ramp', 'radio', 'cart', 'throwing', 'lift', 'mining_truck', 'tall_hall', 'kept_parts', 'seat', 'depot', 'game_start', 'round_trip', 'climbing', 'demo_job', 'compactor', 'screws', 'menu', 'moving_in'
    $pieces += 'truck_garage', 'generated_houses'
} else {
    $pieces += @($Suite | Where-Object { $_ -in 'truck_garage', 'generated_houses' })
    $Suite = @($Suite | Where-Object { $_ -notin 'truck_garage', 'generated_houses' })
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
Invoke-SalvagerCheck 'Startup behind Play' @('res://scenes/plot.tscn', '--quit-after', '10')
$total = 0
if ($pieces) {
    # The full map and the large house each need their own yard.
    $sets = @()
    foreach ($whole in @('truck_garage', 'house_doors', 'generated_houses')) {
        if ($pieces -contains $whole) {
            $sets += $whole
            $pieces = @($pieces -ne $whole)
        }
    }
    if ($pieces) { $sets += ($pieces -join ',') }
    foreach ($set in $sets) {
        $options = '--fixed-fps', '60', '--script', 'res://tests/testing_mode.gd', '--', '--pieces', $set
        $total += Invoke-SalvagerCheck "testing $set" $options -ExpectChecks
    }
}
foreach ($name in ($Suite | Select-Object -Unique | Where-Object { $_ })) {
    $options = if ($name -eq 'audio') { '--audio-driver', 'Dummy' } else { '--fixed-fps', '60' }
    $options += '--script', "res://tests/$($name.ToLowerInvariant()).gd"
    $total += Invoke-SalvagerCheck $name $options -ExpectChecks
}
Write-Host "Passed $total checks."
