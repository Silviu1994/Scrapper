# Scrap Town developer guide

**The First Block · Godot 4.6 · typed GDScript · Compatibility renderer**

## Scrap accounting

Shared [components](COMPONENT_LIBRARY.md) declare `recovery` on their resource. An intact module can go to storage or crafting. A metal module goes to the Shredder. Shared [panels](PANEL_LIBRARY.md) calculate their yield from the final face dimensions and opening before mounting. For focused checks run `.\tests\verify.ps1 -Suite panel_library,plot_smoke,crafting_smoke`.

Appliance variants reuse a template assembly. An override changes only the listed fields of a part. A null entry removes that part before the frame dependencies are calculated. See the [dryer](../data/objects/dryer.tres) and [dishwasher](../data/objects/dishwasher.tres). The [oven](../data/objects/electric_oven.tres) uses the dishwasher template with the washer’s full-size panels. The [countertop oven](../data/objects/countertop_oven.tres) has a separate assembly. Both use the shared rear-facing heater.

## Scrap per piece

A metal piece pays by its size, the area of its two largest dimensions, times a rate, rounded to the nearest 5. A building's roofing (plates, iron sheets, ridge caps, flat and porch roof sheets) pays 5 per m² and at least 5. A building's wall sheets and metal doors pay 20 per m² and at least 5. Everything else pays 10 per m² and at least 10. Other materials pay nothing, and what comes off whole is not shredded. Recipes set no payout of their own. The rates and minimums are in [line.tres](../data/line.tres), and `ScrapLine.scrap_for(spec)` gives a load's number.

`output`, `shreds` and `scrap_remainder` count scrap. `pending` counts whole ingots. Older First Block saves lack both `scrap_remainder` and `legacy_shredded`. Convert their loose shreds once and keep the IDs of loads already paid at a different rate in `legacy_shredded`. Unprocessed loads use current rates.

## Start the game

[My Plot](../scenes/plot.tscn) is the default entry scene. It inherits [The First Block](../scenes/first_block.tscn) and sets `custom_plot`. [PlotLayout](../scripts/salvage/plot_layout.gd) owns placement, rotation, validation and layout storage. Its 21 × 15 grid runs from −X to +X and −Z to +Z. One clockwise turn on the grid applies −90° of yaw. [Plot editor](../scripts/ui/plot_editor.gd) edits a draft. Saving restarts the scene and generates fresh salvage mounts from the layout. Use `.\tests\verify.ps1 -Suite plot_smoke` for the isolated startup and editor smoke check.

Open First Block directly for the demo. The player starts on foot beside the ramp. The factory is parked facing +X. [Main](../scripts/main.gd) binds the three stations, player, effects, HUD, save and completion events. [SiteManager](../scripts/systems/site_manager.gd) builds the terrain and block manifest before loading progress. Geometry is created at runtime.

## Workshop storage

[WorkshopRack](../scripts/factory/workshop_rack.gd) builds two fixed stations on the crawler. They reuse the modular side frames and shelf plates. [WorkshopSlots](../scripts/factory/workshop_slots.gd) defines the 5 cm component unit, 40 U clear width and usable depths of 15 U or 21 U. Its placement and save checks use the same rotated footprints. See the [component standard](DEVICE_STANDARD.md#shared-components) for recipe dimensions. Older rack components use whole units from the moment they are built. Their original dimensions remain available for drawing the source geometry and checking earlier saves.

A stored part keeps its original ID in `line.dropped`. Its `racked_parts` entry holds `[row, column, depth, "unit"]` with column and depth in 5 cm steps. This applies to upright boards too. Loading preserves grid positions, then snaps older parts to the nearest open space. This includes free board coordinates (`"upright"` and `"edge"`), 10 cm columns and retired board rack rows. Overflow stays available as loose cargo.

[ScrapLine](../scripts/factory/scrap_line.gd) tracks the iron in hand and on the rack. Smelter output is the remaining Metal balance. Older saves start with all Metal at the Smelter. [Line settings](../data/line.tres) limit batch size and shelf capacity to the space available on the tray and racks.

## Workshop radio

[WorkshopRadio](../scripts/factory/workshop_radio.gd) is a station mounted across from the sleeper. [Radio settings](../data/radio.tres) hold the stations (a name and a list of Ogg Vorbis songs, played in turn and round again; any number of either), listening ranges, gain and filter values. A programme clock runs on while the radio is off or tuned elsewhere and from map to map, and each station starts the session at a random moment. The physical speaker stays active beyond earshot. A ray from the grille to the listener checks for obstructions, and a dedicated audio bus filters only the music. The bus is removed when the radio leaves the scene. The crawler ramp is open.

Frontier FM plays *Dust on the Sills*, *Washing on the Line* and *Porch Light Left On*; Orbit AM plays *Night Shift*, *Greenhouse Window* and *Empty Platform*. The songs ship with the game. To regenerate them offline, run `python tools/radio/compose.py` with NumPy and SoundFile installed; [the generator](../tools/radio/compose.py) writes into `audio/radio`. *Dust on the Sills* and *Night Shift* are 80-second loops with no ending, listed under `loops` in the settings, so the radio eases them in and fades their last six seconds out. The others have their own beginning and end. The runtime needs no Python packages.

## Follow a load

My Plot stores wide doors at the lowest numbered slot in each opening. The `single_door` and `double_door` values reserve two and four positions respectively. The previous `door` value retains a single slot. Both leaves share the layout anchor and have distinct salvage IDs. [Road plates](../data/objects/road_plate.tres) are individual ground-level mounts with upward-facing bolts. The player walks on the level yard underneath them and loose loads collide with the plates.

My Plot layout version 4 adds a `storage` dictionary. [Storage layout](../scripts/salvage/storage_layout.gd) records coordinates in millimetres and rotations in quarter turns. Each shelf plate references two supports. The mounting code locks both supports until their plates are taken, and locks wall panels behind shared brackets. Versions 1–3 still load. Old wall shelves convert to individual trays and brackets on the new 10 cm grid.

[Storage placement](../scripts/player/storage_tool.gd) fits the saved design. [Shelf drops](../scripts/player/shelf_drop.gd) check the carried footprint and overhead clearance during salvage. ScrapTown tracks every resting component separately so removing a cover leaves the rest of the machine supported. This occupancy resets with the salvage session.

1. [First Block](../scripts/sites/first_block.gd) builds the vehicle batteries and welded supports, stacks, gate and fence. [SalvageManager](../scripts/salvage/salvage_manager.gd) stores removed IDs and partial durability. The last successful tool action moves a load into the player's hands. The gate lock exposes the weld. Perimeter fence sections stay locked until the player walks through the opening.
2. [Town layout](../scripts/salvage/town_layout.gd) mounts Repair 06 and its office desk, the two-storey Mill 05, Bay 04 garage, the three modular halls (Metal Shack, Storage and Workshop), fifteen freestanding objects, six street jobs and the modular parts of three parked vehicles. [ScrapLine](../scripts/factory/scrap_line.gd) stores progress per joint. [SalvageTool](../scripts/player/salvage_tool.gd) checks the camera hit. [Connections](../scripts/salvage/connections.gd) matches the selected tool against that joint. The final fastener releases a [physical component](../scenes/salvage/scrap_component.tscn). Device parts and modular storage pieces remain at their mounts in `line.ready` until **E** transfers them to `line.held`. Other loads drop onto the ground or upper deck.
3. [ScrapTown](../scripts/salvage/scrap_town.gd) moves the original part between world, hand and hopper. A live ID has one owner. Mounted loads are frozen. Only dropped loads on the ground simulate physics. Deck loads stay fixed. A failed transfer leaves the source intact.
4. [Processing stations](../scripts/factory/processing_station.gd) show timed work. The Shredder accepts one metal load and leaves scrap in its output. It refuses motors, loose boards and unstripped mixed loads. E transfers output to the carried shreds counter. E at the Smelter queues ingots. [GameState](../scripts/systems/game_state.gd) owns balances and purchases. The rate settings are in [line.tres](../data/line.tres). Press E at the Workbench with empty hands or a valuable part to open the six crafting recipes.
5. The first gate crossing sets `block_exited`, saves and pauses on a results screen. Continuing allows further salvage within the outer boundary. A completed save resumes inside without replaying the results.

## Author a modular object

The standalone computer, electrical cabinet, industrial fan and electric generator recipes below exist for First Block save compatibility. Fresh yards and both My Plot menus omit them. First Block reconstructs only devices with saved bolt work, carrying, position or rotation. My Plot skips their old grid and floor placements when loading.

The [washer](../data/objects/washing_machine.tres), [electrical cabinet](../data/objects/electrical_cabinet.tres) and [dumpster](../data/objects/dumpster.tres) share the same mounting and processing code. Choose the cabinet as a reference for several boards that can travel independently. Its panel exposes three parallel branches. The shell requires all three boards, then the plinth requires the shell. The dumpster uses two independent lids, four supporting walls and one base. Its 1.85 m release radius leaves room to reach the lower fasteners.

The [refrigerator](../data/objects/refrigerator.tres) has separate liners, two doors, a motherboard behind the controls and a rear compressor. The [microwave](../data/objects/microwave.tres) exposes its motherboard, transformer and magnetron through three separate openings. Both use [shared frame and housing geometry](../scripts/salvage/service_art.gd). The line snapshot marks the new designs with `separate_covers`. The `shared_heaters` marker tracks the washer, dryer and dishwasher revision. Older First Block saves with fastener progress retain the corresponding legacy recipe for each started machine.

The [device standard](DEVICE_STANDARD.md) describes appliance recipes, physical mounting patterns and frame ownership. The washer and microwave use `assembly` on [Appliance](../scripts/salvage/appliance.gd), which resolves shared components before placement. The final entry owns the brackets and automatically requires every preceding load. First Block stores `line.legacy_appliances` to preserve the original recipe of each started machine in older saves.

The washer front uses [Porthole panel](../scripts/salvage/porthole_panel.gd) for the sheet, seal and collision around the opening. The washer base is `freestanding`. It has no joint targets. **E** checks the prerequisites and records an empty work array only after pickup. An absent work entry means the base is still at the machine.

[Device carry](../scripts/salvage/device_carry.gd) moves the original mounted bodies together, including parts waiting at their mounts. An individual part in `line.held` and an assembly in `line.held_device` are mutually exclusive. Moving a device leaves the fastener history untouched. First Block stores changed origins in `line.device_positions` and restores the assembly after creating its parts. My Plot resets salvage moves when the saved design reloads.

The [industrial fan](../data/objects/industrial_fan.tres) has two independent routes to a Workbench load. The grille and blades hide a motor. A separate control cover protects the board. Only the stand requires both routes. The [toolbox](../data/objects/toolbox.tres) instead has three metal loads in a single sequence. The socket set travels with the tray.

The [locker](../data/objects/metal_locker.tres), [shelving](../data/objects/storage_shelving.tres) and [desk](../data/objects/office_desk.tres) stand on the ground inside separate buildings. The three shelf trays have independent bodies with clear gaps between them. The desk drawer and desktop can come off in either order. The locker door and rear panel can also come off independently.

The three machines along the fences use separate IDs from the existing single-load machinery in the halls. The [air compressor](../data/objects/air_compressor.tres) needs the guard off before either the motor or head. Both must come off before the tank. The [generator](../data/objects/electric_generator.tres) has two independent board IDs behind a single panel. Its frame supports both boards, the engine and the alternator. The [water pump](../data/objects/water_pump.tres) places four screws inside a round cover and a single bolt at the impeller hub. The [motor assembly](../data/objects/motor_assembly.tres) has a shroud, motor and bed. The pump and standalone motor share [drive art](../scripts/salvage/drive_art.gd). Use the starter tools to recover intact motors.

1. For a plain ModularObject, copy the computer resource and give the new object a title and art script. Add one dictionary per detachable assembly. Use an immutable local `key`, player-facing `title`, `kind`, local `center`, full box `size` in metres and optional Euler `rotation` in degrees. Place the service face on local +Z. The art script's static `build(shell, spec)` draws that assembly in its own local space. Keep trim parented to the shell so the entire assembly travels together.
2. Put access covers and supported parts before their supports. Each `requires` entry references an earlier key. The front panel requires the door, the drum requires the front panel, and the washer base requires all preceding loads. Branches remain independent. You can take the motherboard with the drum still inside.
3. Use `kind = "panel"` and `connection = "screw"` for four corner screws. The default inset is 95 mm. For other mounts, supply local XY `points` and either one `connection` or a matching `connections` array. Use screws or bolts for starter tools. Inspect sight lines from ground level. Each head has a collider on the part's body. The panel and its main collider stay flush with the frame even with just one screw left. For `ScrapLine.device_part` recipes the part stays in its seat after release and blocks dependent loads until pickup. **G** checks clearance using the full dimensions of the loose part.
4. Give each ordinary part a positive `scrap` value. Each `board` uses only `electronics`. Additional boards need distinct keys and their own prerequisites. For one mixed load set positive `scrap` and `electronics`, plus `board_count` for the number of boards inside. A metal-only part has no boards. Each completed board pays into GameState's Circuits balance. Use `kind = "motor"` with a positive `scrap` yield for the close-up below.
5. In [town_layout.gd](../scripts/salvage/town_layout.gd), call `recipe.mount(parts, instance_id, origin, yaw_in_radians)` in the catalog builder. Use a unique stable instance ID without a slash and a ground-level origin. Allow walking and drop clearance on each service side. Set the resource's `map_symbol` for the [map](../scripts/ui/block_map.gd). For ordinary props it draws one marker per outdoor object at this origin until all parts are detached. Loose pallets keep their own markers. The four industrial symbols have distinct initials in the equipment legend. A letter dims when the last instance of its type is dismantled. Duplicate placements reuse the resource while each stores independent progress under keys such as `washer_01/top`.
6. For furniture, pass the optional hall ID (`shack`, `shed` or `workshop`) as the fifth argument to `mount`. The current map has room for one furniture name per hall. The hall affects map placement and visibility only. To reduce draw calls, ScrapTown hides mounted furniture until a wall, shutter, roof section or through-opening exposes the interior. Reloading derives visibility from the same part IDs. Pallets are independent of the building and their release checks both the landing area and a ray from the source so they cannot appear across an intact wall.

The version 7 save stores sparse work arrays and the same dropped, held and processing IDs as building components. Objects with no saved entries start intact. The current equipment IDs are `compressor_01`, `pump_01` and `motor_01`. Preserve the order of points as well as IDs and yields. A consumed board stays detached and has no live load. The validator rejects duplicate ownership, missing screws, violated dependencies and a board inside the Shredder.

## Modular buildings

The [Metal Shack blueprint](../data/objects/metal_shack.tres) expands into a [ModularBuilding](../scripts/salvage/modular_building.gd). It extends [ModularObject](../scripts/salvage/modular_object.gd), uses the shared fastener, dependency and yield checks, and retains the original underscore separator for hall IDs. All 16 parts keep their previous names and rewards. [Storage](../data/objects/storage.tres) and the [Workshop](../data/objects/workshop.tres) use the same generator.

- Place a recipe with `mount(catalog, instance_id, origin, yaw)`. The resource sets the paint, bay number, panel insets, pipe heights and each part's local geometry. The origin is at ground level. Each part's local +Z faces the player. The mount computes a separate release point per face. For walls and roofs, the last fastener sets the lateral drop position. The drop search checks both pallet clearance and the path past other walls.
- The [front wall art](../scripts/salvage/shack_art.gd) and [collision shapes](../scripts/salvage/scrap_component.gd) share `opening` and `opening_y` in metres relative to the wall center. Four box shapes on the same frozen body surround each aperture. The fitted window or fan blocks the opening. The window and fan carry `opens_hall` so their removal reveals the locker even with the shutter closed. The guard alone does not. On release the four wall shapes disable and the compact pallet collider takes over.
- Five walls have four screwdriver joints apiece. The window frame and guard each have four. The exhaust fan, shutter and two roof sections each use two wrench bolts. Four corner beams use two seized bolts each. The generator has one normal and one seized bolt. The 46 joints produce 16 loads for **52 Metal and 2 Circuits** once processed. Locker 17 is separately mounted and counted.
- Front A requires the window. Front B requires the guard and then the fan. Each corner post requires its own roof section and both adjoining walls. The shutter has its own ground rails. The generator can leave through any dismantled entrance. It retains the original mixed load and one Workbench board. The fan travels as one metal assembly. Glazing, roof stacks and labels travel with their parent assemblies.

### M19.1 rectangular footprints

[BuildingBlueprint](../scripts/salvage/building_blueprint.gd) takes `width`, `depth` and `floors` in cells. My Plot uses `editable_frame` for 6 × 6 × 3 m structural cells. [FrameTool](../scripts/player/frame_tool.gd) projects the player's aim onto empty frame faces. Each fitting is saved by local face, column and row. Wall slots are 1 m wide. Roof slots span 1 m in X and 3 m in Z. Each cell has two rows of six plates. A center rail supports the inner ends. [ScrapTown](../scripts/salvage/scrap_town.gd) updates the affected frame's prerequisites and adds or removes only the changed body. Layout version 2 reads version 1 buildings at their original 3 m spacing.

The [Bay 04 blueprint](../data/objects/garage.tres) retains automatic sheets. First Block duplicates its presets and selects `wide_grid` for 5 m bays or `legacy_grid` for earlier single panels. A shuttered hall specifies custom bay dimensions. Local +Z is the entrance side. The origin is at the center of the ground footprint. `dimensions()` returns grid dimensions in world X, Y, Z order before rotation and overhangs. `expand()` creates a fresh ModularBuilding and `mount()` applies the normal world transform, fasteners, drop points and prerequisites.

```gdscript
var blueprint := BuildingBlueprint.new()
blueprint.width = 3
blueprint.depth = 2
blueprint.floors = 1
blueprint.mount(catalog, "example_01", origin, PI / 2)
```

- Choose a unique instance ID and leave working space around all four outside faces. The current generator accepts 1–32 cells on either horizontal axis and one or two storeys. A failed `validation_error()` check provides the reason and `expand()` returns null for an invalid blueprint. There is no automatic check against the yard bounds or existing buildings.
- Indices increase from local negative X to positive X and from rear to front. By default the opening replaces the middle front panel, choosing the left of the middle two on even widths. The base terrain supplies the walking surface. Interior edges are open unless the blueprint specifies a partition. Each 5 m wide roof spans a continuous run of occupied cells and carries its own trim. Single-storey roof bolts remain at the front. One post occupies each perimeter junction and requires all adjacent panels and roof strips. The [garage art](../scripts/salvage/garage_art.gd) attaches stripes, badges, interior bracing and fascia lettering to the corresponding assemblies.
- [Town layout](../scripts/salvage/town_layout.gd) places `garage_01` at (30.5, 0, −57.5) at a yaw of π. Its footprint is 10 × 10 m, with a clear 4.76 m entrance between the posts. Twenty-one individually bolted sheets yield 21 Metal, two bolted roofs yield 10 and eight perimeter posts yield 16. The beams add 48 Metal. The fittings add 5 Metal and the partition and its post add another 5. All are physical metal loads. The [map](../scripts/ui/block_map.gd) transforms the footprint and entrance into yard coordinates and counts remaining parts per instance.
- Version 7 saves continue to store sparse progress by stable ID. A new placement has no saved work. Examples include `garage_01_wall_front_1_sheet_1`, `garage_01_roof_0` and `garage_01_post_1_2`. Keep dimensions, entrance, attachment order and yields fixed for a shipped instance unless its saved progress is migrated. Each new footprint needs a check for older saves with dropped cargo.
- The [construction plan](../implementation_stages.md#cell-based-building-construction) places conversion of the existing halls in M19.6. The original three buildings retain their existing layouts and keys.

### M19.2 shared building modules

The [module library](../data/objects/building_modules.tres) supplies structural templates, fastener positions, material yields and the order of the fittings. [BuildingModules](../scripts/salvage/building_modules.gd) copies each template and gives it a placement, key and local dependencies. Default walls are solid. Set `wall_fittings` on a blueprint before mounting it to change selected panels.

```gdscript
blueprint.wall_fittings = {"wall_right_0": "vent", "wall_right_1": "window"}
```

- Use `wall_<edge>_<index>` with `front`, `rear`, `left` or `right` and a zero-based index. An invalid edge, missing panel, entry bay or unknown fitting fails validation. Choose a window or vent at design time. The demo has no construction mode.
- Both inserts use a 1.20 × 1.04 m opening centered 1.66 m above ground. The opening's four wall collision boxes stay with the wall. The insert loads use individual colliders. Their outward offsets and pickup positions rotate with the panel. The window has four screws. The vent guard has four screws and blocks the two fan bolts. A wall stays locked until every fitted load has left it. Every post still requires its adjacent walls and supported roof strips.
- For example, `garage_01_wall_right_0_guard` must come off before `garage_01_wall_right_0_fan`. Finishing the guard and fan unlocks `garage_01_wall_right_0`. The two fittings and the wall yield 1, 2 and 3 Metal respectively after shredding and smelting.
- The [save manager](../scripts/systems/save_manager.gd) recognizes earlier version 7 saves by the absence of `line.legacy_garage`. It copies the original four screw values for each affected panel. The exemption lasts only while that work remains unchanged. A completed old panel includes its fittings, so they leave the catalog without additional credit. A partial panel keeps its existing progress and requires the new fittings before another screw can turn. The original delivery state stays with the wall.

### M19.3 shared walls and interior partitions

Use `partitions` on [BuildingBlueprint](../scripts/salvage/building_blueprint.gd) to close selected edges. Each `Vector4i` names two adjacent cells as `(x1, z1, x2, z2)`. Coordinates start at the rear left, before rotation. All other shared edges stay open. The example below places the Bay 04 divider between the two rear cells.

```gdscript
var bay := BuildingBlueprint.new()
bay.width = 2
bay.depth = 2
bay.partitions = [Vector4i(0, 0, 1, 0)]
bay.mount(catalog, "example_02", origin, PI)
```

- **Edges.** The generator normalizes each cell pair to the wall's normal axis and starting grid junction. Naming either side, or naming both repeatedly, creates one panel with one ID. The example expands to `example_02_partition_x_1_0`. Reordering declarations leaves the screw order and IDs intact. A flood fill from the entrance rejects layouts with unreachable cells. Out-of-bounds, repeated-cell and diagonal pairs are invalid.
- **Supports.** Both ends of every panel add their requirements to the same grid of posts. Steel frames include all interior junctions. Other layouts add interior posts at the ends of partitions. A corner or T junction shares a single post. Each roof strip holds every post along its sides until removed. In Bay 04 the new center post requires both roofs and the partition. The rear middle post also requires the adjoining exterior panels. The divider adds 3 Metal and the center post adds 2.
- **Interaction.** A partition uses the ordinary wall recipe. [ScrapComponent](../scripts/salvage/scrap_component.gd) mirrors the screw heads on the reverse face. Four through-sockets share one array of four progress values. [ScrapTown](../scripts/salvage/scrap_town.gd) prefers clear ground near the last screw on the working side. The wall releases as a single pallet. The map draws the same edge until that release. Only an exterior opening reveals enclosed furniture.
- **Compatibility.** If `line.legacy_partition` is missing, the loader checks for previous work on the rear center post and for dropped pallets overlapping either new assembly. In either case it records the earlier open layout, removes both new IDs from that save's catalog and drops the partition prerequisite from the rear post. Its existing supports still apply. The choice persists after moving cargo. A save with the open layout cannot also claim either new load.
- **Limits.** Dividers are solid single-cell panels. Only exterior walls take window and vent inserts. Access validation checks cell connectivity. The level designer still needs to check walking and drop clearance with furnishings in place.

### M19.4 upper floors and stairs

[Mill 05](../data/objects/mill.tres) is a 2 × 4 × 2 blueprint at (30.5, 0, −87.8). The 10 × 20 m footprint is the minimum for a straight flight, two landings and walkways on both sides. Two-storey plans currently exclude optional fittings and partitions. The upper window band belongs to its panel. Eight nearby fence spans are taller to keep a running jump from the upper deck inside the locked yard.

- **Geometry.** [BuildingModules](../scripts/salvage/building_modules.gd) generates one 3 m high deck with a 1.8 × 10 m opening, one stair flight rising toward local −Z and full-height posts. [Mill art](../scripts/salvage/mill_art.gd) draws sixteen treads. A single sloped collider supports smooth walking and four boxes leave a real opening in the deck. Upper screws face inward. Roof bolts face down over the top landing. The map uses the player's local height to switch wall outlines and counts the entire building.
- **Order and yields.** Eleven ground panels and twelve upper panels yield 3 Metal each. Both roof strips yield 5 each. Clear the upper walls and roof to unlock the flight (4). The flight holds the deck (8), and the deck and adjacent assemblies hold twelve posts (2 each). These are 39 separate loads and 115 Metal after processing.
- **Access.** [ScrapTown](../scripts/salvage/scrap_town.gd) checks the player's feet and loose pallets of any origin against the building's local footprint before turning stair or floor bolts. Upper releases and manual drops require clear deck space away from the opening. Carry a load out if a release is blocked. Saving keeps pallet positions in three dimensions. The player returns to the ramp on load.
- **Old slots.** A version 7 slot missing `line.mill_layout` predates the mill. After validation, the loader moves conflicting pallets to free positions beside the shell or under the deck. It tests 40 positions. An unusually dense stockpile can exhaust them and leave a pallet in its old position. The next save records the marker.

### M19.5 irregular footprints and presets

[Repair 06](../data/objects/repair_shop.tres) is a new single-storey workshop at (30.5, 0, −70), turned −90°. A two-by-two grid with the front right cell omitted leaves 75 m² under cover. Two front entrances open at different depths. The window in the recess unlocks the supporting panel. The inside post depends on that panel and both roof strips. The desk stands independently.

- **Shape.** In [BuildingBlueprint](../scripts/salvage/building_blueprint.gd), `omitted` lists zero-based (x, z) cells from the rear left. The generator finds continuous runs along each axis and places one face at either end. A front opening removes the corresponding face. The roof follows each depth run. A post only carries roof runs touching that junction. Split runs after the first add a coordinate suffix to the key. Full rectangles keep their original keys. The flood fill checks access from the main entrance after omissions and partitions.
- **Presets.** Optional [BuildingPreset](../scripts/salvage/building_preset.gd) resources supply a style, paint, entrance columns, fittings and one floor furnishing. The index is `posmod(variation_seed, presets.size())`. Seed 6 selects the [red workshop](../data/objects/repair_preset.tres). Seed 7 selects the green, single-entry variant with a rear window and no desk. To try that variant, duplicate the blueprint and mount it with a new instance ID. Keep the seed, preset order and mask stable on shipped IDs. The save records progress against those IDs.
- **Placement.** The furnishing uses a cell center, horizontal offset and local yaw. Its rotated boxes must fit inside the usable cell. The shop transform rotates its joints, collision, releases and map marker. The map fills only occupied tiles and tracks the 17 shell loads separately from the desk. A cleared shell can still contain an unpaid desk.
- **Yield.** Six panels at 3 Metal each, one window at 2, two roofs at 5 and eight posts at 2 give 46 Metal. The drawer, top and frame add 1, 2 and 3. All 20 loads pass through both machines.
- **Compatibility.** A version 7 slot without `line.repair_layout` gets a one-time check of loose loads against mounted boxes near the ground. A conflicting pallet moves to a free aisle or floor position. A pallet in the empty corner stays put. An unusually dense stockpile can exhaust the local search and leave a pallet in its old position.
- **Limits.** Presets and omissions currently apply to single-storey plans. Entrances use the frontmost occupied cell of a column. The shape check verifies grid connectivity. Check actual walking clearance and fastener sight lines in a mounted instance, especially in enclosed courtyards and furnished cells.

### M19.6 Metal Shack conversion

[ShutterHall](../scripts/salvage/shutter_hall.gd) is an optional resource on [BuildingBlueprint](../scripts/salvage/building_blueprint.gd). The original building's shutter spans the middle of the front face. Long walls and roof sections each stay together as a single load across cell boundaries. Creating a second instance with a different bay size changes its shell, bolt positions, roof spans and entry without changing the shipped blueprint.

| Original measurement | Generated Metal Shack |
| --- | --- |
| Footprint and wall height | 2 × 2 bays, each 4.5 m wide, 3.3 m deep and 2.85 m high. Total 9 × 6.6 m at (15, 0, −61), facing −Z. |
| Entrance and front panels | Centered 2.4 m shutter between two 3 m panels. The shutter plane sits at local z = 3.15 m. |
| Cutouts | Widths of 1.84 m and 1.2 m, each 1.04 m tall with center 1.66 m above ground. |
| Roof | Two 4.64 × 6.88 m sections with 0.14 m overhang. The stacks stay on their original sides. |
| Mounts and value | Same 16 IDs and 46 joint indices. Processing yields 52 Metal and 2 Circuits. Independent Locker 17 still yields 7 Metal across three loads. |

[BuildingModules](../scripts/salvage/building_modules.gd) supplies wall, support, roof and fitting templates. The shared fitting builder sizes the frame around the wider cutout and preserves `window`, `vent` and `fan` for saves. The [building composition resource](../data/parts/building.tres) sets the shell and generator yields. There is no save version change. The existing two-bolt migration remains active for older saves.

The [map](../scripts/ui/block_map.gd) draws the mounted walls, posts, shutter and local entrance. An intact shutter appears as a double line. A removed shutter reveals the entry arrow. The locker uses its own instance ID, so a clear building can still contain it. [Town layout](../scripts/salvage/town_layout.gd) rotates its offset and facing with the shack.

The shuttered layout currently requires one rectangular storey with a clear interior. It permits one window and one vent on the front and uses two roof sections and four corner beams. It rejects omitted cells, partitions, additional presets and layouts with insufficient clearance for the inserts. Check sight lines and fit in the yard separately after changing dimensions.

### M19.6 Storage conversion

[Storage](../data/objects/storage.tres) uses the shuttered blueprint at (16, 0, −78), facing −Z. Its two-by-two grid of 4.2 × 3 m bays preserves the 8.4 × 6 m shell, 2.65 m walls and centered 3.4 m opening. The red shutter, cooling unit model and upper-first bolt order on the shutter and posts come from the hall resource. The louvers still travel with the front walls. The two 4.34 × 6.28 m roof sections remain intact loads.

| Assembly | Loads | Fasteners | Metal | Circuits |
| --- | ---: | --- | ---: | ---: |
| Five wall panels | 5 | 20 screws | 15 | 0 |
| Roller shutter | 1 | 2 bolts | 4 | 0 |
| Roof | 2 | 4 bolts | 10 | 0 |
| Corner beams | 4 | 8 seized bolts | 12 | 0 |
| Cooling unit | 1 | 1 bolt and 1 seized bolt | 6 | 2 |
| **Storage** | **13** | **36** | **47** | **2** |

Each corner beam requires its roof section and both adjacent panels to come off first. Wall and roof pallets search for a clear landing near the last fastener. The [shelving](../data/objects/storage_shelving.tres) rotates with the building at local (−2.12, 0, −0.6) and 9° relative yaw. Its five loads yield 10 Metal separately. The live map keeps the shelf marker when the building is clear. The map can still get crowded when multiple pallets are left together.

All 13 `shed_` keys remain stable. [SaveManager](../scripts/systems/save_manager.gd) writes `line.storage_layout = true` in version 7. When the marker is absent, it expands stored wall pairs to `[left, right, right, left]` before validating the save. This preserves the fraction of work completed and ownership of loose, carried, machine and paid loads. The other eight assemblies keep their original joint indices. A mixed layout fails validation before state is applied.

### M19.6 Workshop conversion

[Workshop](../data/objects/workshop.tres) completes the conversion of the three original halls. Its four-by-three grid at (−15, 0, −61) faces −Z. Bay spacing of 2.8 × 2.933… m preserves the 11.2 × 8.8 m footprint. The 3.35 m walls leave a centered 4.2 m shutter between two 3.2 m panels. The rear wall spans 10.6 m. Its upper screws are reachable from ground level at 3.11 m. The 5.74 × 9.08 m roof sections each take their raised windows with them.

- [ShutterHall](../scripts/salvage/shutter_hall.gd) selects the twin-cylinder compressor and the raised roof windows (`clerestories`). The generator rejects a roof that also has stacks. [ScrapComponent](../scripts/salvage/scrap_component.gd) reads the mounted part's model, bay and roof details. The old hall builder and its fallback bolt positions have been removed.
- The Workshop has the same 36 fasteners and rewards as Storage. The 13 `workshop_` loads yield 47 Metal and 2 Circuits, including the shop compressor. The desktop, drawer and frame yield 6 Metal separately. The [office desk](../data/objects/office_desk.tres) has local offset (3.2, 0, −0.9) and yaw −26° in the hall. It retains its world pose and independent map marker when the building is dismantled.
- Version 7 records `line.workshop_layout` independently of `line.storage_layout`. The two halls share the wall migration above. A save from the previous build keeps all four Storage screw fractions while converting only Workshop pairs. The eight non-wall loads retain their original bolt order, including upper-first shutter and beam bolts.
- The three halls together still yield 146 Metal and 6 Circuits across 42 loads, excluding furniture. The [hall fixture](../tests/hall_fixture.gd) checks the original Storage and Workshop measurements, tool requirements, support lists, release points and payments independently of the generator.

### M19.7 steel frame in Bay 04

Set `steel_frame = true` on a standard single-storey [blueprint](../data/objects/garage.tres). The flag supports partitions, fittings and omitted cells. Halls and upper floors retain their previous structures. The generator rejects those combinations with steel until stairs and nonstandard bays have framing rules.

- Each occupied cell contributes four junctions and four undirected edges. Generate one column per junction and a pair of beams per edge, even along a shared interior boundary. The local key `rail_z_1_1_0` runs one cell along +Z from grid location (1, 1, 0) in X, level, Z order. Rotation and world placement leave this key intact.
- Wall panels mount outside the steel. The existing partition fits beneath the overhead beam. Panels spanning both endpoints retain both beams. Roof strips retain only the upper beams. Each column requires all incident beams. Build this graph first, then publish the parts in removal order so each prerequisite already exists.
- [Steel art](../scripts/salvage/steel_art.gd) presents the cut face upward on a recessed beam and downward overhead. Each member has two `steel` joints, each 25 cm from its end. Plasma uses the existing 3 m component reach. The powered cutter upgrade unlocks both plasma and weld cutting.
- The 5 m exterior face has three 5/3 m wide sheets. Each has two wrench bolts at the upper beam and two at the recessed beam. Number sheets 0 to 2 from left to right outside the wall. Only sheet 1 carries any existing window or vent. All three must come off before either beam is released. The 21 sheets yield 21 Metal, keeping the full job at 105 Metal across 60 loads.
- Version 7 saves record `line.wide_cells` for the grid and `line.steel_frame` for the garage. An old slot with unfinished or completed work on any relocated building, pump or motor, or a loose pallet east of x = 20.5, keeps the earlier 3 m grid. Both layouts record `line.steel_frame` and reuse the per-joint progress arrays. Upgrade an unmarked garage only if it has the modern divider, no garage work and no pallet in the way of a shifted wall. Otherwise keep the prior recipe, including its original post bolts. Validate work against the saved layout before loading it.

Run `.\tests\verify.ps1 -Suite m20,m21,m29` for older layouts. The [steel test](../tests/m29.gd) walks from the ramp across the ground beams. It then uses standing camera rays and accelerated processing to strip an entrance corner separately and process all 46 original steel garage loads. The [sheet test](../tests/m30.gd) covers the 60-load version, partial bolt saves and walking through the middle opening. The garage render pass also captures the bare grid and a cut on the entrance beam.

## Vehicle disassembly

The [vehicle recipe](../data/objects/vehicle.tres) is shared by the pickup, van and tanker. [Town layout](../scripts/salvage/town_layout.gd) uses the same parking centers as [block_cars.gd](../scripts/sites/block_cars.gd). Each instance has its own paint, title and IDs, from `vehicle_01/door_l` to `vehicle_03/wheel_4`. The grille points toward +Z. [Vehicle art](../scripts/salvage/vehicle_art.gd) draws in each part's local frame. The hood includes the grille and upper cover on one pallet. A side pallet starts its search outside the running board at that part's longitudinal position. The front group releases beyond the bumper. The chassis rests on a solid skid with or without the wheels.

Each vehicle has 12 modular loads with 38 fasteners, a rear battery and four welded assemblies. The rear battery remains an independent two-board job. The ECU exposed behind the hood is a third, standalone board. Its two screws and the radiator's two bolts can be undone in either order. The engine is a metal load and requires both to be off. The enclosed bay skips drawing its three internal loads until the hood or either fender comes off. Visibility is independent of permission to detach a part. The HUD combines both sets of IDs into one counter.

| Welded support | Must be off first | Metal |
| --- | --- | ---: |
| `CarCabNN` | Both doors | 6 |
| `CarHoodNN` (engine cradle) | Hood, both fenders, ECU, radiator and engine | 3 |
| `CarBedNN` | Rear battery box | 5 |
| `CarFrameNN` | All four wheels and the other three welded supports | 8 |

Each recipe entry names a support. [SiteManager](../scripts/systems/site_manager.gd) binds the qualified component IDs to the existing block mounts before taking the manifest. The same lists drive the cut blocker and save validation. The HUD and end screen count a carried load once. The starter tools yield 28 Metal and 6 Circuits per vehicle. Full processing yields 50 Metal and 6 Circuits.

## Street infrastructure

[Town layout](../scripts/salvage/town_layout.gd) mounts six jobs using four recipes. Together they add 21 loads to the 218 in the previous layout. No new save fields are needed. An older version 7 slot starts with these IDs intact. As with other additions to the layout, a previously dropped pallet might be close to a new fixture.

- [Utility line](../data/objects/utility_line.tres) spans ten metres along Storage. The four fasteners belong to one cable ID. The first pair is on clamp A and the second on B. Both poles require that cable to be off. [ScrapComponent](../scripts/salvage/scrap_component.gd) uses one body with a small collider at each clamp, leaving a clear path between the poles. The span is visual and stays mounted until the last bolt. [ScrapTown](../scripts/salvage/scrap_town.gd) searches for a clear drop near that bolt. Packing disables the second collider, replaces the first with the pallet collider and displays a [coil](../scripts/salvage/utility_art.gd) under the original ID.
- [Streetlights](../data/objects/streetlight.tres) have independent arms and electronics. A board's `powers` entry references an earlier local key. Mounting resolves both IDs. Removal of either part calls [switch_off](../scripts/salvage/street_art.gd) on that lamp. Reload derives the emissive lens from the two parts. No extra light sources or electrical network are simulated.
- [Road signs](../data/objects/road_sign.tres) keep the mounting rails on the post. Parking and exit artwork share a recipe and use distinct instance IDs. The panel must come off before the post.
- The [SCRAP service gate](../data/objects/yard_gate.tres) is a short internal fence. Each side panel carries its outer upright. Each inner post requires its panel and the gate leaf. The leaf releases near its hinges once the latch and both hinge bolts are off. The ends remain open so delivery routes are optional. The service gate never changes the perimeter lock or completion flag.

The [map](../scripts/ui/block_map.gd) draws the span, both utility poles and individual service fence sections from mounted parts. Lamp and sign markers follow their posts. Detached loads use the usual yellow markers.

## Workbench

[Crafting recipes](../README.md#workbench-crafting) live in [upgrade resources](../data/upgrades). The [crafting panel](../scripts/ui/upgrade_panel.gd) previews the same IDs that GameState selects on confirmation. A matching held component takes precedence over rack stock. Floor loads and partially paid legacy assemblies are excluded. Only iron is fungible. Consume iron at the Smelter first.

The line snapshot records an ordered array of spent part IDs for each newly crafted upgrade in `crafted`. Validation excludes those IDs from the live loads and historical scrap yield. Previously purchased upgrades retain their historical cost. A pre-crafting bench job returns its current load to the player or the deck, preserving any prior board payments.

## Saves

[SaveManager](../scripts/systems/save_manager.gd) validates IDs, joint counts, prerequisites, tool access, ownership and material totals against the live manifest. For each resource, the yield from consumed loads plus paid boards on live devices must equal stock, queued materials, carried materials and spending. Keep part IDs, joint order and historic costs stable. Use an explicit migration when changing those values.

The primary file, temporary file and backup are checked in that order. A newer primary disables saving. An interactive game without any new slot can import a version 6 yard save read-only. The import drops obsolete world fields and rejects loads, upgrades and earnings that cannot be accounted for inside the block. Legacy storage and Refinery IDs preserve existing purchases. Imported loose cargo can be unloaded at the Shredder.

### Metal Shack save compatibility

The demo still writes version 7. A missing `line.legacy_walls` identifies the previous two-bolt layout. [SaveManager](../scripts/systems/save_manager.gd) converts each wall's two fractions into four in clockwise order, starting at top left. The two left screws inherit the old left bolt's fraction and the two right screws inherit the right bolt's fraction. Overall work stays constant.

For a partly worked front wall, the original pair justifies only the inherited progress. Removing the new fittings unlocks further work. The next change to the wall drops this exception. A previously detached front wall retains its original three-Metal yield and owner. Its fittings are excluded from the restored catalog, progress count and purchase budget. Validation rejects a second set of work or payments for those fittings.

### Vehicle save compatibility

A missing `line.absorbed` identifies an older vehicle layout. Migration runs on the parsed candidate before validating ownership and balances. Completed wheel welds become four completed lug bolts. The old ID `block/CarWheel011`, for example, maps to `vehicle_01/wheel_1`, including a load in hand, on the ground or in the Shredder. Fractional weld work is distributed over the four lugs in order. The original two-Metal yield is unchanged.

A fully removed cab or engine bay in a legacy slot already included its fittings. Its support ID stays in `line.absorbed` so those fittings never spawn, contribute extra rewards or inflate the completion count. An older partial weld instead retains its exact remaining durability in `block.legacy_welds`. It cannot progress until the new parts come off. The exception disappears when the cut progresses. The purchase budget is calculated from the restored catalog, skipping loads already counted by the block.

## Verification

Use `.\tests\verify.ps1 -Suite plot_smoke,crafting_smoke` for the current crafting and rack smoke routes. Older milestone scripts and the yield tables above predate crafting. Some still call the removed teardown methods and require migration before a full run.

Run `.\tests\verify.ps1` from PowerShell. Use `-Suite m12,m13,m15,m26,m27,m28` for full building processing, all three hall conversions and save migration, `-Suite m19` for the twenty M19 objects, `-Suite m20` for the garage, `-Suite m21` for partition layout and migration, `-Suite m22,m23` for Mill 05, `-Suite m24,m25` for Repair 06 or `-Suite m14,m16,m17,m18` for the washer, motor, motherboard and multi-board jobs. Tests instantiate the demo with `interactive = false` and use isolated temporary files. Run one Godot process at a time. Suite numbers identify regression files and predate the [implementation roadmap](../implementation_stages.md). The [render script](../tests/render.gd) accepts `-- --washer-only`, `-- --objects-only`, `-- --appliances-only`, `-- --furniture-only`, `-- --industry-only`, `-- --vehicles-only`, `-- --street-only`, `-- --shack-only`, `-- --storage-only`, `-- --workshop-only`, `-- --garage-only`, `-- --mill-only` or `-- --repair-only`. The [profile script](../tests/profile.gd) samples 120 frames after 40 warm-up frames per view.

The historical results below predate the appliance redesign. The last full run before resizing the cells passed **788/788 checks**. On 2026-12-18 the wider grid passed 208 focused checks. The redesigned appliances have 38 and 14 fasteners respectively. See [the project board](../PROJECT.md) for the latest smoke run.

| Suite | Checks | Evidence |
| --- | ---: | --- |
| [First Block](../tests/m12.gd) | 116 | Three starting stations, six shop items, processing boards and casings, walking the first load up the ramp, saving both running machines, funding tools, opening the gate, crossing, continuing, reloading, all 114 vehicle fasteners, 12 vehicle welds, 36 reachable loose vehicle loads on reload, blocked engine access, 137 processed loads across the gate route, vehicles, buildings and fence, and the perimeter |
| [Metal Shack](../tests/m13.gd) | 22 | Two rotated placements, tool gates, window and fan sight lines, remaining sill collision, exposed locker, partial screw reload, beam order, all 16 loose loads reachable on reload and a walk from spawn to the window and back for two ingots |
| [Washer](../tests/m14.gd) | 50 | Two placements, all 44 fasteners from standing positions, wrong tools, partial saves, dropping the board, 16 pallets, processing the motherboard and motor at the bench, 20 Metal and 2 Circuits paid once |
| [Save import](../tests/m15.gd) | 34 | Version 6 import, backup and newer version protection, legacy vehicle ownership and partial cuts, two-bolt walls, dropped and in-process panels, absorbed parts, duplicate prevention and a second save/load |
| [Motor](../tests/m16.gd) | 36 | Tool selection, continuous hold, drag cancellation, opening order, camera and controls, bench occupancy, partial screw and open motor reloads, invalid jobs, one payout, smelting and legacy Shredder batches |
| [Motherboard](../tests/m17.gd) | 28 | Wrong tool, second screw first, partial chip lift, occupied bench, skipped prerequisites, single payout and legacy consumption |
| [Two-board devices](../tests/m18.gd) | 30 | Rotation, zoom, screw tray, mid-job reload on board two, invalid counts, stripped casing in hand, dropped and in the Shredder, one-time legacy batch recovery |
| [M19 objects](../tests/m19.gd) | 185 | All 225 fasteners across twenty jobs from standing positions, wrong tools, walking through three shutters and the service gate, alternate wall access, motor jobs, both generator board orders, clamp progress, lamp power, cable delivery and perimeter protection. Separate runs verify 126 Metal and 18 Circuits plus 12 Metal for the shutters, 48 Metal and 4 Circuits from street jobs, and 68 indoor and outdoor loads plus 21 street loads reachable on reload. |
| [Legacy garage](../tests/m20.gd) | 57 | 1×1, 2×2, 3×2 and 4×6 footprints, independent rotated copies, invalid inputs, ramp round trip through all four garage cells, seven exterior panels, two-sided partition, both roof orders, window and exhaust tool order, older saves, 22 one-time deliveries for 57 Metal and 22 loose loads on reload |
| [Partition layouts](../tests/m21.gd) | 13 | Invalid neighbors, access validation, reverse declarations, shared T junction, rotation, older slots with partial screw work, occupied floor space, rear-post progress and invalid support or payment claims |
| [Mill carry route](../tests/m22.gd) | 24 | Controller walk from the ramp, ascent, tool mismatch, upper release, blocked stair drop, saved landing pallet, recovery, descent, 3 Metal at the factory and a sprint jump at the perimeter |
| [Mill structure](../tests/m23.gd) | 17 | Rotated 3×5×2 plan, invalid layouts, stair pitch, deck collision, legacy cargo, 124 standing fastener targets, protected stairs, all 39 loads processed once for 115 Metal and an empty footprint after reload |
| [Repair 06](../tests/m24.gd) | 16 | Both entrances, open recess, two roof lengths, partial window screw, carried drawer reload, shared support, 56 fasteners, 20 single deliveries for 52 Metal and a clear footprint on reload |
| [Footprints and presets](../tests/m25.gd) | 17 | Rotated copies, reproducible variants, independent counts, invalid cells, disconnected areas, a courtyard, furniture bounds and migration of three dropped loads |
| [Metal Shack conversion](../tests/m26.gd) | 30 | Original positions, sizes, joint order and tools, supports, releases, yields, cutouts, stacks, resized copy, invalid layouts, map, independent locker and version 7 partial, held, loose and paid work across two reloads |
| [Storage conversion](../tests/m27.gd) | 35 | Original geometry and bolt order, rotated instances, corner supports, map and shelving, all five legacy wall records, malformed saves, partial screws, resumed shredding, pickup and single payment |
| [Workshop conversion](../tests/m28.gd) | 35 | Original geometry, raised roofs, compressor, desk, rear screw reach, legacy and intermediate saves, carried and paid walls, wrong tool, near-corner release, processing and reload |
| [Steel frame](../tests/m29.gd) | 21 | Shared edges, rotated L-shaped plan, entrance and interior traversal, plasma upgrade and wrong tools, legacy garage selection, partial cuts, support order, 46 deliveries and 105 Metal after reload |
| [Exterior sheets](../tests/m30.gd) | 18 | Four 5 × 5 × 3 m cells, 84 outside bolts, middle passage, wrong-side rejection, partial reload, beam locks and 60 loads for 105 Metal |
| [Audio](../tests/audio.gd) | 25 | Dummy mixer output and silence for tool and machine loops including plasma, tray and connector cues, old processing queues and mute |

The repair route walks from the ramp through the alley and both wings, detaches the drawer and carries it out of the recessed entrance. The rest of the teardown uses standing camera rays and repositions the player between jobs. The render pass covers both entrances, the desk, the window before and after release and the map before and after that change.

The mill route uses player movement for both trips, including the loaded descent. The full teardown separately repositions the player between jobs and accelerates tool and machine times. The mill render pass covers the entrance, stairs, landing, access prompt, map, opened wall, roof and return route.

The garage walking test uses player movement from the ramp, checks the roof above every cell, crosses the open front bays and reaches both sides of the divider. It starts on one side, saves and reloads, then finishes on the other. It walks the single load through the new opening and back to spawn. The processing and stockpile passes use standing camera rays at each joint, reposition the player between jobs and accelerate tool and machine times. An extra test mounts the same blueprint with a quarter turn in the test catalog. It undoes three screws on the original window, processes the second frame and reloads the save. After remounting the test copy, the map counts are 22 and 21 with exactly 2 Metal paid. The garage render pass shows both sides of the divider, the new passage, the center support prompt, the window, guard, exposed fan, the cleared openings from inside and outside, both map states, the exterior, entrance, interior, inner face of a panel, a screw, an opened wall, a missing roof and the shared support prompt.

The Storage and Workshop runs each capture eleven views. Compare the shutter and wall targets, exposed equipment, independent furniture and maps of the intact, open and cleared building. In the Workshop, the desk marker should remain after the final beam comes off. The render fixture grants the ratchet to remove the final beams. It uses an isolated game instance.

The dedicated shack run produced twelve captures in `user://`. They show the map, intact front, framed window, exposed locker, exhaust guard, fan, both openings, a wall screw, a partially stripped roof and the remaining posts and equipment. Two further map captures show the shutter removed and the shell cleared with Locker 17 still standing. The walking test uses controller movement and real camera targets. It accelerates tool work and station times.

The street run produced 16 captures in `user://`. They cover arrival, the map, both signs, the streetlight with its cover on, with its board exposed and after losing power, each cable clamp, the packed coil and the service gate before and after dismantling. The street walking test uses controller movement from spawn to the gate, checks collision before and after removal, passes beneath the cable, works both clamps and carries the coil up the ramp into the Shredder. It accelerates the individual tool actions.

The dedicated vehicle run produced 12 captures in `user://`. It covers the map, the three intact vehicles, the pickup's progressively exposed ECU, radiator, engine and empty cradle, and the side view before and after the door, fender and wheel come off.

```powershell
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --vehicles-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --street-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --shack-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --storage-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --workshop-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --garage-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --mill-only
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen --repair-only
```

The full render script also covers appliances, Workbench jobs, upgrading and the gate. Noninteractive captures use **Quit** because no player slot is opened. The interactive button reads **Save and quit** when saving is available.

### Rendering performance

**First Block entrance, 2026-12-20.** Add `--arrival-only` after `--offscreen` in the profile command below. This samples 120 frames after 40 warm-up frames. Both runs used the Compatibility renderer at 1280 × 720 on the RTX 3060 Laptop GPU. These short measurements exclude window presentation. They only cover the starting view.

| First Block entrance | Average FPS | 95th percentile frame time | Draw calls per frame |
| --- | ---: | ---: | ---: |
| Graphics update | 22.8 | 55.64 ms | 3,651 |
| Batched geometry and two shadow cascades | 92.9 | 13.95 ms | 947 |

The [geometry helpers](../scripts/systems/geometry.gd) share meshes and send each instance's color and finish to the [paint shader](../data/materials/paint.gdshader). Each moving head keeps a separate pivot and socket. The sun uses two cascades with the original 55 m range. Distant shadows have less detail, and small groups of fittings are culled separately from the main panels.

If the desktop throttles presentation, the following commands still use the GPU and require a graphical display. They draw frames without swapping the window buffers.

```powershell
godot --path . --script res://tests/profile.gd --disable-render-loop -- --offscreen
godot --path . --script res://tests/render.gd --disable-render-loop -- --offscreen
```

**M19.7 garage comparison before the grid resize, 2026-12-18.** Run the profile command with `--garage-only` after `--offscreen` for the arrival and four Bay 04 views. Both runs used 1280 × 720, Compatibility and the RTX 3060 Laptop GPU. Recessed beams have shadows disabled, which saved 93 draws at the entrance. The frame still adds 225 draws in this view. These short samples include timing variation.

| View | Original FPS | Steel FPS | Steel p95 | Original draws/frame | Steel draws/frame |
| --- | ---: | ---: | ---: | ---: | ---: |
| Arrival | 28.9 | 22.1 | 59.85 ms | 3,693 | 3,807 |
| Garage | 32.2 | 29.9 | 39.88 ms | 3,424 | 3,649 |
| Interior | 36.1 | 33.9 | 34.92 ms | 3,054 | 3,250 |
| Partition | 23.5 | 21.7 | 57.61 ms | 3,703 | 3,841 |
| Fittings | 44.9 | 38.0 | 32.41 ms | 2,143 | 2,349 |

**M19.6 Workshop comparison**

| View | Previous draws/frame | Offscreen FPS | Offscreen p95 | Workshop build draws/frame |
| --- | ---: | ---: | ---: | ---: |
| Arrival | 3,838 | 28.0 | 40.68 ms | 3,693 |
| Washer | 3,650 | 31.6 | 34.97 ms | 3,638 |
| Electrical cabinet | 3,930 | 27.6 | 49.32 ms | 3,921 |
| Dumpster | 2,452 | 43.7 | 26.38 ms | 2,384 |
| Refrigerator | 2,226 | 40.2 | 36.77 ms | 2,226 |
| Microwave | 3,042 | 37.3 | 31.88 ms | 3,042 |
| Industrial computer | 1,563 | 55.7 | 22.33 ms | 1,503 |
| Industrial fan | 2,258 | 49.8 | 22.54 ms | 2,162 |
| Toolbox | 3,196 | 35.6 | 30.27 ms | 3,134 |
| Air compressor | 378 | 98.0 | 15.51 ms | 378 |
| Electric generator | 270 | 112.7 | 13.37 ms | 270 |
| Water pump | 1,623 | 61.3 | 18.51 ms | 1,623 |
| Motor assembly | 1,040 | 76.7 | 16.93 ms | 1,040 |
| Pickup | 1,475 | 57.5 | 23.06 ms | 1,475 |
| Van | 1,182 | 70.1 | 16.26 ms | 1,182 |
| Tanker | 771 | 95.0 | 12.47 ms | 771 |
| Road sign | 3,019 | 33.9 | 34.72 ms | 2,871 |
| Streetlight | 3,696 | 28.3 | 39.87 ms | 3,684 |
| Utility line | 2,815 | 32.2 | 35.34 ms | 2,815 |
| Service gate | 587 | 110.9 | 10.92 ms | 587 |
| Metal Shack | 3,491 | 34.7 | 35.66 ms | 3,479 |
| Garage | 3,436 | 37.7 | 32.95 ms | 3,424 |
| Garage interior | 3,063 | 40.0 | 28.93 ms | 3,054 |
| Garage partition | 3,848 | 25.9 | 47.67 ms | 3,703 |
| Garage fittings | 2,143 | 46.0 | 24.03 ms | 2,143 |
| Mill | 1,299 | 61.6 | 20.37 ms | 1,299 |
| Stairs | 833 | 94.8 | 12.32 ms | 833 |
| Landing | 3,395 | 35.3 | 31.58 ms | 3,389 |
| Repair corner | 1,229 | 75.9 | 14.86 ms | 1,229 |
| Repair office | 1,206 | 81.8 | 14.21 ms | 1,206 |
| Gate | 2,049 | 56.3 | 19.99 ms | 2,028 |
| Processing aisle | 352 | 139.3 | 8.79 ms | 352 |
| Motherboard | 338 | 202.8 | 5.95 ms | 338 |
| Exposed chip | 325 | 220.5 | 5.25 ms | 325 |
| Motor cover | 370 | 170.4 | 7.16 ms | 370 |
| Open motor | 331 | 218.4 | 5.22 ms | 331 |
| Metal locker | 3,694 | 37.9 | 29.48 ms | 3,682 |
| Storage shelving | 4,242 | 29.9 | 37.27 ms | 4,230 |
| Office desk | 717 | 84.9 | 13.75 ms | 707 |

The comparison uses the offscreen command above at 1280 × 720 with the Compatibility renderer, VSync off and the NVIDIA GeForce RTX 3060 Laptop GPU. Before the Workshop conversion the arrival view measured 24.9 FPS and 3,838 draws. After conversion it measured 28.0 FPS and 3,693 draws. The Office desk sample changed from 86.5 FPS and 717 draws to 84.9 FPS and 707 draws. Frame times vary between runs. These short samples exclude window presentation and do not measure sustained performance.

The close-up uses the same board model for each device. Boards within a case appear one at a time. Rotation is around the vertical axis. Leaving the bench resets the inspection angle and zoom on return. **E** and **Esc** leave the job, and holding the left mouse button lifts parts.

Mounted parts use simple box colliders. The pump cover, fan grille and blade assembly have square bounding boxes and the desk frame spans the knee space. Cosmetic details such as the dumpster's projecting fork pockets have no separate collision shapes. The door and hood use box colliders. The engine, cab interior and cargo body each travel as a single assembly. The hood and front grille come off together. A separate six-check headless walk used a fresh temporary slot. It walked from the ramp to the pickup, carried the hood to the Shredder, smelted two ingots, walked back for the ECU, then finished its Workbench teardown for two Circuits. Reloading restored 2/17 removed, the radiator still mounted and the engine locked. This route used normal player movement and accelerated tool and processing times.

Tests accelerate some transfers and move the camera directly between work positions. Hands-on control feel, carrying every load over the full distance, subjective audio balance and migration of a real player's file remain untested.
