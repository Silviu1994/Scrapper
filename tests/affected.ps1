# Which suites do these changed files need? Returns 'all', or a list that may be empty.
# Anything this does not recognise needs every suite.
param(
    [string[]] $Files,
    [string] $Root = (Split-Path -Parent $PSScriptRoot)
)

$appliance = 'appliance_smoke', 'crafting_smoke', 'panel_library', 'countertop_clearance', 'lids', 'stacking',
    'bench', 'audio', 'empty_plot'
$building = 'plot_smoke', 'family_house', 'pipes', 'street', 'empty_plot'

# 'furniture', 'appliance', 'building' or nothing, from what the recipe says it is.
function Get-Area([string] $Recipe) {
    if (-not (Test-Path -LiteralPath $Recipe)) { return }
    if ((Split-Path -Leaf $Recipe) -eq 'building_modules.tres') { return 'building' }
    $line = Select-String -LiteralPath $Recipe -Pattern '^map_symbol = "(\w+)"' | Select-Object -First 1
    if (-not $line) { return }
    switch -Regex ($line.Matches[0].Groups[1].Value) {
        '^furniture$' { return 'furniture' }
        '^building$' { return 'building' }
        '^(washer|dryer|dishwasher|oven|countertop_oven|refrigerator|microwave)$' { return 'appliance' }
    }
}

$suites = @()
$areas = @()
$sharedList = $false
foreach ($file in $Files) {
    switch -Regex ($file) {
        '^(docs|\.claude)/|\.md$' { break }
        '^tests/(render|profile|grid_render)\.gd(\.uid)?$' { break }
        '^tests/(audio|empty_plot|furniture|stacking|lids|bench|family_house|pipes|street|plot_smoke|appliance_smoke|crafting_smoke|panel_library|countertop_clearance|shredder_feed)\.gd(\.uid)?$' {
            $suites += $Matches[1]; break
        }
        # Every new object adds a line to these two lists.
        '^(scripts/salvage/device_catalog\.gd|data/objects/standard_components\.tres)$' { $sharedList = $true; break }
        '^(scripts/salvage/home_furniture_art\.gd(\.uid)?|data/materials/furniture_wood\.gdshader(\.uid)?)$' {
            $areas += 'furniture'; break
        }
        '^scripts/salvage/(appliance_art|kitchen_art|oven_art|countertop_oven_art|service_art|device_module_art|sol_drive_art|sol_electronics)\.gd(\.uid)?$' {
            $areas += 'appliance'; break
        }
        '^data/objects/(standard_panels|panels/[^/]+)\.tres$' { $areas += 'appliance'; break }
        '^scripts/salvage/(frame_stair_art|steel_art|garage_art)\.gd(\.uid)?$' { $areas += 'building'; break }
        '^data/objects/[^/]+\.tres$' {
            $area = Get-Area (Join-Path $Root $file)
            if (-not $area) { return 'all' }
            $areas += $area; break
        }
        # A component belongs to whatever is built from it.
        '^data/objects/components/([^/]+)\.tres$' {
            $module = '"module"\s*:\s*"' + [regex]::Escape($Matches[1]) + '"'
            $users = @(Get-ChildItem (Join-Path $Root 'data/objects') -Filter *.tres |
                Where-Object { Select-String -LiteralPath $_.FullName -Pattern $module -Quiet } |
                ForEach-Object { "$(Get-Area $_.FullName)" } | Select-Object -Unique)
            if (-not $users -or $users -contains '') { return 'all' }
            $areas += $users; break
        }
        '^data/(houses|rooms)/' { $areas += 'building'; break }
        '^(scripts/sites/(asphalt|grass|fence|room_floor)\.gd(\.uid)?|data/materials/(asphalt|floor)\.gdshader(\.uid)?)$' { $areas += 'building'; break }
        '^scripts/systems/game_audio\.gd$' { $suites += 'audio'; break }
        default { return 'all' }
    }
}
if ($sharedList) {
    # On its own, or beside something that is not an object, a list change can break anything.
    if ($areas -notcontains 'furniture' -and $areas -notcontains 'appliance') { return 'all' }
    # Checks that the editor still offers everything and the library is still shared.
    $suites += 'empty_plot'
}
if ($areas -contains 'furniture') { $suites += 'furniture' }
if ($areas -contains 'appliance') { $suites += $appliance }
if ($areas -contains 'building') { $suites += $building }
$suites | Select-Object -Unique
