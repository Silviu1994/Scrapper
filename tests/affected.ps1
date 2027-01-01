# Which checks do these changed files need? Returns a list that may be empty, never everything.
# 'testing:<piece>' is the testing mode on one simple object, for shared code with no suite of its own.
# A file that is not mapped here stops the run: add it to its library's line.
param(
    [string[]] $Files,
    [string] $Root = (Split-Path -Parent $PSScriptRoot)
)

# The suites of each library.
$furniture = @('furniture')
$appliance = 'appliance_smoke', 'crafting_smoke', 'panel_library', 'countertop_clearance', 'lids'
$frame = 'plot_smoke', 'family_house'
$house = 'family_house', 'street'      # Rooms and the houses made of them.
$hung = @('family_house')              # Decor, coat rack and radiators.
$ware = @('stacking')                  # Loose things on a worktop.
$processing = 'crafting_smoke', 'shredder_feed'
$shared = @('testing:toy_box')
$industrial = 'testing:air_compressor', 'testing:distribution_cabinet', 'testing:water_pump'
$homeBattery = 'testing:home_battery', 'testing:home_battery_2', 'testing:home_battery_3'

# 'furniture', 'appliance' or nothing, from what the recipe says it is.
function Get-Area([string] $Recipe) {
    if (-not (Test-Path -LiteralPath $Recipe)) { return }
    if ((Split-Path -Leaf $Recipe) -match '^(kettle|saucepan|cooking_pot|plate_stack)\.tres$') { return 'ware' }
    $line = Select-String -LiteralPath $Recipe -Pattern '^map_symbol = "(\w+)"' | Select-Object -First 1
    if (-not $line) { return }
    switch -Regex ($line.Matches[0].Groups[1].Value) {
        '^(furniture|television|water_heater|boiler|chest_freezer|air_conditioner)$' { return 'furniture' }
        '^(washer|dryer|dishwasher|oven|countertop_oven|refrigerator|microwave)$' { return 'appliance' }
    }
}

function Get-RecipeSuites([string] $Recipe) {
    switch (Get-Area $Recipe) {
        'furniture' { $furniture; if ($Recipe -match 'boiler\.tres$') { 'lids'; 'testing:boiler' } }
        'appliance' { $appliance }
        'ware' { $ware }
    }
}

# The suites for one file, $null if nobody mapped it, or an empty list if it needs none.
function Get-Suites([string] $File) {
    $path = $File
    $found = switch -Regex ($path) {
        # Godot writes these itself, also on a plain import. Whatever they belong to counts.
        '\.(uid|import)$' { , @(); break }
        '^(scripts/salvage/generated_house\.gd|tests/generated_houses\.gd|Play Generated House\.cmd)$' { 'testing:generated_houses'; break }
        '^(data/maps/truck_garage\.tres|tools/(Truck garage\.cmd|truck_garage_preview\.tscn)|tests/truck_garage\.gd)$' { 'testing:truck_garage'; break }
        # The vehicle lift, its yard and what a vehicle tells it.
        '^(tools/vehicle_lift_preview\.(gd|tscn)|tests/lift\.gd)$' { 'lift'; break }
        '^scripts/vehicles/(vehicle_lift|lift_art)\.gd$' { 'lift', 'mining_truck'; break }
        '^(scripts/vehicles/vehicle\.gd|data/vehicles/sol_hatchback\.tres)$' { 'car', 'empty_plot', 'lift', 'mining_truck'; break }
        '^(docs|\.claude|\.codex|\.agents|output|tools)/|\.md$|^\.git|^Play\.cmd$|^export_presets\.cfg$' { , @(); break }
        '^tests/(verify|affected|affected_check)\.ps1$|^tests/(render|render_car|render_cart|render_truck|profile|grid_render)\.gd$' { , @(); break }
        '^Test Yard\.cmd$' { 'empty_plot'; break }
        '^tests/testing_(mode|stage|pieces)\.gd$' { 'testing:toy_box', 'testing:mirror', 'testing:kettle', 'testing:washer', 'testing:dryer', 'testing:dishwasher', 'testing:oven', 'testing:countertop_oven', 'testing:microwave', 'testing:fridge', 'testing:chest_freezer', 'testing:air_conditioner', 'testing:television', 'testing:indoor_ac', 'testing:water_heater', 'testing:boiler', 'testing:vehicle_lift', 'testing:id_badge', 'testing:sol_kiosk'; $homeBattery; $industrial; 'testing:house_doors'; if ($path -ne 'tests/testing_mode.gd') { 'empty_plot' }; break }
        '^tests/play_fixture\.gd$' { $shared; break }
        '^tests/smoke_base\.gd$' { 'plot_smoke', 'appliance_smoke'; break }
        '^tests/(audio|empty_plot|furniture|stacking|lids|bench|family_house|pipes|street|plot_smoke|appliance_smoke|crafting_smoke|panel_library|countertop_clearance|shredder_feed|car|ladder|contract|mechanic_view|selling|tool_shop|key_bar|smelter|truck|ramp|radio|cart|throwing|mining_truck|tall_hall|kept_parts|seat|depot|game_start|round_trip|climbing|demo_job|compactor|screws|menu|moving_in)\.gd$' { $Matches[1]; break }
        '^project\.godot$' { 'menu', 'empty_plot'; break }

        # Recipes and the component library.
        '^data/objects/building_modules\.tres$' { $frame; break }
        '^data/objects/standard_components\.tres$|^scripts/salvage/(component_definition|component_library|panel_library)\.gd$' { 'panel_library'; break }
        '^data/objects/(standard_panels|panels/[^/]+)\.tres$' { $appliance; break }
        '^(scripts/salvage/(air_compressor(_guard)?|piston_compressor_head)_art\.gd|data/objects/(air_compressor|components/piston_compressor_head)\.tres)$' { 'testing:air_compressor', 'bench', 'shredder_feed'; break }
        '^(scripts/salvage/(distribution_cabinet|breaker_bank)_art\.gd|data/objects/(distribution_cabinet|components/breaker_bank)\.tres)$' { 'testing:distribution_cabinet', 'bench', 'shredder_feed'; break }
        '^(scripts/salvage/water_pump_art\.gd|data/objects/(water_pump|components/centrifugal_pump)\.tres)$' { 'testing:water_pump', 'shredder_feed'; break }
        # A component belongs to whatever is built from it.
        '^data/objects/components/([^/]+)\.tres$' {
            $module = '"module"\s*:\s*"' + [regex]::Escape($Matches[1]) + '"'
            $users = @(Get-ChildItem (Join-Path $Root 'data/objects') -Filter *.tres |
                Where-Object { Select-String -LiteralPath $_.FullName -Pattern $module -Quiet } |
                ForEach-Object { Get-RecipeSuites $_.FullName })
            if ($users) { $users } else { $shared }
            break
        }
        '^(scripts/salvage/microwave(_cavity)?_art\.gd|scripts/salvage/microwave_screen\.gdshader|data/objects/microwave\.tres)$' { $appliance; 'testing:microwave'; break }
        '^scripts/salvage/oven_art\.gd$' { $appliance; 'testing:oven', 'testing:countertop_oven', 'testing:microwave'; break }
        '^(scripts/salvage/countertop_oven(_cavity)?_art\.gd|data/objects/countertop_oven\.tres)$' { $appliance; 'testing:countertop_oven'; break }
        '^scripts/salvage/oven_cavity_art\.gd$' { $appliance; 'testing:oven', 'testing:countertop_oven'; break }
        '^data/objects/electric_oven\.tres$' { $appliance; 'testing:oven'; break }
        '^(scripts/salvage/chest_freezer_art\.gd|data/objects/chest_freezer\.tres)$' { $furniture; 'bench'; 'testing:chest_freezer'; break }
        '^(scripts/salvage/air_conditioner_art\.gd|data/objects/air_conditioner\.tres)$' { $furniture; 'testing:air_conditioner'; break }
        '^(scripts/salvage/television_art\.gd|data/objects/television\.tres)$' { $furniture; 'testing:television'; break }
        '^(scripts/salvage/home_battery_art\.gd|data/objects/home_battery(_[23])?\.tres)$' { $homeBattery; 'bench', 'lids'; break }
        '^(scripts/salvage/indoor_ac(_art)?\.gd|data/objects/indoor_ac\.tres)$' { $hung; 'testing:indoor_ac'; break }
        '^(scripts/salvage/water_heater_art\.gd|data/objects/water_heater\.tres)$' { $furniture; 'testing:water_heater'; break }
        '^data/objects/[^/]+\.tres$' {
            $recipe = Join-Path $Root $path
            # A removed recipe leaves the menu.
            if (-not (Test-Path -LiteralPath $recipe)) { 'empty_plot' } else { Get-RecipeSuites $recipe }
            break
        }
        '^scripts/salvage/device_catalog\.gd$' { 'empty_plot'; break }

        # Furniture and appliance art. Devices checked in furniture.gd count as furniture.
        '^scripts/salvage/(bookshelf|cabinet)_art\.gd$' { $furniture; 'testing:bookshelf'; break }
        '^scripts/salvage/(seating_frame|home_furniture)_art\.gd$' { $furniture; 'testing:sofa', 'testing:armchair'; break }
        '^scripts/salvage/(storage|study|coffee_table|tv_cabinet|bathroom)_art\.gd$' { $furniture; break }
        '^scripts/salvage/bed_(linen|frame)_art\.gd$|^data/materials/bed_linen\.gdshader$' { $furniture; break }
        '^scripts/salvage/(upholstery)_art\.gd$|^data/materials/upholstery\.gdshader$' { $furniture; break }
        '^scripts/salvage/(bedside|wardrobe|dressing|garden_chair|garden_table|grill|porch_bench|shoe_rack|washing_line)_art\.gd$|^data/materials/furniture_wood\.gdshader$' { $furniture; break }
        # The garage's bench and tool cabinet.
        '^scripts/salvage/(workbench|tool_cabinet)_art\.gd$' { $furniture; break }
        # The toys also lie about in the truck's cab.
        '^scripts/salvage/toy_box_art\.gd$' { $furniture; 'truck'; break }
        '^scripts/salvage/boiler_art\.gd$' { 'furniture', 'lids', 'testing:boiler'; break }
        '^scripts/salvage/kitchen_unit_art\.gd$' { 'furniture', 'street'; break }
        '^scripts/salvage/fridge(_interior|_chassis)?_art\.gd$' { $appliance; 'testing:chest_freezer'; break }
        '^data/materials/washer(\.gdshader|_two_sided\.gdshader|_finish\.gdshaderinc)$' { $appliance; 'testing:washer', 'testing:dryer', 'testing:water_heater'; break }
        '^scripts/salvage/washer_(finish|window)\.gd$' { $appliance; 'testing:washer', 'testing:dryer', 'testing:water_heater'; break }
        '^scripts/salvage/dishwasher_wash_art\.gd$' { $appliance; 'testing:dishwasher', 'testing:oven', 'testing:countertop_oven', 'testing:microwave'; break }
        '^scripts/salvage/dryer_air_art\.gd$' { $appliance; 'testing:dryer'; break }
        '^scripts/salvage/(appliance_art|kitchen_art|service_art|device_module_art|sol_drive_art|sol_electronics|porthole_panel|washer_(art|chassis_art|drive_art|casing))\.gd$|^scripts/salvage/washer_(glass|liner)\.gdshader$|^data/materials/sol_washer\.svg$' { $appliance; break }
        '^scripts/salvage/sol_component\.gd$' { 'testing:microwave'; break }

        # Loose things, and what hangs in a house.
        '^scripts/salvage/kitchenware(_art)?\.gd$' { $ware; break }
        '^scripts/salvage/(coat_rack|decor|decor_art|bath_linen_art|wall_paper_art|radiators|radiator_art)\.gd$' { $hung; break }
        '^scripts/salvage/hung_cupboards\.gd$' { 'street'; break }
        '^scripts/salvage/wall_pipes\.gd$' { 'pipes'; break }

        # The mining truck.
        '^data/vehicles/(mining_truck|parts/mine_[^/]+)\.tres$|^scripts/vehicles/mining_truck_art\.gd$' { 'mining_truck'; break }
        # The testing mode asks it about a vehicle too.
        '^tests/fixings\.gd$' { 'mining_truck', 'empty_plot'; break }
        # The car's own library. The editor lists it too.
        '^data/vehicles/parts/battery_pack\.tres$' { 'car', 'mining_truck', 'empty_plot', 'lids'; $homeBattery; break }
        '^scripts/vehicles/car_parts_art\.gd$' { 'car', 'mining_truck', 'empty_plot'; $homeBattery; break }
        '^scripts/vehicles/driver_seat_art\.gd$' { 'truck', 'mining_truck', 'empty_plot'; break }
        '^scripts/vehicles/(car_art|car_mesh)\.gd$|^data/vehicles/vehicle_parts\.tres$' { 'car', 'mining_truck', 'empty_plot'; break }
        '^(data|scripts)/vehicles/' { 'car', 'empty_plot'; break }
        '^data/materials/vehicle_paint\.gdshader$' { 'car'; break }

        # Throwing the part in the hands.
        '^scripts/player/(throwing|roof_slide)\.gd$' { 'throwing'; break }

        # The push cart. The workshop's sizes say how big it is.
        '^scripts/cart/cart_stand\.gd$' { 'cart', 'depot'; break }
        '^scripts/cart/pushable\.gd$' { 'cart', 'compactor'; break }
        '^scripts/cart/' { 'cart'; break }

        # The ladder.
        '^scripts/ladder/' { 'ladder'; break }
        # What the ladder and the worktable share, then the worktable's own.
        '^scripts/gear/gear_stand\.gd$' { 'ladder', 'bench', 'radio', 'depot'; break }
        '^scripts/gear/' { 'ladder', 'bench', 'radio'; break }
        '^scripts/worktable/' { 'bench'; break }
        '^scripts/player/mechanic_view\.gd$' { 'mechanic_view'; break }

        # Frames, rooms, houses and the ground.
        '^scripts/salvage/house_door_art\.gd$' { 'testing:house_doors'; $house; 'empty_plot'; break }
        '^scripts/salvage/(building_blueprint|modular_building|insulation)\.gd$' { $frame; $house; 'pipes'; break }
        '^scripts/salvage/(building_modules|frame_stair_art|frame_stairs|steel_art|garage_art)\.gd$' { $frame; break }
        '^scripts/salvage/gable_roof(_art)?\.gd$' { $house; 'ladder'; 'bench'; break }
        '^scripts/salvage/flat_roof\.gd$' { 'testing:generated_houses'; 'ladder'; 'bench'; break }
        '^data/rooms/[^/]+\.tres$|^data/houses/family_house\.tres$|^scripts/salvage/(partitions|house_plan|room|siding|siding_art|insulation_art|porch|porch_art)\.gd$' { $house; break }
        # The halls: the data of each, the frame and sheets put together and their look.
        '^data/halls/[^/]+\.tres$|^scripts/salvage/hall_(plan|art)\.gd$' { 'tall_hall'; break }
        # furniture.gd builds the two ready-made rooms of the plot editor.
        '^data/houses/(kitchen|bathroom)\.tres$' { $furniture; break }
        '^scripts/sites/room_floor\.gd$|^data/materials/floor\.gdshader$' { $house; break }
        '^scripts/salvage/street\.gd$|^scripts/sites/(asphalt|driveway|fence|front_yard|grass|platform)\.gd$|^data/materials/(asphalt|dirt|driveway)\.gdshader$' { 'street'; break }
        '^scripts/sites/plot_yard\.gd$' { 'empty_plot', 'depot', 'testing:truck_garage'; break }
        # The depot's loading bay: its map, floor and crane.
        '^data/maps/depot\.tres$|^scripts/sites/(concrete_floor|crane)\.gd$|^data/materials/concrete\.gdshader$' { 'depot'; break }
        # Clear air and the terrain around the workshop.
        '^scripts/sites/desert\.gd$|^data/materials/dust\.gdshader$' { 'testing:road', 'truck', 'depot'; break }
        '^scripts/sites/industrial_horizon\.gd$|^scripts/systems/site_manager\.gd$' { 'testing:road', 'depot'; break }
        '^data/materials/(dust_sky|rock|quarry)\.gdshader$|^data/materials/quarry\.png$' { 'testing:road'; break }

        # Pulling up over a ledge, and "I'm stuck".
        '^scripts/player/pull_up\.gd$' { 'climbing'; break }
        '^scripts/player/first_person_controller\.gd$' { 'climbing', 'plot_smoke'; break }

        # The plot, its editor and the workshop.
        '^scripts/salvage/plot_layout\.gd$' { 'plot_smoke', 'empty_plot', 'street', 'testing:truck_garage'; break }
        '^scripts/ui/plot_editor\.gd$' { 'plot_smoke', 'empty_plot'; break }
        '^scripts/systems/safe_file\.gd$' { 'plot_smoke', 'empty_plot', 'selling'; break }
        '^scripts/main\.gd$' { 'empty_plot', 'contract', 'selling', 'tool_shop', 'seat', 'depot', 'game_start', 'round_trip', 'testing:mechanic_manual', 'testing:l2_repairs', 'climbing', 'demo_job', 'compactor', 'menu', 'moving_in', 'testing:truck_garage'; break }
        '^scenes/plot\.tscn$' { 'empty_plot'; break }
        '^scripts/factory/compactor\.gd$' { 'compactor', 'empty_plot', 'throwing', 'demo_job', 'ramp', 'cart'; break }

        # The start of a game: the sheet, the name signed on it and the ID badge.
        '^scripts/(systems/player_name|ui/agreement_sheet)\.gd$' { 'game_start'; break }
        # The demo job in the depot's bay: where a game opens around it, what stands there and skipping it.
        '^scripts/(factory/first_day|salvage/place_things|ui/skip_start)\.gd$' { 'demo_job'; break }
        '^scripts/factory/id_badge\.gd$' { 'game_start', 'testing:id_badge'; break }

        # Sol's bill and the page that pays it.
        # Sol's kiosk in the depot.
        '^scripts/factory/sol_kiosk\.gd$' { 'selling', 'depot', 'demo_job', 'testing:sol_kiosk'; break }
        '^scripts/factory/sol_bill\.gd$|^scripts/ui/(kiosk_screen|job_page|bill_page)\.gd$|^data/sol_bill\.tres$' { 'selling', 'demo_job'; break }
        # What is kept in the truck, what Sol pays for it, the list that sells it and the save.
        '^scripts/factory/(kept_stock|sol_prices)\.gd$|^scripts/ui/sell_page\.gd$|^data/prices\.tres$' { 'kept_parts', 'selling'; break }
        '^scripts/systems/sol_save\.gd$' { 'kept_parts', 'selling', 'demo_job', 'moving_in'; break }
        # The tools, hand and bought, and the page that sells them.
        '^scripts/ui/tools_page\.gd$' { 'tool_shop', 'selling'; break }
        '^scripts/player/(cordless_tool|cutter_art|electric_screwdriver|electric_wrench)\.gd$|^data/upgrades/(electric_screwdriver|electric_wrench|powered)\.tres$' { 'tool_shop'; break }

        # The driver's seat, the truck's screen and the places it drives to.
        '^scripts/factory/(wheel_seat|travel|travel_place)\.gd$|^scripts/player/sitting\.gd$|^scripts/ui/(truck_screen|travel_page|road_shade)\.gd$' { 'seat', 'depot', 'round_trip'; break }

        # The list of places and of the job a game starts with.
        '^scripts/factory/contract_list\.gd$' { 'seat', 'depot', 'round_trip', 'demo_job'; break }

        # Maps as data, and the fence and gate of the depot's bay.
        '^data/maps/street\.tres$' { 'empty_plot', 'depot', 'street'; break }
        '^scripts/salvage/map_plan\.gd$|^scripts/sites/steel_fence\.gd$' { 'depot', 'testing:truck_garage'; break }
        '^scripts/sites/yard_gate\.gd$|^data/maps/[^/]+\.tres$' { 'depot'; break }
        '^scripts/factory/(mobile_factory|tool_wall)\.gd$' { 'truck', 'empty_plot', 'shredder_feed', 'ramp', 'tool_shop'; break }
        # Moving in: the bag, what comes out of it and where it goes.
        '^scripts/belongings/' { 'moving_in'; break }
        # The player's own things are drawn by the cab.
        '^scripts/factory/cabin\.gd$' { 'truck', 'empty_plot', 'shredder_feed', 'ramp', 'moving_in'; break }
        '^scripts/factory/(cabin|cab_shell|truck_layout|truck_chassis|trailer_front)\.gd$|^scenes/factory/mobile_factory\.tscn$' { 'truck', 'empty_plot', 'shredder_feed', 'ramp'; break }
        '^scripts/factory/side_door(_art)?\.gd$' { 'truck', 'empty_plot', 'depot'; break }
        '^scripts/factory/(scrapper|scrapper_art|feed_clip)\.gd$|^data/materials/shredder_(enamel|feed|rust)\.gdshader$' { 'shredder_feed'; break }
        # The ramp that closes the back, and what it shares with the rollers.
        '^scripts/factory/ramp_(door|art)\.gd$' { 'ramp'; break }
        '^scripts/factory/(folding|fold_button)\.gd$' { 'ramp', 'shredder_feed'; break }
        # The smelter, its slots and trays, the scrap tank and the workshop sizes.
        '^scripts/factory/(smelter|smelter_slot|smelter_tray|furnace_button|scrap_tank|workshop_size)\.gd$' { 'smelter', 'shredder_feed'; if ($path -match 'workshop_size') { 'cart' }; break }
        '^scripts/factory/push_button\.gd$' { 'shredder_feed', 'contract'; break }
        '^scripts/factory/(contract_terms|job_rule)\.gd$|^scripts/ui/contract_screen\.gd$|^data/contracts?\.tres$' { 'contract', 'selling', 'depot', 'seat'; if ($path -match 'contract_terms|contract_screen|contracts?\.tres') { 'demo_job' }; if ($path -match 'job_rule') { 'kept_parts', 'testing:truck_garage' }; break }
        '^scripts/factory/line_settings\.gd$|^data/line\.tres$' { $processing; 'smelter'; 'cart'; break }
        '^scripts/factory/upgrade_definition\.gd$|^scripts/systems/game_state\.gd$' { 'tool_shop', 'crafting_smoke'; break }
        '^scripts/factory/(radio_art|radio_settings|radio_spot|radio_stand|radio_station|workshop_radio)\.gd$|^data/radio\.tres$|^audio/radio/' { 'radio', 'plot_smoke'; break }
        '^scripts/factory/workshop_(rack|rack_art|slots)\.gd$' { 'appliance_smoke', 'plot_smoke'; break }
        '^scripts/salvage/rack_art\.gd$' { 'plot_smoke', 'furniture'; break }
        '^scripts/salvage/storage_layout\.gd$|^scripts/player/(storage_tool|frame_tool|device_tool|ground_grid)\.gd$|^scenes/player/player\.tscn$' { 'plot_smoke'; break }
        '^scripts/player/(shelf_drop|support_surface)\.gd$' { 'stacking'; break }
        '^scripts/systems/game_audio\.gd$' { 'audio'; break }

        # Shared code with no suite of its own: the testing mode on one simple object.
        # The title screen, the loading screen, the settings behind the title and behind Esc.
        '^scripts/(systems/settings|ui/settings_page|ui/frame_counter|ui/title_screen|ui/loading_screen)\.gd$|^scenes/title\.tscn$|^data/materials/colony_salvage\.png$' { 'menu'; break }
        # The HUD and the key bar at its foot.
        '^scripts/ui/key_bar\.gd$' { 'key_bar', 'shredder_feed'; break }
        '^scripts/ui/(mechanic_manual|manual_book|manual_catalog|manual_illustration)\.gd$|^tests/manual_check\.gd$' { 'testing:mechanic_manual'; break }
        '^scripts/ui/hud\.gd$' { 'menu', 'key_bar', 'empty_plot', 'shredder_feed', 'testing:mechanic_manual', 'testing:l2_repairs', 'climbing'; $shared; break }
        '^scripts/player/wrench\.gd$' { 'testing:radiator'; break }
        '^scripts/player/salvage_tool\.gd$' { 'tool_shop', 'testing:toy_box', 'empty_plot', 'shredder_feed'; break }
        '^scripts/salvage/connections\.gd$' { 'tool_shop', 'testing:toy_box', 'empty_plot'; break }
        '^scripts/salvage/device_carry\.gd$' { 'testing:low_table'; break }
        '^scripts/salvage/(appliance|scrap_town)\.gd$|^scripts/factory/scrap_line\.gd$' { 'shredder_feed'; $shared; break }
        '^scripts/salvage/scrap_component\.gd$' { 'screws'; $shared; break }
        '^scripts/player/screwdriver\.gd$|^scripts/salvage/modular_object\.gd$' { $shared; break }
        '^scripts/factory/station\.gd$|^scripts/systems/geometry\.gd$|^scenes/(salvage/scrap_component|ui/hud)\.tscn$' { $shared; break }
        '^data/materials/salvage_clean_two_sided\.gdshader$' { 'testing:chest_freezer', 'testing:countertop_oven', 'shredder_feed'; break }
        '^data/materials/salvage_rust(_two_sided)?\.gdshader(inc)?$' { 'testing:television', 'testing:chest_freezer', 'testing:sofa', 'testing:washer'; break }
        '^data/materials/furniture_dirt\.gdshaderinc$' { $furniture; break }
        '^data/materials/paint_finish\.gdshaderinc$' { $shared; 'testing:fridge'; break }
        '^data/materials/(paint\.gdshader|wear\.png)$' { $shared; break }
    }
    if ($null -eq $found) { return $null }
    , @($found)
}

$suites = @()
$unmapped = @()
foreach ($file in $Files) {
    $found = Get-Suites $file
    if ($null -eq $found) {
        # A removed file has nothing left to check; whatever used it changed too.
        if (Test-Path -LiteralPath (Join-Path $Root $file)) { $unmapped += $file }
        else { Write-Warning "Removed and never mapped: $file" }
        continue
    }
    $suites += $found
}
if ($unmapped) {
    throw "No checks are mapped for: $($unmapped -join ', '). Add each to its library's line in tests/affected.ps1."
}
$suites | Select-Object -Unique
