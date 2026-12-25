# Scrap Town

Build and dismantle your own industrial yard in **My Plot**, or play the original **First Block** salvage job.

[Player field guide (PDF)](output/pdf/Scrap-Town-Field-Guide.pdf) · [Developer guide](docs/DEVELOPMENT.md) · [Project board](PROJECT.md) · [Design brief](PLANETARY_SALVAGER_GDD.md) · [Game identity](PLANETARY_SALVAGER_GDD.md#game-identity)

See the [appliance catalog](docs/APPLIANCE_CATALOG.md) for current and proposed payouts. The [component library](docs/COMPONENT_LIBRARY.md) shows the [eight recovered Sol parts](docs/COMPONENT_LIBRARY.md#sol-components) and which ones stay intact. The [panel library](docs/PANEL_LIBRARY.md) calculates scrap from the material area of shared panels. See the [design direction](PLANETARY_SALVAGER_GDD.md#appliance-expansion-and-older-device-rework) for planned reworks.

For the planned full-game economy, see [workshop storage](PLANETARY_SALVAGER_GDD.md#workshop-storage), [salvage and crafting](PLANETARY_SALVAGER_GDD.md#salvage-and-crafting) and the [departure menu](PLANETARY_SALVAGER_GDD.md#departure-menu). The instructions below cover the current playable build.

## Play

On Windows, double-click **[Play.cmd](Play.cmd)** or open [project.godot](project.godot) in Godot 4.6 and press **F5**. Both open [My Plot](scenes/plot.tscn). The launcher checks `GODOT4`, the local Godot 4.6.3 installation and `godot` on PATH.

### My Plot

The first visit starts with paving, a perimeter fence and the parked factory. Press **B** to edit the layout. Choose **Steel frame** and adjust width and depth from 1 to 6 cells. A **6 × 6 × 3 m** cell covers two by two squares on the 3 m placement grid. It starts with bare columns, beams and a central roof support. Neighboring cells in the same frame share steel. The former building presets are retired; existing saved buildings and their wall-mounted storage are removed when an older layout is loaded. Other placed objects and freestanding storage remain. Newly built frames and their fittings save normally.

**Left-click** to place, **R** to rotate, **right-click** to remove and **Ctrl+Z** to undo. Leave one grid square between buildings. The orange area protects the ramp and spawn. **Esc** discards your edits and returns to play.

Choose **Small house** under Buildings to place a 6 × 6 m steel frame with wall panels, a door, roof plates and a bathroom along the rear wall. It saves as an editable frame. Use **F** to change its fittings and dismantle its parts in salvage mode. Houses placed before the bathroom was added retain their saved layouts.

The bathroom sink and toilet have removable ceramic bodies and steel fittings. Take the fixtures off first, then unscrew and lift the inner wood panels to reach the pipes. Carry ceramics to the **Rubble bin** and wood to the **Wood burner** by the ramp. Press **E** at the matching station to dispose of the load. Steel goes through the Shredder and Smelter as usual.

**Save & play** writes the layout to `user://custom_plot.json` and starts you at the ramp with all salvage tools. Saving the layout or restarting resets dismantling and factory progress. The original First Block save is separate.

#### Fit a steel frame

Walk up to the frame with empty hands and press **F**. Aim at an empty slot. **Left-click** the teal preview to fit a part, or **right-click** an installed part to remove it from the design. Both actions save immediately. Press **F** again to return to salvage.

| Selection | Placement | Dismantling |
| --- | --- | --- |
| **1** Panel | One of six 1 × 3 m slots on each exterior wall | Four outside bolts |
| **2** Door | Two wall slots, 2 × 3 m | Close the door and undo both exterior hinge bolts |
| **3** Roof plate | Look up. Each cell has four 3 × 3 m sections with three 3 × 1 m plates each. | Two exterior bolts on top, one over each supporting beam |
| **4** Storage | Place bare racks or wall brackets, then add 1 m or 2 m plates | Four front bolts per plate and two per support |
| **5** Double door | Four wall slots, 4 × 3 m | Two exterior bolts on each of the two independent leaves |
| **6** Devices | Clear ground inside a frame or in the yard | Original full-size parts and fasteners |
| **7** Stairs | Outside a clear 6 m bay, **R** to reverse the climb | Three five-step sections, two steel supports and a landing |
| **8** Window opening | One 1 × 3 m wall slot; open 0.7 × 0.9 m aperture | Four outside bolts |
| **9** Vent opening | One 1 × 3 m wall slot; open 0.7 × 0.45 m aperture | Four outside bolts |

Doors fit between two columns within one 6 m bay. Return to salvage mode with **F**, leave room for the outward swing and use **E** on a leaf to open or close it. In fitting mode, right-clicking either leaf removes the whole double door from the design. Earlier 1 m doors keep their saved width until you replace them.

For roof access in **My Plot**, leave fitting mode, empty your hands and aim at a fitted plate from below. Press **E** to move onto it. Look down at the two bolt heads along the end seams. Work from a neighboring plate if you want to stay on the roof when the last bolt comes out.

Salvaging a part locks that slot for the session. Cutting the frame prevents new fittings on it. Use **B** and **Save & play** to start a fresh copy of the saved design.

#### Fit exterior stairs

Stand a few metres outside a frame, press **F → 7** and aim between the posts. Choose a bay without doors. Press **R** to swap which end gets the landing, then **left-click** to fit the stairs. Add a roof plate beside the landing with **3** so you can walk onto the roof. The staircase can also stand on a bare frame. **Right-click** in stair mode to remove the assembly before salvage starts.

To dismantle the stairs, bring loose loads down and return to the ground. Work from the outside with the wrench, starting at the highest section. Undo two bolts on each five-step section. Use the plasma cutter on the outer support and then the inner one. Unbolt the landing last to free the frame beams.

#### Place devices

See the [illustrated device standard](docs/DEVICE_STANDARD.md) for assembly views, dimensions, mounting patterns and part lists. The washer, dryer, dishwasher and electric oven each occupy 1 × 1 × 1 m. The countertop oven measures 1 × 0.5 × 0.66 m. The microwave measures 1 × 0.5 × 0.5 m. The refrigerator measures 1 × 1 × 2 m. All seven share the same motherboard and [weathered Sol finish](docs/DEVICE_STANDARD.md#sol-appliances). In the **B** editor you can find them under **Appliances**. Empty mounting brackets stay on the steel frame until the final load.

Press **F → 6** with empty hands. Use the **mouse wheel** or **Q / E** to choose a microwave, washing machine, refrigerator, dryer, dishwasher, electric oven or countertop oven. Aim at the floor and press **R** to rotate in 90° steps. A visible 10 cm grid guides the footprint and the arrow marks the front. Appliances can sit directly next to each other; leave room to work on the back and sides when needed.

**Left-click** a teal preview to place the device. **Right-click** a device placed this way to remove it before dismantling starts. Both actions save immediately. The plot editor marks floor devices in amber.

Press **F** to return to salvage. Aim at an attached part and press **E** to carry the whole device, even halfway through dismantling it. Face clear, level ground. Press **R** to rotate the device in 90° steps. The arrow shows the front. Press **E** again to set it down. The device keeps its size and fastener progress. Parts you already removed stay where you left them. If the device won't fit, it stays in your hands.

To take just one part, undo its last bolt or screw and press **E** on that loose part. A loose cover stays with the device until you lift it off. At a processing station, **E** hands over individual loads. **G** also sets down a load.

Older My Plot layouts skip standalone computers, industrial fans, electrical cabinets and electric generators. First Block keeps any of these devices you started dismantling, moved or carried. Building exhaust fans and the Metal Shack generator remain in place.

Moving a device during salvage lasts for the current **My Plot** session. Ground placement of carried devices also shows the 10 cm grid and snaps to it. Use the placement tools to edit the saved layout. **First Block** saves device positions and resumes with a carried device in hand. Floor appliances from layouts saved before the 10 cm grid are removed on load and can be placed again; other layout contents remain.

#### Modular shelves

With empty hands, press **F → 4**. Cycle with **Q / E** or the wheel. Left-click a teal preview to place a piece. Right-click a fitted piece to remove it from the saved layout.

- **Freestanding rack** — Choose 1 m or 2 m of clear width. Rotate with **R** and click level ground. Aim at an end frame to extend the row with a shared side. The steel sides stand 2 m tall.
- **Wall brackets** — Aim at the inside left or right edge of a fitted panel. Place two brackets at the same indicated height, 1 m or 2 m apart. Adjacent plates can share the middle bracket.
- **Shelf plates** — Choose the matching width and aim between the supports. Each plate is 60 cm deep. Rack heights snap every 10 cm. Wall plates follow the bracket height.

Press **F** to leave fitting mode. Use **E** to lift a microwave or a loose device part. Aim at the top or front lip of a shelf, rotate with **R**, and press **E** again when the footprint is teal. Loose components snap to a 1 U (5 cm) grid across the plate and along its depth. Whole appliances use a 10 cm grid. Leave room above and to the sides. You can dismantle a device on the shelf or pick it back up with **E**. The design saves immediately. Items moved during salvage reset when you reload My Plot.

Empty the plate, undo its four front bolts and take it with **E**. Each side or bracket stays locked until you lift all its plates. Remove the brackets before taking down their wall panels.

#### Modular roads

Press **B** and open **Ground**. Click or drag **Road plate** over empty grid squares. A plate covers 3 × 3 m. Cross two routes to make an intersection, or run one up to a doorway. **Right-click** removes one plate from the layout. **Ctrl+Z** undoes one tile. Choose **Save & play** to walk the road. Undo the four corner bolts to salvage an individual plate.

| Control | Action |
| --- | --- |
| WASD, mouse, Shift, Space | Move, look, sprint, jump |
| Hold Ctrl | Crouch and move slowly. Release to stand when there is room overhead |
| R while carrying a device | Rotate the device 90° before setting it down |
| B | Edit My Plot |
| F | Enter or leave first-person fitting mode in My Plot |
| Hold M | First Block map and exit checklist |
| Hold left mouse | Work the joint under the crosshair |
| 0, 1, 4 | Auto, manual wrench, screwdriver. All available at spawn |
| 2, 3 | Ratchet and powered cutter once installed |
| 5 | Plasma cutter for structural steel, included with the powered cutter |
| E | Pick up, set down or interact with a station |
| G | Set down a salvage load, including at a station. For iron ingots, use E at the rack or Smelter |
| Mouse wheel at the component rack | Move the placement preview deeper or closer in 5 cm steps |
| E, R, wheel or + / − at the radio | Switch power, tune, adjust volume |
| Esc | Leave the bench, close a station, pause, save or resume |

### Workshop storage

Walk up the rear ramp and head toward the cab. The workshop has two fixed racks. Aim at a stored part with empty hands and press **E** to take it.

- **Amber · Iron** — On the left, past the bunk. Press **E** at the Smelter with empty hands to take up to five ingots. Press **E** at the rack to stack them four deep. Three rows hold 360 bars in total. Press **E** again to take a batch, or return bars to the Smelter.
- **Teal · Components** — Opposite the iron rack. Each shelf is **40 U wide** (2 m). **1 U is 5 cm**, the width of an upright motherboard. Aim along the shelf to snap any component, including an upright motherboard, to the nearest clear 1 U position. The preview shows the width of the part against the shelf width. A washer motor takes 6 U, so six motors and four boards fit side by side.

Use the **mouse wheel** to adjust depth in steps of 1 U. Press **E** to place the part at its original size. The upper two shelves have 15 U of usable depth. The bottom shelf has 21 U and fits the industrial motor. Leave sight lines to items at the back or take out the front part first. See the [component dimensions](docs/DEVICE_STANDARD.md#shared-components) for the full standard.

**The First Block** saves rack positions, installed equipment and stock. **My Plot** keeps your layout and resets salvaged items and crafted upgrades when you reload.

### Scrap and smelting

The Smelter makes **1 iron ingot from 20 scrap**. It keeps any extra scrap for the next delivery. The First Block also saves that balance when you leave the game.

| Load | Scrap | Loads for one ingot |
| --- | ---: | --- |
| Wall sheet, including a 1 × 3 m sheet | 40 | One sheet makes two ingots |
| Solid appliance panel | 10 | Two |
| Panel with a cutout, such as the washer front | 5 | Four |

Aim at a part to see its yield. The **Shredder** sits outside, to the left of the ramp as you approach from the yard. Press **E** to deposit a load and again to collect the scrap from the tray. A full-size 1 × 3 m wall sheet lies flat on the loading bed and feeds short edge first. Carry the shreds up the ramp to the **Smelter** on the left and press **E** to add them. You can mix loads. One solid panel and two cutout panels make one ingot. Keep valuable components intact for storage or crafting.

### Workbench crafting

Press **E** at the Workbench on the right of the ramp with empty hands or a valuable part. Each recipe previews its source. A matching held part takes priority over parts on the component rack. Choose **Craft & install** to consume the listed parts and iron once. Press **Esc** or **E** to close. The Shredder rejects valuable parts.

| Equipment | Iron ingots | Intact components |
| --- | ---: | --- |
| Ratchet wrench | 4 | None |
| Shredder I | 6 | Motor |
| Smelter I | 6 | Transformer, magnetron, pump, compressor, alternator, drive or power supply |
| Powered cutter | 20 | Battery box, motherboard or electronics assembly |
| Wreck salvage I | 20 | Motor and motherboard |
| Workshop radio | 1 | Motherboard |

Put away any carried iron first. The Workbench draws iron from the Smelter before using stacked bars. In older saves, 10 previously earned Circuits can substitute for the cutter's power unit when none is available. Interrupted teardown jobs return the current part to your hand or the deck beside the bench. Previously paid boards stay accounted for.

### Workshop radio

Walk up the crawler ramp, pass the Workbench on the right and look at the shelf opposite the bunk. **My Plot** starts with the radio installed. In **The First Block**, craft the radio at the Workbench with **1 iron ingot and 1 motherboard**. The installation saves with your other upgrades.

Aim at the set with empty hands. **E** switches it on or off. **R** switches between the plucked strings of **Frontier FM** and the electric piano of **Orbit AM**. Use the **mouse wheel** or **+ / −** to adjust the five volume levels. Each session starts with the radio off, tuned to Frontier FM at level 3.

Walk down the ramp and listen as the music fades. At level 3 the radio carries up to 40 m. Walls muffle it, and the same song keeps playing while you're away. The pause menu's sound switch mutes the radio along with the tools and machines.

### The First Block

Run `.\Play.cmd res://scenes/first_block.tscn` or open [First Block](scenes/first_block.tscn) and press **F6** in Godot. Its former buildings have been cleared. Independent furnishings and equipment remain, as do building loads already removed in an older save. The building-specific routes below describe the retired layout and are no longer playable as written.

Start on foot beside the factory ramp, facing the orange exit gate. Hold **M** for the 68 × 50 m yard plan. The teal arrow tracks your position and heading. The map shows loose loads, remaining building parts and gate objectives. Release **M** to return. The map does not pause time.

1. Turn right toward **SCRAP**. Walk around the end of the short mesh fence, or [dismantle its service gate](#street-infrastructure). Aim at the orange bolt on a banded stack and hold **left mouse**. Each stack becomes one load in your hands. **G** sets it down and **E** picks it back up.
2. Take the stack to the **Shredder** beside the foot of the factory ramp. Press **E** to deposit the stack. Wait for the tray, then press **E** again to collect the shreds. Walk up the ramp, turn left and press **E** at the **Smelter**. The first stack gives 160 scrap, enough for 8 ingots. Cross the aisle to the **Workbench** on the right. Press **E** and craft the ratchet with 4 iron.
3. Process two more stacks. Take one orange battery box from the back of a parked vehicle to the **Workbench**. Press **E** while holding it. Craft the **powered cutter** with the whole battery box and your remaining 20 iron.
4. Follow the center lane to **EXIT 01**. Use **2** on the teal lock. Drop that load with **G** or process it to free your hands. Use **3** on the striped weld underneath. **0** switches tools automatically if you prefer. You can carry the detached gate through the opening.
5. Walk through the opening to complete the demo. The results show how many parts you removed out of the total for your yard and what you have in stock. Choose **Keep salvaging** to walk back and dismantle the remaining structures and fence, or **Save and quit**. The road is the edge of the demo. The factory stays parked.

You can also use iron from dismantled equipment and a loose motherboard for the cutter. The [crafting table](#workbench-crafting) lists all recipes.

### Washing machine

Hold **M** and find the washer between **Storage** and the **Metal Shack**, on the left side of the central lane. Look for cream panels, an orange dial and a steel ring around smoked glass. The entire machine comes apart with starting tools. Try the motherboard first.

1. Unscrew the top cover. Hold **left mouse** on each screw. **0** picks the tool automatically. **4** selects the screwdriver and **1** selects the wrench for orange hex bolts.
2. Press **E** to lift off the top cover. Face clear ground and press **G** to set it aside. Remove the two screws on the green motherboard above the drum and press **E** while still aiming at it. Walk up the factory ramp, turn **right** to the **Workbench** and press **E** to open [crafting](#workbench-crafting). The Shredder refuses the board.
3. Use the wrench on both door bolts. Lift the door off to see through the round opening. Unscrew the four corners of the front panel to reach the pump. The drum needs both the front and control panels off. Remove its four bolts. Open the rear panel for the motor. Remove the top cover, stand close behind the washer and look down to undo both heating element bolts. Once all panels and components are off, press **E** to pick up the bare frame and bottom plate together.
4. Keep the motor, pump, heating element and motherboard intact. Shred the other nine loads for 80 scrap, enough for four ingots. The door and controls give 5 each, the drum 10 and the Washer frame 15.

The [washer recipe](data/objects/washing_machine.tres) draws its internal parts from the [shared library](data/objects/standard_components.tres). Each placement keeps its own fastener and delivery progress.

### Dryer, dishwasher and ovens

Find all four by **Storage** in First Block. Each has a motherboard beneath the top cover, above its working compartment. Keep the motors, pumps, heating element and boards intact for the component rack or Workbench.

- **Dryer** — Beside the washer, look for the **DRY** badge and lint vent. The door bolts are on the right. Lift off the top cover and reach the two heating element bolts from behind, just like the washer. The dryer has no pump. Remove the rear panel for the motor. The drum gives 10 scrap and the nine metal loads give 80 altogether.
- **Dishwasher** — Look for the amber timer and recessed grip. Two baskets sit behind the door. Remove the rear panel and crouch to reach the heating element above the motor and pump. The heater and pump take two bolts each, the motor four.
- **Electric oven** — The full-size oven has four orange dials, four burners and two racks behind smoked glass. Remove the rear panel and undo both heater bolts. The door can stay on. Each outer panel gives 10 scrap, for a total of 65 including the door, controls and frame. The dishwasher also gives 65.
- **Countertop oven** — The smaller model has a flat lid, two orange dials and a single low rack. Remove the rear panel to reach the heater above the cavity. It gives 50 scrap.

### Dumpster

Find the green **07** bin between the Workshop and parking. Approach the back and undo the two orange bolts on top of either lid. The panel on that side is now free to unscrew. Both lids must come off before the front and rear panels. Each panel has four screws. With all four panels gone, unbolt the wheeled base. Shred and smelt all seven loads for **15 Metal**.

### Refrigerator and microwave

Hold **M** for both locations. Save the boards and power modules for crafting. Shred the steel casings.

- **Refrigerator** — Find the tall cream cabinet with a temperature display between its doors between Storage and the Metal Shack. Remove the top for the motherboard and the rear for the compressor. Each door reveals a four-bolt liner with shelves. The top has two screws on the front edge and two on the back. The 12 parts yield 115 scrap and two intact components.
- **Microwave** — Beside the Metal Shack, remove the lid for the motherboard and transformer or the rear for the magnetron. Both sides come off separately. The cavity and turntable stay on the final frame. The 10 parts yield 40 scrap and three intact components.

### Toolbox

The red **TOOLS / 05** box sits near the Workshop shutter. Unbolt the lid, unscrew the socket tray and unbolt the case from the front. The sockets and handle stay on their respective loads. Shred all three loads and smelt the scrap for 4 Metal.

### Repair 06

Hold **M** and find the small L-shaped shop between **Storage** and the left fence. **Repair / 17** counts the building parts. The teal bar in the short wing marks a separate three-piece desk. Both entrances are open from the start.

1. Walk through **REPAIR / 06**. Turn right around the corner post and look for the desk under **WORK ORDERS**. Wrench out the drawer's two orange bolts. Pick it up with **E** and leave through **OFFICE**. The drawer yields 1 Metal after shredding and smelting.
2. Try the service window in the recess. Use **4** to undo its four screws. The frame comes away first, leaving the sill and wall in place. Undo the four panel screws to open a passage between the bays.
3. Wrench off the long and short roof strips above the entrances. The corner post stays locked until both roofs and the wall it supports are gone. The desk can stay standing while you dismantle the shell.

Both starting tools are enough to recover all **20 loads** for **46 ingots**. The original Workshop and its desk remain separate jobs.

### Mill 05

Hold **M** and find the 10 × 20 m mill past the motor assembly. Follow the aisle between Storage and the mill to the gap beside Repair 06. Enter the open doorway to the left of the red **MILL 05** sign. Walk up the yellow-edged stairs. The map switches from **1F** to **2F** and shows the walls on your floor. The count covers both floors.

1. From the upper landing, face the rear wall. Select the screwdriver with **4** and undo the four silver screws on one panel. It packs into a single pallet on the upper floor.
2. Press **E** to pick it up. Walk back downstairs, around the factory and up the ramp. Shred the panel and smelt its 40 scrap for **2 ingots**. You can also use **G** to leave the pallet on a clear patch of deck and return after saving. Keep the stair opening clear.
3. For a full teardown, remove all twelve upper panels from inside and wrench off both roof strips from below. Carry the pallets down as you go. When the upper floor is clear, unbolt the stairs at their foot. Look up near the entrance to release the deck. Finish the ground walls from outside and remove the remaining posts.

The stairs and deck stay locked while you or a loose pallet still need them. If a panel has no room to drop, carry a load out first. The mill yields **92 ingots** across **39 loads** with the two starting tools.

### Bay 04 garage

Hold **M** and find Garage in the upper left corner beside the Metal Shack. Follow the main lane past Storage and turn left between the refrigerator and the shack. Walk toward the yellow and black stripe over the open bay. The garage has four 5 × 5 × 3 m cells and a 10 × 10 m footprint.

- **Join the rear bays.** Walk inside to the red divider marked **04 A**. Use the screwdriver on a silver corner screw. Walk around the center post through the open front bays to **04 B**. The same screw is missing on this side. Finish the other three from either side. Pick up the single pallet and carry it straight through the new opening. Processing it gives 40 scrap, enough for 2 ingots.
- **Strip the window.** Walk down the gap between the garage and the Metal Shack. The taped window has four silver screws around the white frame. Use the screwdriver to free the frame and reveal the opening. The frame yields 2 Metal.
- **Open the exhaust.** On the next panel, remove the four screws on the red **EXHAUST / 04** guard. Switch to the wrench for the two orange bolts on the fan. The guard and fan travel separately and yield 1 and 2 Metal respectively.
- **Open a passage.** Stand outside the front wall. Press **1** for the wrench or **2** for the installed ratchet. Remove the four orange bolts on the middle sheet marked **BAY**. The wheel emblem and **04** stay attached. Walk through the 1.67 m gap. Each of the seven exterior walls has three sheets with four bolts each. Every sheet gives 40 scrap, enough for 2 ingots. Only the center sheet on a fitted wall requires the window or vent to come off first.
- **Open the roof.** Stand outside the front and look up. Each half has two orange bolts on the red fascia. Use the wrench. The two roof loads yield 5 Metal each.
- **Cut the frame.** Install the powered cutter at the Workbench. Select **5** for plasma or **0** for Auto. Look down at the steel across the entrance. Hold the left mouse button on each cyan mark. The first cut leaves a dark seam. The second releases one load. Work from above the recessed beams and below the overhead beams.
- **Clear one corner.** Facing the entrance, strip the first left wall and the left roof. Cut the two beams across the entrance and the two along that wall, then cut the corner column near its foot and head. The neighboring bay stays standing. Aim at locked steel to see what still rests on it.

The four cells share 12 ground beams, 12 overhead beams and 9 columns. Each piece yields 2 Metal. Use **E** to lift each pallet and deliver it to the Shredder. Transfer the scrap to the Smelter for **125 ingots** from all 60 loads. The map marks the divider in teal and shows the remaining frame, walls and load count.

### Metal Shack

Hold **M** and look for the **Metal Shack** near EXIT 01, on the same side of the road as Storage. Approach the orange shutter from the refrigerator side. On the map, the thick orange bar marks the shutter. A teal arrow marks the entrance once you take it off. The remaining walls and corner posts disappear from the outline as you work.

The map and HUD count **16 loads** for the shack, including the generator. **Locker 17** is a separate job. Its teal marker remains until you dismantle the locker, even if you have already cleared the building.

1. **Look inside.** On the left of the shutter, undo the four silver screws around the white window frame with the screwdriver. The glass comes away with the frame. Look through the opening to see the locker. Carry the frame to the Shredder and transfer its 40 scrap to the Smelter for **2 Metal**.
2. **Strip the exhaust.** On the right, unscrew the four corners of the orange guard marked **EXHAUST / 01**. Use the wrench on the two orange bolts beside the fan. The guard and fan are separate metal loads.
3. **Choose an entrance.** Unbolt the shutter, or remove all four screws from a wall panel. The window must come off before front panel A. The guard and fan must come off before front panel B. The rear and both side walls can come off first. Look down near the last screw for the pallet.
4. **Recover the generator.** Use the wrench on the orange bolt and the ratchet on the seized bolt. Use the intact generator as a power unit. You can leave both the machine and locker standing while stripping the shell.
5. **Take down the roof and beams.** From outside the shutter, look up at the two orange bolts on each roof section. After removing the roof section and both walls meeting at a corner, use the ratchet on that beam's two seized bolts. The pipes and labels travel with their roof sections.

The two starter tools can recover **29 ingots** from the window, guard, fan, walls, shutter and roof. The generator and four beams require the ratchet.

### Storage

Hold **M** and find **Storage / 13** beside Repair 06, just past the factory on the left. Look for **BAY / 03** above the red shutter. The map counts the building and cooling unit together. The teal **Shelves** marker tracks [five more loads](#furniture-inside-buildings) worth **10 Metal** separately.

1. Unbolt the shutter with the wrench and pick it up with **E**. The orange bar on the map becomes a teal arrow. Shred and smelt the shutter for **4 Metal**, enough for the ratchet.
2. Try opening a second route through the building. Choose any wall, press **4** for the screwdriver and remove its four round silver screws. The last screw releases one pallet worth **40 scrap**. You can also start here and leave the shutter in place.
3. Inside, use the ratchet on the cooling unit's seized hex bolt and undo the ordinary bolt. Keep the cooling unit as a power unit.
4. Unbolt both roof sections from the front. Each corner beam stays locked until its roof section and both adjoining walls are off. Use the ratchet on the beam's two hex bolts.

The shutter, five walls and two roof sections yield **24 ingots** with starting tools. You can leave the shelving standing even after the map reads **Storage / Clear**.

### Workshop

Hold **M** and find **Workshop / 13** on the right of the exit gate. Walk past the parked vehicles to the cream building with the SOL sun and **BAY / 02** sign. The orange shutter faces the red toolbox and green dumpster.

- **Open the front.** Use the wrench on the two orange shutter bolts, one on each rail. Step toward each bolt to bring it within reach. The shutter yields **4 Metal** after shredding and smelting. The map shows a teal arrow where the door was.
- **Make a side entrance.** Use the screwdriver on the four round silver screws of any wall. The upper pair sit just below the roof. Finish near the end where you want the pallet to drop. Even with the shutter closed, a missing wall gives access to the desk and compressor.
- **Recover the compressor.** Look for the two cylinders in the middle of the building. Undo the ordinary bolt and use the ratchet on the seized bolt. Keep the intact unit for crafting. The red air compressor outside is a separate job.
- **Dismantle the frame.** Unbolt the two roof sections from the front. Each raised section travels with its roof. A corner beam needs both adjoining walls and its roof removed before its two seized bolts can turn.

The shutter, five walls and two roof sections yield **24 ingots** with starting tools. The [office desk](#furniture-inside-buildings) on the right adds **6 Metal** across three loads. Its marker stays on the map until the last desk part comes off.

### Furniture inside buildings

Hold **M** to find the furniture labels for the Metal Shack, Storage and Workshop. Use the wrench on the two orange bolts of the roller shutter. Move the dropped shutter out of the doorway and walk in. Each shutter yields 4 Metal, already included in its building's total.

- **Metal Shack** — Remove the two door bolts and the four rear panel screws on locker 17, in either order. The two bolts at the bottom release the shell.
- **Storage** — Unbolt the three shelves in any order. When all three are out, walk around to the outside of each blue end frame to reach its two low bolts.
- **Workshop** — Unscrew the four corners of the desktop and unbolt the file drawer. Either can come off first. Remove the bolts at the bottom of the desk frame last.

The furniture stays in place if you dismantle the surrounding building first. All furniture loads go to the Shredder. Each map label disappears when the last mounted part comes off.

### Industrial equipment

Hold **M** to find three lettered markers along the fences. Each machine comes apart with the starting screwdriver and wrench. The letter disappears when the last part comes off. A yellow dot stays on each dropped load.

- **M · Motor assembly** — Walk left from the factory ramp toward the fence. Unscrew the four corners of the orange **DRIVE / 12** shroud. Unbolt the motor at its four mounts, then unbolt the bed.
- **P · Water pump** — Follow the same fence toward the gate. Unscrew the blue front cover, undo the single bolt at the center of the brass impeller and remove the housing. The pump motor comes off next, then the skid.
- **C · Air compressor** — Across the yard, look for a red tank between the Workshop and the fence. Unscrew the yellow belt guard. The compressor head and electric motor come off in either order. Remove both before unbolting the tank, then the wheeled base.

Keep the three motors and compressor head intact. Process the remaining scrap at the Shredder and Smelter.

### Pickup, van and tanker

Walk to the parking spaces on the right of the main lane. The red pickup is closest to the road. The blue van and yellow tanker sit beyond it. Each vehicle has **17 loads**. Aim at a part to see how many you have removed. Hold **M** to see which wheels, batteries and body sections remain.

1. **Start at either side.** Undo four orange lug bolts on a wheel with the wrench. The chassis rests on a skid, so you can take every wheel first. Unbolt the two hinges on either numbered cab door to see the seats and steering wheel. Each front fender has four silver screws.
2. **Walk around to the headlights.** Unscrew the four corners of the hood. The grille and hood come off together. The green ECU board on your left has two screws. The radiator on your right has two bolts. Remove them in either order, then unbolt the engine block. Removing a fender lets you see inside, but the hood still has to come off.
3. **Carry each loose part to the factory.** Store the ECU on the component rack. The orange battery box at the rear can power the cutter.
4. **Use the powered cutter on the welds.** Both doors must be off to cut the cab. The hood, both fenders and engine bay parts must be off to cut the cradle. The battery box must be off to cut the pickup bed, van body or water tank. Cut the chassis last, once the four wheels and the other three welded assemblies are gone.

The four welded loads add **22 Metal**. You can leave a partly dismantled vehicle and return after installing the cutter.

### Street infrastructure

All six jobs use the starter wrench and screwdriver. Hold **M** to find them. Take each loose load to the Shredder and smelt the scrap, except for the two lamp boards. Those go to the Workbench.

- **Utility line** — Look up beside Storage. Each gold clamp, **A** and **B**, has two orange bolts. Start at either end. After the fourth bolt, look down near the clamp you finished last for the cable coil. Both poles can now come off at the base.
- **Streetlights** — Find one near the ramp and one near the exit. Unscrew the four corners of the service cover and remove the two screws on the green board. The lamp goes dark. Keep the board for crafting. You can unbolt the lamp arm before or after the board. The base bolts release the post once both are off.
- **Road signs** — Remove the four screws on the blue parking sign or red exit sign, then unbolt its post. Removing the exit sign leaves the exit lock in place.
- **SCRAP service gate** — Approach from the parking side. Unbolt the gold latch on the right, then the two hinges on the left. Walk through to the stacks. Each side panel has four screws. Its post comes free once both the panel and the gate are off. This short fence is inside the yard. **EXIT 01** remains the only way out of the block.

## First Block saving and limits

Older saves keep the value of previously shredded loads, including scrap on the tray or in hand. Parts still waiting to go through the Shredder use the [current yields](#scrap-and-smelting).

Progress saves every 15 seconds, on machine transfers and purchases, on key gate events and when pausing or quitting. Reload starts you beside the ramp. Partial fasteners, physical loads, machine work, stock, upgrades and gate completion persist. Loads use compact pallets and restart without momentum. A load needs clear, level ground or deck space. The outer boundary remains after the fence is gone.

Older saves gain Repair 06 and Mill 05 intact. A pallet obstructed by a new wall, desk or stair flight may move to a clear spot in a nearby aisle or on the ground floor.

Saves with untouched buildings and a clear work area can gain the wider cells. If you have already worked on the garage, mill, repair shop, pump or motor assembly, or have a loose load in the expanded area, your save keeps the earlier grid. Older garages retain their single panels and the original screw progress. Pre-frame saves can also retain bolt-on posts or an open interior if the later supports would interfere with saved work.

If you already worked on a garage wall that now has a window or vent, your screw progress carries over. Remove the fitting to continue. Walls you already took down keep their original yield and leave no extra fittings behind.

The Metal Shack blueprint keeps the previous layout, fastener order and part IDs. Your existing work, carried and dropped parts, machine loads and payments carry over.

Older First Block saves retain the original design of each washer, microwave or refrigerator you have already started dismantling. Untouched appliances use the new designs.

In older saves, each wall bolt on the Metal Shack, Storage or Workshop passes its progress to the two screws on that side. Existing four-screw progress stays intact. Storage and the Workshop each keep all 13 load IDs, including parts in transit or already processed. If you had already removed a Metal Shack front wall, its fittings left with it and previously processed scrap keeps its original value. On partly dismantled front walls, remove the new fittings before resuming the screws.

In existing version 7 saves, newly added freestanding objects start intact. Wheels already salvaged stay off, and partial wheel cuts carry over as lug progress. If a cab or engine bay was already removed as one load, its smaller parts stay removed and the yard total reflects that. Partly cut assemblies keep their progress and require the new fittings to be removed before cutting resumes. The demo slot is `user://first_block_demo.json` in the Godot data directory for **Scrap Town - The First Block**. On the first interactive launch, the game tries to import compatible version 6 First Block progress from the previous project folder. Saves with progress that cannot be reconciled with this yard may start fresh. The previous files remain untouched. Existing storage and Refinery purchases are honored. Old processing queues finish in the background. The shop only offers equipment used by the demo.

## Verification

Run the following checks separately from the project root. Replace `godot` with your Godot console executable as needed.

For the My Plot and First Block crafting smoke checks, run `.\tests\verify.ps1 -Suite plot_smoke,crafting_smoke`.

For the exterior Shredder and ramp route, run `.\tests\verify.ps1 -Suite shredder_feed`. The `--shredder-only` render captures a full-size wall sheet staged on the bed and feeding through the rollers.

For a quick [rendering performance check](docs/DEVELOPMENT.md#rendering-performance), run `godot --path . --script res://tests/profile.gd --disable-vsync --disable-render-loop -- --offscreen --arrival-only`. It measures the first 120 frames after warm-up at the First Block entrance with a fresh, isolated game.

```powershell
.\tests\verify.ps1
godot --path . --script res://tests/render.gd
godot --path . --script res://tests/render.gd -- --sol-only
godot --path . --script res://tests/render.gd -- --components-only
godot --path . --script res://tests/render.gd -- --shredder-only
godot --path . --script res://tests/profile.gd --disable-vsync
```

See the [developer guide](docs/DEVELOPMENT.md#verification) for the current results and remaining playtest work.

## Working with the project manager

In a Codex chat opened in this repository, talk directly to the project manager.
The manager reads the [project board](PROJECT.md), assigns relevant specialists,
integrates their work and reports the test results. You can use ordinary language.

- **Status** — “What can I play today, and what needs my decision?”
- **Idea** — “Idea: Would a handcart make hauling more fun or just add another step?”
- **Plan** — “Plan one improvement to the first salvage run. Keep the files unchanged.”
- **Build** — “Make the Shredder easier to spot from the ramp. Keep the layout and economy unchanged. Test the result.”

Start with **Idea:** or say **“Run this by Idea Partner”** to talk through a rough
idea in this chat. The [Idea Partner](.codex/agents/idea_partner.toml) gives
candid feedback and can suggest a small playtest. Keep asking follow-up questions.
Discussion leaves the game and project board unchanged. Ask separately to record
the idea, make a plan or build it.

The [project instructions](AGENTS.md) define the manager's role. You can also
invoke the [team workflow](.agents/skills/salvager-dev/SKILL.md) with `$salvager-dev`.
