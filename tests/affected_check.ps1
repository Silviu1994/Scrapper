# Checks the choice of suites. verify.ps1 runs it every time.
$ErrorActionPreference = 'Stop'
$appliance = 'appliance_smoke crafting_smoke panel_library countertop_clearance lids stacking bench audio empty_plot'
$building = 'plot_smoke family_house pipes street empty_plot'
$cases = @(
    @('', 'docs/ROUNDS.md', 'CLAUDE.md', '.claude/skills/look/SKILL.md'),
    @('furniture', 'data/objects/chair.tres', 'data/objects/components/seat_pad.tres'),
    @('empty_plot furniture', 'data/objects/bed.tres', 'scripts/salvage/device_catalog.gd', 'data/objects/standard_components.tres'),
    @($appliance, 'data/objects/microwave.tres'),
    @($appliance, 'data/objects/components/motor.tres', 'data/objects/standard_components.tres'),
    @($appliance, 'data/objects/panels/full_sheet.tres', 'scripts/salvage/oven_art.gd'),
    @($building, 'data/houses/family_house.tres'),
    @($building, 'data/objects/building_modules.tres', 'scripts/sites/asphalt.gd'),
    @('all', 'scripts/salvage/device_catalog.gd'),
    @('all', 'data/objects/chair.tres', 'scripts/salvage/scrap_town.gd'),
    @('all', 'data/objects/removed.tres'),
    @('audio', 'scripts/systems/game_audio.gd'),
    @('lids', 'tests/lids.gd'),
    @('all', 'tests/play_fixture.gd'),
    @('all', 'tests/smoke_base.gd')
)
foreach ($case in $cases) {
    $expected, $files = $case
    $got = @(& (Join-Path $PSScriptRoot 'affected.ps1') -Files $files) -join ' '
    if ((($got -split ' ' | Sort-Object) -join ' ') -ne (($expected -split ' ' | Sort-Object) -join ' ')) { throw "affected.ps1: $($files -join ', ') chose '$got', expected '$expected'." }
}
Write-Host "Suite choice $($cases.Count)/$($cases.Count) passed"
