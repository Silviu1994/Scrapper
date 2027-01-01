# Checks the choice of suites. verify.ps1 runs it every time.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$affected = Join-Path $PSScriptRoot 'affected.ps1'
$appliance = 'appliance_smoke crafting_smoke panel_library countertop_clearance lids'
$testing = 'testing:toy_box testing:mirror testing:kettle testing:washer testing:dryer testing:dishwasher testing:oven testing:countertop_oven testing:microwave testing:fridge testing:chest_freezer testing:air_conditioner testing:television testing:indoor_ac testing:water_heater testing:boiler testing:vehicle_lift testing:id_badge testing:sol_kiosk testing:home_battery testing:home_battery_2 testing:home_battery_3 testing:air_compressor testing:distribution_cabinet testing:water_pump testing:house_doors'
$cases = @(
    @('compactor empty_plot throwing demo_job ramp cart', 'scripts/factory/compactor.gd', 'tests/compactor.gd'),
    @('testing:truck_garage', 'data/maps/truck_garage.tres', 'tools/truck_garage_preview.tscn', 'tools/Truck garage.cmd', 'tests/truck_garage.gd'),
    @('mining_truck', 'data/vehicles/mining_truck.tres', 'data/vehicles/parts/mine_tyre.tres',
        'scripts/vehicles/mining_truck_art.gd', 'tests/mining_truck.gd'),
    @('', 'docs/ROUNDS.md', 'CLAUDE.md', '.claude/skills/look/SKILL.md'),
    @('furniture', 'data/objects/chair.tres', 'data/objects/components/seat_pad.tres'),
    @('furniture', 'data/objects/wardrobe.tres', 'scripts/salvage/wardrobe_art.gd', 'scripts/salvage/wardrobe_art.gd.uid'),
    @('furniture', 'scripts/salvage/storage_art.gd', 'scripts/salvage/storage_art.gd.uid'),
    @('furniture', 'scripts/salvage/study_art.gd', 'scripts/salvage/study_art.gd.uid'),
    @('furniture', 'scripts/salvage/bathroom_art.gd', 'scripts/salvage/bathroom_art.gd.uid'),
    @('family_house', 'scripts/salvage/bath_linen_art.gd', 'scripts/salvage/bath_linen_art.gd.uid'),
    @('furniture', 'scripts/salvage/coffee_table_art.gd', 'scripts/salvage/coffee_table_art.gd.uid'),
    @('furniture', 'scripts/salvage/tv_cabinet_art.gd', 'scripts/salvage/tv_cabinet_art.gd.uid'),
    @('furniture testing:bookshelf', 'scripts/salvage/bookshelf_art.gd', 'scripts/salvage/bookshelf_art.gd.uid'),
    @('furniture', 'scripts/salvage/bedside_art.gd', 'scripts/salvage/bed_linen_art.gd', 'scripts/salvage/bed_frame_art.gd', 'data/materials/bed_linen.gdshader'),
    @('furniture testing:sofa testing:armchair', 'scripts/salvage/upholstery_art.gd', 'scripts/salvage/seating_frame_art.gd', 'data/materials/upholstery.gdshader'),
    @('furniture', 'data/materials/furniture_dirt.gdshaderinc'),
    @('furniture truck', 'data/objects/toy_box.tres', 'scripts/salvage/toy_box_art.gd', 'scripts/salvage/toy_box_art.gd.uid'),
    @('', 'data/materials/quarry.png.import', 'scripts/salvage/room.gd.uid'),
    @('empty_plot furniture panel_library', 'data/objects/bed.tres', 'scripts/salvage/device_catalog.gd', 'data/objects/standard_components.tres'),
    @("$appliance testing:microwave", 'data/objects/microwave.tres'),
    @("$appliance testing:microwave", 'scripts/salvage/microwave_art.gd', 'scripts/salvage/microwave_art.gd.uid',
        'scripts/salvage/microwave_cavity_art.gd', 'scripts/salvage/microwave_cavity_art.gd.uid',
        'scripts/salvage/microwave_screen.gdshader', 'scripts/salvage/microwave_screen.gdshader.uid'),
    @($appliance, 'data/objects/dishwasher.tres'),
    @("$appliance testing:dryer", 'data/objects/dryer.tres', 'scripts/salvage/dryer_air_art.gd', 'scripts/salvage/dryer_air_art.gd.uid'),
    @($appliance, 'scripts/salvage/washer_art.gd', 'scripts/salvage/washer_chassis_art.gd', 'scripts/salvage/washer_drive_art.gd', 'scripts/salvage/washer_drive_art.gd.uid', 'scripts/salvage/washer_glass.gdshader'),
    @('empty_plot', 'Test Yard.cmd', 'tests/empty_plot.gd'),
    @('testing:house_doors family_house street empty_plot', 'scripts/salvage/house_door_art.gd'),
    @('family_house street', 'scripts/sites/room_floor.gd', 'data/materials/floor.gdshader'),
    @('testing:air_compressor bench shredder_feed', 'data/objects/air_compressor.tres', 'data/objects/components/piston_compressor_head.tres',
        'scripts/salvage/air_compressor_art.gd', 'scripts/salvage/air_compressor_guard_art.gd', 'scripts/salvage/piston_compressor_head_art.gd'),
    @('testing:distribution_cabinet bench shredder_feed', 'data/objects/distribution_cabinet.tres',
        'data/objects/components/breaker_bank.tres', 'scripts/salvage/distribution_cabinet_art.gd', 'scripts/salvage/breaker_bank_art.gd'),
    @('testing:water_pump shredder_feed', 'data/objects/water_pump.tres', 'data/objects/components/centrifugal_pump.tres',
        'scripts/salvage/water_pump_art.gd'),
    @($testing, 'tests/testing_mode.gd'),
    @("empty_plot $testing", 'tests/testing_stage.gd'),
    @("empty_plot $testing", 'tests/testing_pieces.gd'),
    @("$appliance testing:chest_freezer", 'scripts/salvage/fridge_art.gd', 'scripts/salvage/fridge_interior_art.gd', 'scripts/salvage/fridge_chassis_art.gd'),
    @('furniture bench testing:chest_freezer', 'data/objects/chest_freezer.tres', 'scripts/salvage/chest_freezer_art.gd'),
    @('furniture testing:air_conditioner', 'data/objects/air_conditioner.tres', 'scripts/salvage/air_conditioner_art.gd'),
    @('furniture testing:television', 'data/objects/television.tres', 'scripts/salvage/television_art.gd'),
    @('family_house testing:indoor_ac', 'data/objects/indoor_ac.tres', 'scripts/salvage/indoor_ac.gd', 'scripts/salvage/indoor_ac_art.gd'),
    @('furniture testing:water_heater', 'data/objects/water_heater.tres', 'scripts/salvage/water_heater_art.gd'),
    @('furniture lids testing:boiler', 'data/objects/boiler.tres', 'scripts/salvage/boiler_art.gd'),
    @('testing:home_battery testing:home_battery_2 testing:home_battery_3 bench lids',
        'data/objects/home_battery.tres', 'data/objects/home_battery_2.tres', 'data/objects/home_battery_3.tres',
        'scripts/salvage/home_battery_art.gd'),
    @('testing:home_battery testing:home_battery_2 testing:home_battery_3 car mining_truck empty_plot lids',
        'data/vehicles/parts/battery_pack.tres'),
    @('testing:home_battery testing:home_battery_2 testing:home_battery_3 car mining_truck empty_plot',
        'scripts/vehicles/car_parts_art.gd'),
    @($appliance, 'data/objects/panels/full_sheet.tres'),
    @("$appliance testing:oven", 'data/objects/electric_oven.tres'),
    @("$appliance testing:oven testing:countertop_oven",
        'scripts/salvage/oven_cavity_art.gd', 'scripts/salvage/oven_cavity_art.gd.uid'),
    @("$appliance testing:washer testing:dryer testing:water_heater", 'scripts/salvage/washer_finish.gd',
        'scripts/salvage/washer_window.gd', 'data/materials/washer.gdshader',
        'data/materials/washer_two_sided.gdshader', 'data/materials/washer_finish.gdshaderinc'),
    @("$appliance testing:dishwasher testing:oven testing:countertop_oven testing:microwave", 'scripts/salvage/dishwasher_wash_art.gd'),
    @("$appliance testing:oven testing:countertop_oven testing:microwave", 'scripts/salvage/oven_art.gd'),
    @("$appliance testing:countertop_oven", 'data/objects/countertop_oven.tres',
        'scripts/salvage/countertop_oven_art.gd', 'scripts/salvage/countertop_oven_cavity_art.gd',
        'scripts/salvage/countertop_oven_cavity_art.gd.uid'),
    @('tall_hall', 'data/halls/tall_hall.tres', 'scripts/salvage/hall_plan.gd', 'scripts/salvage/hall_art.gd', 'tools/mine_hall.gd'),
    @('stacking', 'scripts/salvage/kitchenware.gd', 'data/objects/kettle.tres'),
    @('family_house', 'scripts/salvage/radiators.gd'),
    @('testing:toy_box', 'scripts/player/screwdriver.gd'),
    @('screws testing:toy_box', 'scripts/salvage/scrap_component.gd'),
    @('screws', 'tests/screws.gd'),
    @('testing:radiator testing:low_table', 'scripts/player/wrench.gd', 'scripts/salvage/device_carry.gd'),
    @('family_house street', 'data/rooms/kitchen.tres'),
    @('plot_smoke family_house street', 'data/objects/building_modules.tres', 'scripts/sites/asphalt.gd'),
    @('family_house street', 'scripts/salvage/porch_art.gd', 'scripts/salvage/siding.gd', 'scripts/salvage/insulation_art.gd'),
    @('family_house street ladder bench', 'scripts/salvage/gable_roof.gd'),
    @('family_house street ladder bench', 'scripts/salvage/gable_roof_art.gd'),
    @('throwing', 'scripts/player/roof_slide.gd'),
    @('street', 'scripts/sites/platform.gd', 'scripts/sites/front_yard.gd', 'data/materials/dirt.gdshader', 'data/materials/driveway.gdshader'),
    @('menu', 'scripts/systems/settings.gd', 'scripts/ui/settings_page.gd', 'scripts/ui/frame_counter.gd', 'scripts/ui/title_screen.gd', 'scenes/title.tscn', 'data/materials/colony_salvage.png', 'tests/menu.gd'),
    @('menu empty_plot', 'project.godot'),
    @('audio', 'scripts/systems/game_audio.gd'),
    @('car empty_plot lift mining_truck', 'data/vehicles/sol_hatchback.tres', 'scripts/vehicles/car_art.gd'),
    @('lift mining_truck', 'scripts/vehicles/vehicle_lift.gd', 'scripts/vehicles/lift_art.gd'),
    @('lift', 'tools/vehicle_lift_preview.tscn', 'tests/lift.gd'),
    @('car', 'data/materials/vehicle_paint.gdshader', 'tests/car.gd'),
    @('lids', 'tests/lids.gd'),
    @('contract selling depot seat demo_job', 'data/contracts.tres', 'scripts/ui/contract_screen.gd', 'tests/contract.gd'),
    @('demo_job', 'scripts/factory/first_day.gd', 'scripts/salvage/place_things.gd', 'scripts/ui/skip_start.gd', 'tests/demo_job.gd'),
    @('seat depot round_trip demo_job', 'scripts/factory/contract_list.gd'),
    @('selling', 'tests/selling.gd'),
    @('depot testing:truck_garage', 'scripts/salvage/map_plan.gd', 'scripts/sites/yard_gate.gd', 'scripts/sites/steel_fence.gd'),
    @('depot', 'data/maps/depot.tres', 'data/materials/concrete.gdshader', 'scripts/sites/concrete_floor.gd', 'scripts/sites/crane.gd', 'tests/depot.gd'),
    @('seat depot round_trip', 'scripts/factory/wheel_seat.gd', 'scripts/factory/travel.gd', 'scripts/factory/travel_place.gd', 'scripts/player/sitting.gd', 'scripts/ui/truck_screen.gd', 'scripts/ui/travel_page.gd', 'scripts/ui/road_shade.gd', 'tests/seat.gd'),
    @('kept_parts selling', 'scripts/factory/kept_stock.gd', 'scripts/factory/sol_prices.gd', 'scripts/ui/sell_page.gd',
        'data/prices.tres'),
    @('kept_parts selling demo_job moving_in', 'scripts/systems/sol_save.gd'),
    @('moving_in', 'scripts/belongings/belongings.gd', 'tests/moving_in.gd'),
    @('truck empty_plot shredder_feed ramp moving_in', 'scripts/factory/cabin.gd'),
    @('selling demo_job', 'scripts/factory/sol_bill.gd', 'scripts/ui/bill_page.gd', 'scripts/ui/kiosk_screen.gd', 'scripts/ui/job_page.gd', 'data/sol_bill.tres'),
    @('selling depot demo_job testing:sol_kiosk', 'scripts/factory/sol_kiosk.gd'),
    @('empty_plot depot street testing:truck_garage', 'data/maps/street.tres', 'scripts/sites/plot_yard.gd'),
    @('shredder_feed contract', 'scripts/factory/push_button.gd'),
    @('ladder', 'scripts/ladder/ladder.gd', 'tests/ladder.gd'),
    @('mechanic_view', 'scripts/player/mechanic_view.gd'),
    @('mechanic_view', 'scripts/player/mechanic_view.gd', 'tests/mechanic_view.gd'),
    @('testing:mechanic_manual', 'scripts/ui/mechanic_manual.gd', 'scripts/ui/manual_book.gd', 'scripts/ui/manual_catalog.gd',
        'scripts/ui/manual_illustration.gd', 'tests/manual_check.gd'),
    @('testing:chest_freezer testing:countertop_oven shredder_feed', 'data/materials/salvage_clean_two_sided.gdshader'),
    @('testing:toy_box testing:fridge', 'data/materials/paint_finish.gdshaderinc'),
    @('testing:television testing:chest_freezer testing:sofa testing:washer',
        'data/materials/salvage_rust.gdshader', 'data/materials/salvage_rust_two_sided.gdshader',
        'data/materials/salvage_rust.gdshaderinc'),
    @('testing:toy_box', 'tests/play_fixture.gd'),
    @('plot_smoke appliance_smoke', 'tests/smoke_base.gd'),
    @('empty_plot', 'data/objects/removed.tres')
)
foreach ($case in $cases) {
    $expected, $files = $case
    $got = @(& $affected -Files $files) -join ' '
    if ((($got -split ' ' | Sort-Object) -join ' ') -ne (($expected -split ' ' | Sort-Object) -join ' ')) { throw "affected.ps1: $($files -join ', ') chose '$got', expected '$expected'." }
}

# A file nobody mapped stops the run and is named.
$stray = 'scripts/salvage/nobody_mapped_this.gd'
$probe = Join-Path ([IO.Path]::GetTempPath()) "affected-check-$PID"
New-Item -ItemType Directory -Force (Join-Path $probe 'scripts/salvage') | Out-Null
try {
    Set-Content -LiteralPath (Join-Path $probe $stray) -Value ''
    $said = ''
    try { $null = & $affected -Files $stray -Root $probe } catch { $said = "$_" }
    if ($said -notmatch [regex]::Escape($stray)) { throw "affected.ps1: an unmapped file passed quietly. $said" }
} finally {
    Remove-Item -LiteralPath $probe -Recurse -Force
}

# Every current file has a mapping, and a mapping only names checks that exist.
$files = @(git -C $root -c core.quotepath=false ls-files --cached --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { throw 'Could not ask Git for the files.' }
$files = @($files | Where-Object { Test-Path -LiteralPath (Join-Path $root $_) })
foreach ($name in @(& $affected -Files $files)) {
    if ($name -notmatch '^testing:\w+$' -and -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "$name.gd"))) {
        throw "affected.ps1 names '$name', which is not a suite."
    }
}
Write-Host "Suite choice $($cases.Count)/$($cases.Count) passed, $($files.Count) files mapped"
