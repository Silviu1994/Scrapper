# Checks the choice of suites. verify.ps1 runs it every time.
$ErrorActionPreference = 'Stop'
$cases = @(
    @('', 'docs/ROUNDS.md', 'CLAUDE.md', '.claude/skills/look/SKILL.md'),
    @('furniture', 'data/objects/chair.tres', 'data/objects/components/seat_pad.tres'),
    @('furniture empty_plot', 'data/objects/bed.tres', 'scripts/salvage/device_catalog.gd', 'data/objects/standard_components.tres'),
    @('all', 'scripts/salvage/device_catalog.gd'),
    @('all', 'data/objects/microwave.tres'),
    @('all', 'data/objects/components/motor.tres'),
    @('all', 'data/objects/chair.tres', 'scripts/salvage/scrap_town.gd'),
    @('all', 'data/objects/removed.tres'),
    @('family_house empty_plot', 'data/houses/family_house.tres'),
    @('audio', 'scripts/systems/game_audio.gd'),
    @('lids', 'tests/lids.gd'),
    @('all', 'tests/play_fixture.gd')
)
foreach ($case in $cases) {
    $expected, $files = $case
    $got = @(& (Join-Path $PSScriptRoot 'affected.ps1') -Files $files) -join ' '
    if ($got -ne $expected) { throw "affected.ps1: $($files -join ', ') chose '$got', expected '$expected'." }
}
Write-Host "Suite choice $($cases.Count)/$($cases.Count) passed"
