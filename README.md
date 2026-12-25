# Scrap Town

Build and dismantle your own industrial yard in **My Plot**, from steel frames and Sol appliances.

[Player field guide (PDF)](output/pdf/Scrap-Town-Field-Guide.pdf) · [Developer guide](docs/DEVELOPMENT.md) · [Project board](PROJECT.md) · [Design brief](PLANETARY_SALVAGER_GDD.md) · [Game identity](PLANETARY_SALVAGER_GDD.md#game-identity)

See the [appliance catalog](docs/APPLIANCE_CATALOG.md) for current and proposed payouts. The [component library](docs/COMPONENT_LIBRARY.md) shows the [eight recovered Sol parts](docs/COMPONENT_LIBRARY.md#sol-components) and which ones stay intact. The [panel library](docs/PANEL_LIBRARY.md) calculates scrap from the material area of shared panels. See the [design direction](PLANETARY_SALVAGER_GDD.md#appliance-expansion-and-older-device-rework) for planned reworks.

For the planned full-game economy, see [workshop storage](PLANETARY_SALVAGER_GDD.md#workshop-storage), [salvage and crafting](PLANETARY_SALVAGER_GDD.md#salvage-and-crafting) and the [departure menu](PLANETARY_SALVAGER_GDD.md#departure-menu). The instructions below cover the current playable build.

## Play

On Windows, double-click **[Play.cmd](Play.cmd)** or open [project.godot](project.godot) in Godot 4.6 and press **F5**. Both open [My Plot](scenes/plot.tscn). The launcher checks `GODOT4`, the local Godot 4.6.3 installation and `godot` on PATH.

### My Plot

The first visit starts with paving, a perimeter fence and the parked factory. Press **B** to edit the layout. Choose **Steel frame** and adjust width and depth from 1 to 6 cells. A **6 × 6 × 3 m** cell covers two by two squares on the 3 m placement grid. It starts with bare columns, beams and a central roof support. Neighboring cells in the same frame share steel. The former building presets are retired; existing saved buildings and their wall-mounted storage are removed when an older layout is loaded. Other placed objects and freestanding storage remain. Newly built frames and their fittings save normally.

**Left-click** to place, **R** to rotate, **right-click** to remove and **Ctrl+Z** to undo. Leave one grid square between buildings. The orange area protects the ramp and spawn. **Esc** discards your edits and returns to play.

**Save & play** writes the layout to `user://custom_plot.json` and starts you at the ramp with all salvage tools. Saving the layout or restarting resets dismantling and factory progress.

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

Press **F → 6** with empty hands. Use the **mouse wheel** or **Q / E** to choose a microwave, washing machine, refrigerator, dryer, dishwasher, electric oven, countertop oven or dining table. While carrying a table, press **T** to turn it over and reach its screws. The **service bench** near the ramp holds objects at a good height, with room to walk all the way around. You can also set objects and loose parts on any flat top, such as a table or a washer. Nothing comes off an object while something rests on it. Aim at the floor and press **R** to rotate in 90° steps. A visible 10 cm grid guides the footprint and the arrow marks the front. Appliances can sit directly next to each other; leave room to work on the back and sides when needed.

**Left-click** a teal preview to place the device. **Right-click** a device placed this way to remove it before dismantling starts. Both actions save immediately. The plot editor marks floor devices in amber.

Press **F** to return to salvage. Aim at an attached part and press **E** to carry the whole device, even halfway through dismantling it. Face clear, level ground. Press **R** to rotate the device in 90° steps. The arrow shows the front. Press **E** again to set it down. The device keeps its size and fastener progress. Parts you already removed stay where you left them. If the device won't fit, it stays in your hands.

To take just one part, undo its last bolt or screw and press **E** on that loose part. A loose cover stays with the device until you lift it off. At a processing station, **E** hands over individual loads. **G** also sets down a load.

Layouts from older versions are set aside as `custom_plot.json.old`, and the plot starts empty.

Moving a device during salvage lasts for the current **My Plot** session. Ground placement of carried devices also shows the 10 cm grid and snaps to it. Use the placement tools to edit the saved layout. Floor appliances from layouts saved before the 10 cm grid are removed on load and can be placed again; other layout contents remain.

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

**My Plot** keeps your layout and resets salvaged items and crafted upgrades when you reload.

### Scrap and smelting

The Smelter makes **1 iron ingot from 20 scrap**. It keeps any extra scrap for the next delivery.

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

Walk up the crawler ramp, pass the Workbench on the right and look at the shelf opposite the bunk. **My Plot** starts with the radio installed. The installation saves with your other upgrades.

Aim at the set with empty hands. **E** switches it on or off. **R** switches between the plucked strings of **Frontier FM** and the electric piano of **Orbit AM**. Use the **mouse wheel** or **+ / −** to adjust the five volume levels. Each session starts with the radio off, tuned to Frontier FM at level 3.

Walk down the ramp and listen as the music fades. At level 3 the radio carries up to 40 m. Walls muffle it, and the same song keeps playing while you're away. The pause menu's sound switch mutes the radio along with the tools and machines.

### Washing machine

Hold **M** and find the washer between **Storage** and the **Metal Shack**, on the left side of the central lane. Look for cream panels, an orange dial and a steel ring around smoked glass. The entire machine comes apart with starting tools. Try the motherboard first.

1. Unscrew the top cover: two screws in its front rim, two in its back rim. Hold **left mouse** on each screw. **0** picks the tool automatically. **4** selects the screwdriver and **1** selects the wrench for orange hex bolts.
2. Press **E** to lift off the top cover. Face clear ground and press **G** to set it aside. Remove the two screws on the green motherboard above the drum and press **E** while still aiming at it. Walk up the factory ramp, turn **right** to the **Workbench** and press **E** to open [crafting](#workbench-crafting). The Shredder refuses the board.
3. Use the wrench on both door bolts. Lift the door off to see through the round opening. Unscrew the four corners of the front panel to reach the pump. The drum needs both the front and control panels off. Remove its four bolts. Open the rear panel for the motor. Remove the top cover, stand close behind the washer and look down to undo both heating element bolts. Once all panels and components are off, press **E** to pick up the bare frame and bottom plate together.
4. Keep the motor, pump, heating element and motherboard intact. Shred the other nine loads for 80 scrap, enough for four ingots. The door and controls give 5 each, the drum 10 and the Washer frame 15.

The [washer recipe](data/objects/washing_machine.tres) draws its internal parts from the [shared library](data/objects/standard_components.tres). Each placement keeps its own fastener and delivery progress.

### Dryer, dishwasher and ovens

Each has a motherboard beneath the top cover, above its working compartment. Keep the motors, pumps, heating element and boards intact for the component rack or Workbench.

- **Dryer** — Beside the washer, look for the **DRY** badge and lint vent. The door bolts are on the right. Lift off the top cover and reach the two heating element bolts from behind, just like the washer. The dryer has no pump. Remove the rear panel for the motor. The drum gives 10 scrap and the nine metal loads give 80 altogether.
- **Dishwasher** — Look for the amber timer and recessed grip. Two baskets sit behind the door. Remove the rear panel and crouch to reach the heating element above the motor and pump. The heater and pump take two bolts each, the motor four.
- **Electric oven** — The full-size oven has four orange dials, four burners and two racks behind smoked glass. Remove the rear panel and undo both heater bolts. The door can stay on. Each outer panel gives 10 scrap, for a total of 65 including the door, controls and frame. The dishwasher also gives 65.
- **Countertop oven** — The smaller model has a flat lid, two orange dials and a single low rack. Remove the rear panel to reach the heater above the cavity. It gives 50 scrap.

### Refrigerator and microwave

Hold **M** for both locations. Save the boards and power modules for crafting. Shred the steel casings.

- **Refrigerator** — Find the tall cream cabinet with a temperature display between its doors between Storage and the Metal Shack. Remove the top for the motherboard and the rear for the compressor. Each door reveals a four-bolt liner with shelves. The top has two screws on the front edge and two on the back. The 12 parts yield 115 scrap and two intact components.
- **Microwave** — Beside the Metal Shack, remove the lid for the motherboard and transformer or the rear for the magnetron. Both sides come off separately. The cavity and turntable stay on the final frame. The 10 parts yield 40 scrap and three intact components.

## Verification

Run the following checks separately from the project root. Replace `godot` with your Godot console executable as needed.

For the My Plot and crafting smoke checks, run `.\tests\verify.ps1 -Suite plot_smoke,crafting_smoke`.

For the exterior Shredder and ramp route, run `.\tests\verify.ps1 -Suite shredder_feed`. The `--shredder-only` render captures a full-size wall sheet staged on the bed and feeding through the rollers.

For a quick [rendering performance check](docs/DEVELOPMENT.md#rendering-performance), run `godot --path . --script res://tests/profile.gd --disable-vsync --disable-render-loop -- --offscreen`.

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
