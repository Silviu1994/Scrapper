# Which suites do these changed files need? Returns 'all', or a list that may be empty.
# Anything this does not recognise needs every suite.
param(
    [string[]] $Files,
    [string] $Root = (Split-Path -Parent $PSScriptRoot)
)

function Test-Furniture([string] $Recipe) {
    return (Test-Path -LiteralPath $Recipe) -and
        [bool](Select-String -LiteralPath $Recipe -Pattern '^map_symbol = "furniture"' -Quiet)
}

$suites = @()
$sharedList = $false
foreach ($file in $Files) {
    switch -Regex ($file) {
        '^(docs|\.claude)/|\.md$' { break }
        '^tests/(render|profile|grid_render)\.gd(\.uid)?$' { break }
        '^tests/(audio|empty_plot|furniture|stacking|lids|bench|family_house|plot_smoke|crafting_smoke|panel_library|countertop_clearance|shredder_feed)\.gd(\.uid)?$' {
            $suites += $Matches[1]; break
        }
        # Every new object adds a line to these two lists.
        '^(scripts/salvage/device_catalog\.gd|data/objects/standard_components\.tres)$' { $sharedList = $true; break }
        '^(scripts/salvage/home_furniture_art\.gd(\.uid)?|data/materials/furniture_wood\.gdshader(\.uid)?)$' {
            $suites += 'furniture'; break
        }
        '^data/objects/[^/]+\.tres$' {
            if (-not (Test-Furniture (Join-Path $Root $file))) { return 'all' }
            $suites += 'furniture'; break
        }
        # A component belongs to whatever is built from it.
        '^data/objects/components/([^/]+)\.tres$' {
            $module = '"module"\s*:\s*"' + [regex]::Escape($Matches[1]) + '"'
            $users = @(Get-ChildItem (Join-Path $Root 'data/objects') -Filter *.tres |
                Where-Object { Select-String -LiteralPath $_.FullName -Pattern $module -Quiet })
            if (-not $users -or ($users | Where-Object { -not (Test-Furniture $_.FullName) })) { return 'all' }
            $suites += 'furniture'; break
        }
        '^data/houses/' { $suites += 'family_house', 'empty_plot'; break }
        '^scripts/systems/game_audio\.gd$' { $suites += 'audio'; break }
        default { return 'all' }
    }
}
if ($sharedList) {
    # On its own, or beside something that is not furniture, a list change can break anything.
    if ($suites -notcontains 'furniture') { return 'all' }
    # Checks that the editor still offers everything and the library is still shared.
    $suites += 'empty_plot'
}
$suites | Select-Object -Unique
