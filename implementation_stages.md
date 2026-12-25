Scrap Town — Demo implementation plan
Starting point: M13, the current playable First Block.
Objective: Create a satisfying physical dismantling and recycling experience using reusable modular objects, two starting tools and a simple mobile factory.

We'll concentrate on the core gameplay before expanding progression, automation or the wider town.
1. Core gameplay vision
The player arrives in an abandoned industrial neighborhood with a small mobile recycling factory, a wrench and a screwdriver.

Everything that can reasonably be dismantled should be salvageable.

The player decides what to dismantle, which components to recover, how to transport them and how to process them.
Core gameplay loop
Explore the neighborhood
          ↓
Identify salvageable objects
          ↓
Inspect and remove fasteners
          ↓
Detach individual components
          ↓
Transport them to the factory
          ↓
   ┌──────┴────────┐
   ↓               ↓
Shredder       Workbench
   ↓               ↓
 Scrap         Electronics
   ↓
Smelter
   ↓
 Ingots
2. Development roadmap
Milestone	Feature	Priority
M14	Modular object architecture	Essential
M15	Screwdriver and physical fasteners	Essential
M16	Washing machine prototype	Essential
M17	Factory and material processing	Essential
M18	Interactive workbench	Essential
M19	Modular object library	High
M19.1–M19.6	Cell-based building construction	High
M19.7	Shared building generator and cell-by-cell dismantling	In progress
M20	Modular shelves	Playable
M21	Modular roads	Playable
Later	First Block environment redesign	High
Later	Demo progression and balancing	High
M22	Polish, testing and demo preparation	High


Each milestone should produce something playable and independently testable.
M14 — Modular object architecture
Goal
Create a common system that can represent every dismantlable object in the game.
Object hierarchy
Salvageable object
 ├── Components
 │    ├── Physical geometry
 │    ├── Attachment points
 │    ├── Material composition
 │    └── Dependencies
 ├── Fasteners
 ├── Motherboards
 └── Dismantling state
Component properties
Property	Purpose
Unique ID	Persistence and tracking
Component type	Panel, motor, frame, door, etc.
Geometry	Physical appearance
Fasteners	Attachment locations and types
Dependencies	Components that must be removed first
Scrap yield	Recoverable metal
Motherboard slots	Number and location of recoverable boards
Carryable	Whether the player can transport it
Processing method	Shredder or Workbench


Implementation tasks
- Create reusable Godot component scenes and Resource definitions.
- Support multiple components within one object.
- Support configurable attachment points.
- Implement structural and accessibility dependencies.
- Track every component independently.
- Support zero, one or multiple motherboards.
- Extend existing save and physical transportation systems.
- Prevent duplicate resource generation.
Completion criteria
A new dismantlable object can be assembled from reusable definitions without writing a separate gameplay system for it.
M15 — Starting tools and physical fasteners
Goal
Make removing individual screws and bolts satisfying.
Starting equipment
Tool	Function
Screwdriver	Removes screws
Manual wrench	Removes nuts and bolts


Both tools are available from the beginning.

Existing ratchet and powered cutter functionality remains available for compatibility with the current demo.
Standard panel configuration
   ●────────────────────●
   │                    │
   │                    │
   │    METAL PANEL     │
   │                    │
   │                    │
   ●────────────────────●
Every standard appliance panel has four individually targetable screws. M19.7 defines the exterior bolts used on building sheets.
Physical feedback
Remaining screws	Proposed behaviour
4	Fully secured
3	One visible empty mounting hole
2	Slight movement
1	Panel hangs from the remaining attachment
0	Panel detaches and falls


The hanging effect should use controlled animation initially to keep physics predictable.
Implementation tasks
- Create the screwdriver model and animations.
- Create visually distinct screw and bolt heads.
- Animate fasteners rotating and backing out.
- Add individual removal progress.
- Display incompatible tool feedback.
- Preserve partially removed fasteners.
- Add appropriate mechanical sounds.
- Ensure all required fasteners are physically reachable.
Completion criteria
The player can remove three screws, save the game, return later and release the panel by removing the fourth.

Using an incompatible tool produces no progress.
M16 — Washing machine prototype
Goal
Create the first complete modular appliance. This will become the reference object for future content.
Component breakdown
Component	Quantity	Attachment
Exterior panels	5	4 screws each
Door	1	2 bolts
Control console	1	Screws
Motherboard	1	Screws
Electric motor	1	4 bolts
Drum	1	Bolts
Drain pump	1	Bolts
Counterweight	1	Bolts
Support frames	2	Bolts
Rear crossmember	1	Bolts
Base	1	Structural dependencies
Total	16	


These are proposed prototype quantities.
Dismantling sequence
Washing machine
 ├── Top panel
 │    └── Control console
 │         └── Motherboard
 │
 ├── Rear panel
 │    ├── Electric motor
 │    └── Drain pump
 │
 ├── Front panel
 │    ├── Door
 │    └── Drum
 │
 ├── Side panels
 │    └── Counterweight
 │
 └── Structural frame
      └── Base
Gameplay principles
- The player chooses which accessible panel to remove first.
- Removing components reveals the interior.
- Motherboards provide Electronics.
- Other components provide Scrap.
- Motors and pumps remain single components.
- Players can abandon a partially dismantled appliance and return later.
Completion criteria
A washing machine can be completely dismantled down to an empty patch of ground. Every component can be recovered, transported and processed exactly once.
M17 — Mobile factory redesign
Goal
Simplify the factory around three primary processing stations.
Proposed interior
              WINDSHIELD
    ┌───────────────────────────┐
    │           HELM            │
    │                           │
    │  Sleeper        Storage   │
    │                           │
    │  Smelter      ┌─────────┐ │
    │               │         │ │
    │  Shredder     │Workbench│ │
    │               └─────────┘ │
    │                           │
    └────────── RAMP ───────────┘
Preserve the current Shredder and Smelter positions on the left. Install the Workbench opposite them.

Navigation and existing vehicle functions remain available where required.
Resource system
Resource	Source	Purpose
Scrap	Shredded metal components	Smelter input
Electronics	Recovered motherboards	Spendable resource
Ingots	Smelted Scrap	Spendable resource


The demo will have two recoverable resource types, with Ingots representing processed Scrap.
Processing rules
Shredder
- Accepts physical metal components.
- Processes one component at a time.
- Produces Scrap based on composition.
- Maintains visible rollers, particles and sounds.
- Rejects components containing unrecovered motherboards.
Smelter
- Accepts Scrap.
- Processes material over time.
- Produces Ingots.
- Retains visible heat and furnace effects.
Workbench
- Accepts components containing motherboards.
- Provides close-up manual disassembly.
- Recovers Electronics.
- Returns remaining metal casings for shredding.
- Provides access to existing upgrades.
Existing systems to consolidate
- Keep the separate Intake removed.
- Replace the demo's Refinery interface with motherboard recovery.
- Move the existing Upgrades interface into the Workbench.
- Preserve existing purchases and compatible saves.
Completion criteria
The entire factory loop works without requiring additional inventory management.
M18 — Interactive workbench
Goal
Create a dedicated close-up dismantling experience.
Workbench interaction
┌─────────────────────────────────────┐
│          WORKBENCH                  │
│                                     │
│         ┌───────────────┐           │
│         │               │           │
│         │ Control unit  │           │
│         │               │           │
│         └───────────────┘           │
│                                     │
│  Screw tray          Electronics    │
│                                     │
│  Rotate    Zoom    Interact    Exit │
└─────────────────────────────────────┘
Proposed controls
Input	Action
E	Place component or extract released part
Right mouse	Rotate object
Mouse wheel	Zoom
Left mouse	Operate equipped tool
Esc	Leave workbench


Implementation tasks
- Create a dedicated inspection camera.
- Place the actual carried component on the bench.
- Support rotation and zooming.
- Reuse the physical fastener system.
- Allow individual motherboard extraction.
- Add a magnetic screw tray for visual feedback.
- Support partially completed work.
- Preserve occupied workbench state through saving.
- Restore normal player controls when leaving.
Multiple motherboards
Motherboard quantities will be configurable.
Object	Proposed quantity
Washing machine	1
Refrigerator	1
Computer	1
Vehicle control assembly	2
Industrial generator	2
Electrical cabinet	3


Each motherboard has its own persistent identity and can only be collected once.
Completion criteria
A player can extract one motherboard from a two-board component, leave the workbench, reload the game and recover only the remaining motherboard.
M19 — Modular object library
Once the washing machine prototype works, expand the component library.
First content collection
Appliances
- Washing machine
- Refrigerator
- Microwave
- Computer
- Industrial fan
Furniture and storage
- Metal locker
- Storage shelving
- Office desk
- Toolbox
- Dumpster
Industrial equipment
- Air compressor
- Electric generator
- Water pump
- Electrical cabinet
- Motor assembly
Vehicles
Expand the existing pickup, van and tanker.
- Doors
- Hood
- Wheels
- Body panels
- Control modules
- Battery assemblies
- Engine components
- Chassis
Street infrastructure
- Utility poles
- Streetlights
- Road signs
- Electrical cables
- Fences
- Gates

The first content priority should be the washing machine, electrical cabinet and dumpster. Together they exercise single-board, multiple-board and metal-only objects.

## Cell-based building construction

Finish the Metal Shack as the reference for dismantling and save compatibility. Then make **width × depth × floors** the only required input for a new rectangular building. The generator supplies a complete, accessible building from reusable modules. Place it in the yard with a stable instance ID, position and rotation.

New steel frames use **6 × 6 × 3 metre cells**. The first two counts describe the footprint and the third counts storeys. Dimensions below describe the grid before trim and roof overhangs. Multi-storey editable frames remain planned.

| Cells | Grid dimensions | Example |
|---|---|---|
| 1×1×1 | 6 × 6 × 3 m | Utility shed |
| 2×2×1 | 12 × 12 × 3 m | Garage with four ground-floor cells |
| 3×2×1 | 18 × 12 × 3 m | Single-storey workshop |
| 2×4×2 | 12 × 24 × 6 m | Industrial building with eight cells per floor |
| 4×6×1 | 24 × 36 × 3 m | Warehouse |
| 5×5×3 | 30 × 30 × 9 m | Office building |

The [My Plot editor](README.md#my-plot) starts with the factory inside a fenced yard. Use **B** to place a rectangular single-storey skeleton on the 3 m snap grid. Use **F** in first person to fit individual panels, doors and roof plates. The layout saves separately from First Block progression. Existing buildings and presets retain their authored dimensions.

### M19.1–M19.6 construction workflow

| Stage | Deliverable | Playable check |
|---|---|---|
| M19.1 | Generate a rectangular footprint from cell counts, with a default entrance, walls and roof. | Enter a 2×2×1 garage and walk across all four cells. |
| M19.2 | Build a shared library of structural parts, wall panels and fittings. | Fit a window or vent to the same wall opening and remove each fitting with its own tools. |
| M19.3 | Resolve shared edges, corners and structural dependencies. | Cross an open seam, dismantle a shared partition once and check that a post stays locked while supporting either roof section. |
| M19.4 | Generate upper floors, stair openings and landings. | Enter a 2×4×2 building, reach the upper floor and carry a detached component downstairs to the factory. |
| M19.5 | Add optional presets, repeatable variations and omitted cells for irregular footprints. | Rotate an L-shaped workshop and check its inside corner, furniture, entrances and map outline. |
| M19.6 | Convert the Metal Shack, Storage and Workshop in that order. | Compare each building with its original footprint, access, salvage yields and saved progress before moving to the next. |

### Shared modules and generation rules

- **Structure.** Place columns and beams once at each required junction. Attach exterior walls to exposed edges. Adjacent occupied cells share an open passage by default. An optional interior partition has one physical assembly, one persistent ID and one payout.
- **Walls and fittings.** Choose solid panels, doors, shutters, window frames or ventilation assemblies. Each module defines its geometry, fasteners, tool requirements, dependencies and material yields. For example, remove the vent guard before the fan, then release the wall.
- **Floors, roofs and access.** Module options include solid or grated floors, ramps, ladders and skylights. Add a roof wherever a cell has open sky above it. Reserve an entrance and a continuous carrying route between storeys. Keep the last access route available while the player or recoverable loads still need it. M19.7 defines the stairs and exterior scaffolding.
- **Interiors.** Position lighting, pipes, electrical panels, machinery, furniture and appliances relative to the building. Rotate their access points, collision and drop locations with the building. Derive map footprints and remaining part counts from the same placement data.
- **Dismantling.** Cells define space. Physical assemblies define the jobs the player performs. Earlier buildings can contain a wall or roof section spanning multiple cells as one load. M19.7 splits the covering into individually removable sheets. A support becomes removable once all parts that depend on it have come off.

### Authoring and saves

Store the blueprint in a Godot Resource. A preset can override the default style, walls, roof, entrance, windows and interior. A fixed seed reproduces the same choices. An optional occupancy mask can omit cells for annexes, courtyards or setbacks. Validate support and access after applying overrides.

Expand the blueprint into the existing [ModularObject](scripts/salvage/modular_object.gd) recipe format. Give each placed assembly a stable local key and each building its own progress. Preserve existing part IDs, fastener order and rewards during conversion. Allow custom bay dimensions for older buildings and explicitly migrate any changed IDs or fasteners.

**Reuse check.** Place the same window module in two differently oriented buildings. Leave one fastener on the first frame, dismantle and process the second, then reload. The first frame stays attached, the second opening is clear, the map counts are independent and the materials were credited once. Repeat with an older save containing a partly dismantled wall.

## M19.7 — Shared building generator and cell-by-cell dismantling

**Playable in Bay 04.** The [garage blueprint](data/objects/garage.tres) generates nine columns and 24 beams. Its seven exterior walls now carry 21 independently bolted sheets. The divider remains a separate interior panel. Mill 05 and Repair 06 share the larger grid. See the [developer guide](docs/DEVELOPMENT.md#m197-steel-frame-in-bay-04) for save compatibility. Roof sheets, door variants, scaffolding and framed stairs remain planned.

**Core construction rule.** Every building uses one shared generator. It builds the steel skeleton first, including stairs and landings, then attaches sheets, windows, shutters, roof coverings and floor panels. The player can strip one corner down to bare steel, cut it away and leave the neighboring cells standing.

### From blueprint to playable building

- **Author.** Supply width × depth × floors in **6 × 6 × 3 m cells**. Dimensions alone generate the bare frame. A 2×2×1 frame occupies 12 × 12 m.
- **Use hybrid generation.** The building type and seed determine the automatic layout, including entrances, doors, windows, partitions, stairs, floor coverage, roof, finishes and furnishings. Authors can override any module by location. Store overrides in the blueprint and reapply them after every regeneration. Preserve deliberate empty spaces. Report conflicting overrides with their locations so the author can resolve them.
- **Generate.** Extend [BuildingBlueprint](scripts/salvage/building_blueprint.gd) and the [shared module library](data/objects/building_modules.tres). Rectangular buildings, irregular footprints and shuttered halls all use the same rules for steel, attachments and removal order. A new combination of existing modules requires only blueprint data.
- **Validate.** After applying overrides, check access to walkable cells, attachment supports, stair clearance, exterior working space and a complete dismantling order. Report the affected cells and parts when a blueprint fails validation.
- **Place.** [Town layout](scripts/salvage/town_layout.gd) supplies the blueprint, stable instance ID, position and rotation. The generated [ModularBuilding](scripts/salvage/modular_building.gd) supplies the geometry, collision, map footprint, fasteners, support dependencies and salvage yields. Identical blueprints produce the same local part keys. Each placement tracks its own progress.

### Generate the frame

1. Read the occupied cells from the existing building blueprint. For each upper floor, reserve the stairwell, both landings and a clear route for carrying salvage before placing any steel.
2. Give each standard cell four vertical columns, four lower beams and four upper beams. Each piece spans one cell edge. Adjacent cells share the same steel along common edges, including the beams between storeys. Use the building ID and the two grid endpoints in a consistent order to identify each piece. A shared piece has one set of cuts, one load and one payout.
3. **Recess ground beams.** Keep their tops flush with the ground, including across entrances. Expose both cut points from above and leave the exterior sheet bolts accessible.
4. **Build stairs into the frame.** Select a straight flight spanning **1×2 cells** or a **1×1 cell U-shaped staircase** with a middle landing, according to available space. Check headroom, turning room and carrying clearance before accepting either layout. Frame the opening, route conflicting beams around it and connect the sloping steel supports to the landing frames. Bolt the steps to those supports in independently removable sections of **4–5 steps**. Each section yields one load.
5. **Allow double-height spaces.** Omit selected intermediate floor panels to form open warehouse bays or mezzanines. Retain the intermediate steel beams and columns. Keep a continuous route from each usable upper floor to the stairs.
6. **Track attachments by member and face.** A beam or column can support several independent sheets. At a roof corner, two wall sheets meet on different exterior faces of the frame and a roof sheet attaches above them. Track all three sets of fasteners and the steel each depends on. Removing one sheet releases only its own connections.

### Exterior walls, windows and doors

Divide each 6 m exterior wall into **six mounting positions**, each 1 m wide. Leave them empty until the player fits a part. A solid face has six independent vertical sheets and **24 bolts**. Removing an interior sheet creates a 1 m passage while both neighbors stay secured.

| Module | Width | Mounting and salvage |
|---|---|---|
| Metal sheet | 1 m | Each 3 m tall sheet has four exterior bolts, two into the upper beam and two into the lower beam. Each sheet yields one load. |
| Window assembly | 1 or 2 positions | Occupies one or two adjacent positions across the full 3 m height. Mount the window frame directly to the steel. The frame and the metal sheets above and below it come off independently. |
| Single door | 2 m | Two slots, 3 m tall. Two hinge-side bolts release the whole door as one load. |
| Double door | 4 m | Four slots, 3 m tall. Two 2 m leaves open independently. Each leaf has two bolts and yields one load. |
| Roller shutter | 3 m | Two mounting bolts release the complete shutter as one load. |

Press **E** to open or close an installed door or shutter. Use the wrench or ratchet to remove it. The first bolt leaves the door, leaf or shutter attached. The second releases it. Pack frames, hinges and rails with their assemblies so the player handles only the listed loads. Save bolt progress separately for each leaf.

### Roofs and exterior access

- **My Plot flat roof.** A 6 m cell has four 3 × 3 m sections. Each section takes three separate 3 × 1 m plates. Leave all 12 slots empty on placement. A transverse support spans the center of the bay. Each plate bolts down through its top face into the supporting beams, 6 cm from each end. Only the exterior heads accept the tool. My Plot offers direct roof access with **E** while scaffolding remains planned.

- **Roof selection.** Implement flat roofs first, with independently bolted metal sheets on the upper beams. Then add single-slope and double-slope roofs with angled steel supports that can be cut and salvaged after their sheets come off. Default to flat roofs for garages and offices, single slopes for sheds and extensions, and double slopes for warehouses and factories. Allow a blueprint override for every type.
- **Exterior bolts.** Wall panels and doors mount outside the steel. Use the exposed exterior bolt heads. Check access to upper walls, eaves and roof fasteners for each roof shape.
- **Foldable scaffolding.** Carry one folded section as a single unit. Deploy it in one interaction. Each section is **3 m wide × 1 m deep × 3 m high**, aligns with the cell grid and snaps to neighboring sections horizontally or vertically. Integrated climbing access connects levels. The scaffold stands independently as the building comes apart. Fold, recover and reuse each section indefinitely.

### Controlled dismantling

- **Strip one cell.** Remove its sheets and fittings. Check every face of the targeted member and the parts it still supports before allowing either cut. The HUD names and highlights the remaining blockers. A blocked cut makes no progress.
- **Cut the steel.** Use the dedicated **Plasma Cutter**. Cut once at each end of a beam or column. The first cut leaves it attached. The second releases one recoverable load. Save partial cuts at both ends and show the completed cut from either neighboring cell.
- **Keep adjacent cells standing.** Release horizontal beams before the columns supporting them. Each shared member stays locked until the last attached or supported part from every adjoining cell is clear. Enforce this order through dependencies. Physical and scripted collapse are deferred.
- **Work down from above.** Remove the roof and upper assemblies while retaining a walkable path to the stairs. Protect the steps, landings, their supports and the last usable floor route while the player, loose loads or remaining work need them. Once clear, unbolt the step sections from a secure position below. Cut the exposed stair supports only after their steps are off. Clear the remaining deck and landing frames in dependency order. Every final cut must be reachable from a surface that still exists.

### Playable checks

- **Generator reuse.** Generate a 2×2×1 garage, a 2×4×2 mill and an L-shaped repair shop through the same generator. Override a window and roof, regenerate with the same seed and verify the same layout and part keys. Change the seed and verify the overrides persist. Rotate a copy, remove a sheet and reload. Check the map, cut progress and remaining parts independently for both copies.
- **Walls and openings.** Verify 24 bolts on a solid face. Try one from inside, then remove a sheet from outside and walk through. Test both window widths and remove the surrounding sheets independently. Open and close all three door types. Remove one double-door leaf, save with one bolt left on the other and reload. Recover exactly two loads across both leaves.
- **Work at height.** Deploy, extend, stack and climb scaffolding. Reach the upper bolts on each roof type, remove the covering and salvage any angled supports. Confirm the scaffold still stands after the wall comes down. Fold it and redeploy it at another building.
- **Three sheets at one corner.** Fit a front sheet, side sheet and roof sheet to the same corner. Remove the front sheet, loosen a side bolt and reload. The front gap stays open, the side retains its bolt progress and the roof stays secured. Remove the side sheet and verify the roof still blocks its supporting beams. Clear all remaining attachments and beams before cutting the corner column. Repeat with the roof sheet removed first to verify independent attachments.
- **Bay 04, 2×2×1.** With a complete rectangular grid, count 9 unique columns and 24 horizontal beams. Strip a corner, save after one cut, reload and finish the other end. Process the piece once. Verify shared steel remains locked while the next cell needs it, then clear that cell and recover the shared piece once.
- **Mill 05, 2×4×2.** Test straight and U-shaped stair layouts, including a mezzanine with exposed intermediate beams. Walk upstairs carrying a load. Leave it on the upper floor and reload. Confirm the stairs and supporting steel stay locked. Clear the upper work, carry the last load down and recover each step section once before cutting its supports. Check for unreachable cuts, stranded loads and floating pieces.
- **Progression and saves.** Make the steel tool obtainable before the first required structural cut. Preserve the existing route to the powered cutter and exit gate. Carry existing wall screw progress over to the corresponding sheet bolts. Migrate prior wall, roof, post, floor and stair progress when splitting assemblies. Verify old saves, map counts, carried loads and previously paid materials across two reloads.

## M20 — Modular shelves

Fit shelves to the inside of a metal wall panel on a My Plot steel frame. In first person, select **F**, then **4**, and aim low, middle or high. One shelf spans the panel's full metre. Fitting the same height on neighboring panels creates a continuous run. Each shelf saves independently with its supporting panel and height.

Each shelf has two bolts accessible from inside. Removing one shelf leaves the others attached. Both fitting and salvage tools require all shelves to come off before their supporting panel. Storage of salvaged objects is deferred.

## M21 — Modular roads

Use **B → Ground → Road plate** to lay 3 × 3 m industrial steel plates directly on the yard grid. Click a single square or drag a route. Touching edges join without a gap. Routes can meet a building or cross at an ordinary plate. Right-click a plate to remove it from the layout. During salvage, remove all four corner bolts to release just that plate.

Painted markings, sidewalks, curbs and ramps are deferred.

## Later proposal — First Block environment redesign

Goal
Make the demo feel like an abandoned industrial neighborhood.

Assemble the neighborhood from M19.7 steel-framed building blueprints. Vary cell counts, presets and placement to create new buildings through data alone. Leave space to deploy and climb scaffolding at exterior work faces.

This incorporates the earlier map concept as a proposed environment milestone.
Layout
Retain the existing 68 × 50 metre playable footprint.
               REST OF SCRAP TOWN
════════════════════════════════════════
┌─────────────── GATE ────────────────┐
│                                     │
│  Metal shack       │       Pole     │
│        ╲           │        •       │
│     Pump shed      │                │
│          ╲         │   WORKSHOP     │
│                    │      Lean-to   │
│   Storage ─────────┤    Dumpsters   │
│                    │                │
│      Pole          │   Vehicles     │
│        •           │                │
│    FACTORY         └── Scrap pile   │
│           Ramp                      │
└─────────────────────────────────────┘
Environment improvements
- Irregular building placement and orientation.
- Smaller auxiliary structures.
- Utility poles and connecting cables.
- Dumpsters beside the workshop.
- Worn pedestrian paths.
- Cracked asphalt and patched concrete.
- Faded parking markings.
- Irregular vehicle placement.
- Interior furniture and appliances.
- Environmental storytelling.
Remove the oversized tutorial arrows and use recognizable landmarks to guide the player.
Constraints
- Preserve access to the factory ramp.
- Maintain sufficient crawler turning clearance.
- Keep the exit gate visible and accessible.
- Prevent shortcuts over the perimeter.
- Update the existing map interface.
- Give every newly introduced dismantlable object a removal path.
## Later proposal — Demo progression and balancing
We will retain the existing gate objective while concentrating on the new mechanics.
Intended player journey
1. Arrive in the First Block with a screwdriver and wrench.
2. Discover salvageable objects.
3. Remove individual panels.
4. Discover a hidden motherboard.
5. Carry components to the factory.
6. Produce Scrap through the Shredder.
7. Produce Ingots through the Smelter.
8. Recover Electronics at the Workbench.
9. Obtain the existing tools required to dismantle the gate.
10. Remove the gate and leave the neighborhood.
Important economy consideration
The current demo automatically generates Electronics from batteries and machinery. Moving that recovery to the Workbench requires replacing those automatic payouts.

A provisional balance that preserves the current seven-delivery route would be:
Source	Ingots after processing	Electronics
Four scrap stacks	32	0
Three vehicle control assemblies	18	12
Total	50	12
Existing ratchet cost	−4	0
Existing cutter cost	−45	−10
Remaining	1	2


The motherboard quantities and yields remain adjustable.

No additional upgrade tree is planned during this phase.
M22 — Polish and demo preparation
Visual feedback
- Turning screws and bolts.
- Visible empty screw holes.
- Loose and hanging panels.
- Physical component drops.
- Tool movement animations.
- Machine processing effects.
- Material-specific particles.
Audio feedback
- Screwdriver rotation.
- Wrench clicks.
- Metal panels falling.
- Screws landing in the magnetic tray.
- Electrical connectors releasing.
- Components entering the Shredder.
- Smelter heating.
Interface
The HUD should communicate the targeted component, required tool, remaining fasteners and physical dependencies.
┌────────────────────────────────┐
│ Rear panel                     │
│                                │
│ Required tool   Screwdriver    │
│ Screws removed  3 / 4          │
│                                │
│ Hold LMB to unscrew            │
└────────────────────────────────┘
3. Technical implementation
The current Godot project already contains several systems we can extend.
Existing system	Planned changes
[ScrapComponent](D:/GitHub/Alone/scripts/salvage/scrap_component.gd)	Configurable geometry and attachment points
[Connections](D:/GitHub/Alone/scripts/salvage/connections.gd)	Screwdriver and screw compatibility
[SalvageTool](D:/GitHub/Alone/scripts/player/salvage_tool.gd)	Tool targeting, selection and animations
[ScrapLine](D:/GitHub/Alone/scripts/factory/scrap_line.gd)	Component ownership and material processing
[ScrapTown](D:/GitHub/Alone/scripts/salvage/scrap_town.gd)	Physical transfers and Workbench integration
[GameState](D:/GitHub/Alone/scripts/systems/game_state.gd)	Simplified resource accounting
[SaveManager](D:/GitHub/Alone/scripts/systems/save_manager.gd)	New component states and save migration
[Building blueprint](scripts/salvage/building_blueprint.gd)	Shared generator for steel frames, attachments and dismantling dependencies
[Town layout](D:/GitHub/Alone/scripts/salvage/town_layout.gd)	Place generated buildings by blueprint, instance ID, position and rotation
[First Block](D:/GitHub/Alone/scripts/sites/first_block.gd)	Environment and object placement


Proposed new reusable systems
scripts/
 ├── salvage/
 │    ├── object_definition.gd
 │    ├── component_definition.gd
 │    ├── fastener_definition.gd
 │    └── modular_object.gd
 │
 ├── factory/
 │    ├── workbench.gd
 │    └── inspection_camera.gd
 │
 └── player/
      └── screwdriver.gd

data/
 ├── objects/
 │    ├── washing_machine.tres
 │    ├── electrical_cabinet.tres
 │    └── dumpster.tres
 └── components/
      ├── metal_panel.tres
      ├── motherboard.tres
      └── electric_motor.tres
All component quantities, processing yields, fastener positions and tool requirements should be data-driven.
4. Save compatibility
Persistence must be developed alongside every milestone.

The next save format should preserve:
- Existing player progress and purchases.
- Individual screw and bolt progress.
- Removed panels and components.
- Remaining motherboards.
- Dropped and carried objects.
- Partially dismantled workbench objects.
- Processing queues.
- Material balances.
- Gate and map progression.
Existing version 6 saves will need migration. Already removed panels must remain removed, and previously awarded materials must never be generated again.

Classic mode should remain compatible throughout development.
5. Testing requirements
Test	Expected result
Wrench used on screw	No progress
Screwdriver used on bolt	No progress
Three screws removed	Panel remains attached
Fourth screw removed	Panel physically detaches
Component dropped and reloaded	Same component remains available
Motherboard collected twice	Second collection rejected
Two-board component partially dismantled	Remaining board persists
Component containing motherboard shredded	Processing rejected
Workbench interrupted	Progress retained
Structural support removed prematurely	Removal blocked
Entire washing machine dismantled	No floating geometry or duplicate materials
Demo completed without drone	Gate remains achievable
Existing save loaded	Previous progress preserved


The current project has a recorded baseline of 561 passing automated checks. New tests should extend that coverage, with existing tests updated only where the intended mechanics change.
6. Features deferred until after the demo
- Advanced automation and conveyor belts.
- Multiple specialized resource types.
- Detailed motor internals.
- Individual screw inventory.
- Component quality and rarity.
- Repair and reconstruction.
- Advanced tool progression.
- Full-town expansion.
- Complex structural collapse simulation.
- Procedurally generated appliance internals.
7. Recommended development order
I recommend starting with a small playable prototype containing only:
- One washing machine.
- One screwdriver.
- One wrench.
- Four screws per washing machine panel.
- One removable motherboard.
- One Shredder.
- One Smelter.
- One interactive Workbench.
The first major development objective is to completely dismantle a washing machine and recover its materials through the factory.

Once that experience feels satisfying, we can reuse the same system across the rest of the map.
