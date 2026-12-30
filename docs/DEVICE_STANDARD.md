# Scrap Town · Device construction standard

**Appliances** · [Washing machine](#washing-machine) · [Dryer](#dryer) · [Dishwasher and electric oven](#dishwasher-and-electric-oven) · [Microwave](#microwave) · [Shared components](#shared-components)

The [microwave and refrigerator](APPLIANCE_REDESIGN.md) use separate outer panels, independent service routes and a frame removed last.

The washer and dishwasher share the [generic pump](APPLIANCE_CATALOG.md#shared-pump-and-heating-element). The dryer has no pump. All three share the oven's two-bolt heating element.

**Panel yields.** The [panel library](PANEL_LIBRARY.md) calculates scrap from material area for catalog panels. The [appliance catalog](APPLIANCE_CATALOG.md#size-based-panel-yields) separates current payouts from proposed changes to other panels.

Give the player a choice of what to recover first. The same green motherboard sits beneath the top cover above the washer drum and microwave cavity. The player learns its two teal screws once. Removing it exposes two empty mounting holes on the steel frame.

**Recovery.** Store intact components on the truck rack. Send waste to the Burner and metal to the Recycler. The Smelter uses 100 scrap per iron ingot and keeps leftovers.

### Recycling a partly dismantled appliance

Every new appliance follows the same rule. Once the player removes all intact components, waste and objects resting on the appliance, they can carry the remaining recyclable metal to the Recycler in one load. There is no minimum percentage to dismantle. A loosened component still in its mount counts as present.

Use the same recovery classification and scrap value for each part whether it arrives separately or attached. Metal drums, baskets, liners, tanks and frames can stay together. Exclude anything already taken away. Refuse the whole load if the Recycler is busy or the tank lacks room. Pay once when processing finishes.

Wall mounts still have to be released. The indoor AC needs its fan and coil removed to reach the motor, leaving the backplate to unbolt and recycle separately. The wall stays in place. Furniture and vehicles keep their own dismantling rules.

Cover each appliance in the [Recycler checks](../tests/shredder_feed.gd), including refusal with components attached and the remaining scrap payout.

| Appliance | Width × depth × height | Loads | Fasteners | Scrap | Intact components |
| --- | --- | ---: | ---: | ---: | ---: |
| Washing machine | 1 × 1 × 1 m | 13 | 38 | 80 | 4 |
| Dryer | 1 × 1 × 1 m | 12 | 36 | 80 | 3 |
| Dishwasher | 1 × 1 × 1 m | 11 | 30 | 65 | 4 |
| Electric oven | 1 × 1 × 1 m | 9 | 24 | 65 | 2 |
| Countertop oven | 1 × 0.5 × 0.66 m | 9 | 24 | 50 | 2 |
| Microwave | 1 × 0.5 × 0.5 m | 10 | 28 | 40 | 3 |
| Refrigerator | 1 × 1 × 2 m | 12 | 36 | 115 | 2 |

In **My Plot**, press **F → 6**. Cycle devices with **Q / E** or the wheel, rotate with **R** and click a clear floor position. Press **F** to return to salvage. Try **0** for automatic tool selection, **4** for a screwdriver and **1** for a wrench. The illustrations below use the game models at three stages of disassembly.

## How every appliance fits together

Design the frame, panels and internal parts as one assembly. With a cover
off, the player should be able to see what holds each part up and where it
connects.

- **Frame.** Run supports back to the base or rails. Give heavy parts a
  cradle or bracket that follows their shape. Leave room for tools and removal.
- **Panels.** Seat edges against a lip, gasket, rail or flange. Align seams,
  hinges and fasteners with the surfaces they join.
- **Openings in a continuous panel.** Model the face as one pressed skin
  with a real cutout. Follow the opening with a continuous rounded edge.
  Recess the gasket and form any hinge wells in the same skin. Keep seams
  at actual part boundaries. Separate rounded strips leave false joints
  where they meet at the corners.
- **Components.** Shape the surrounding space around the working parts.
  Run visible pipes, wires and ducts between real fittings. Keep long runs
  against a support and clear of moving parts.
- **Dismantling.** Give each fitting one owner. Removing a part should reveal
  a seat, socket or empty fixing hole. Nothing left behind should float.
  Use the existing parts for these details without adding salvage, simulated
  connections or extra removal steps.

**Fridge example.** The 79 cm food compartment holds two full-depth
shelves. The liner steps forward above the compressor to form a 42 cm
crisper compartment. The compressor sits behind the drawer on rubber mounts in a steel cradle.
Copper lines and the logic ribbon stay supported by the frame when the
compressor comes out.

Use the same testing session to inspect the assembled appliance, the open
compartment and the stripped frame. Trace each visible connection at both ends.
Inspect openings head-on and at an angle. Check that the surround stays
smooth around the opening and the cutout is clear behind any glass.

## Sol appliances

The assembled models share chipped cream enamel, steel trim, charcoal guards and orange controls. Cross-head screws and hexagon bolts show which tool to use. The teardown illustrations below show the same mount locations with earlier finishes.

| Washing machine | Dryer |
| --- | --- |
| ![Washing machine with left hinge](appliances/sol_washer.png) | ![Dryer with right hinge, lint grille and DRY badge](appliances/sol_dryer.png) |
| **Dishwasher** | **Refrigerator** |
| ![Dishwasher with timer and recessed grip](appliances/sol_dishwasher.png) | ![Refrigerator with freezer and temperature strip](appliances/sol_refrigerator.png) |
| **Countertop oven** | **Microwave** |
| ![Countertop oven with flat lid and two dials](appliances/sol_countertop_oven.png) | ![Microwave with turntable behind the mesh](appliances/sol_microwave.png) |

![Full-size oven with four burners and two wire racks](appliances/sol_oven.png)

**Lids.** Every lid is a folded tray with a clean top. Two screws go through its front rim and two through its back rim, into steel tabs on the frame.

**Screw lines.** At each corner the screws stand in one line, from the lid rim down the front or back, mirrored left and right. A recipe's `screw_line` sets the distance from the middle: 0.435 m on the washer, dryer, dishwasher and both ovens, which have a 0.95 m control strip, and 0.46 m on the refrigerator. Where a full side panel meets a full front or back panel, their screws sit at the same heights. The bottom hinge bolts of the dishwasher and both ovens stand on the same line. Hinges at the side of a door stay at the hinge.

## Washing machine

The washer has a **1 × 1 × 1 m cubic outer envelope**: 1 × 1 × 1 appliance units. Individual panels and the internal frame fit inside that envelope, so their dimensions can be slightly smaller. This cube is the reference for appliance sizes.

![Washer assembled, with the door off and circular opening visible, with panels removed, and with just the steel frame and bottom plate remaining.](appliances/washer.png)

*Left to right — assembled washer, door removed, exposed drum in its cradle, and the complete frame with its bottom plate. The motor is serviced from behind.*

Start at the **top cover** for the motherboard, the **rear panel** for the motor or the **door** for the pump. The drum needs both front openings clear. The side panels and lid can come off independently.

| Part | Quantity | Fasteners per part | Remove first | Recovery |
| --- | ---: | --- | --- | --- |
| Top, rear, left and right panels | 4 | 4 screws | Free access | 10 scrap each |
| Door | 1 | 2 bolts | Free access | 5 scrap |
| Front panel | 1 | 4 screws | Door | 5 scrap |
| Control panel | 1 | 2 screws | Free access | 5 scrap |
| Motherboard | 1 | 2 screws | Top cover | Intact part |
| Electric motor | 1 | 4 bolts | Rear panel | Intact part |
| Drum | 1 | 4 bolts | Front and control panels | 10 scrap |
| Pump | 1 | 2 bolts | Front panel | Intact part |
| Heating element | 1 | 2 bolts | Top panel | Intact part |
| Washer frame (includes bottom plate) | 1 | None | All other parts | 15 scrap |

Taking off the door reveals a round opening through the front sheet. The steel lip and rubber gasket stay on the sheet. Remove the front and control panels to free the drum, undo its four orange bolts and press **E** to lift it out.

The steel cradle and threaded mounting points stay welded to the bottom plate. Once the other twelve parts are off, aim at the bare frame and press **E** to lift it as one piece.

The front controls and motherboard are separate loads. Store the motor, pump, heating element and motherboard. Send the other nine loads through the Shredder and Smelter.

### Washer pump and heater

![Washer heater and both bolts seen from behind with the lid removed](appliances/washer_01_heater.png)

Remove the door and front panel to reach the two pump bolts below the drum. For the heater, undo the four screws on the top and lift it off. Stand behind the washer and look down into the channel between the drum and rear cover. Undo both upward-facing bolts and press **E** to lift the element. Neither the drum nor the rear cover needs to come off.

## Dryer

![The washer has two hinge bolts on the left. The dryer has both on the right, with a lint grille beneath them.](appliances/sol_laundry.png)

The [dryer](../data/objects/dryer.tres) has right-hand hinges, a left-hand handle and the same top service route as the washer. The dryer has no pump. Keep its three components intact. The drum gives 10 scrap and the frame gives 15.

| Component | Location | Removal |
| --- | --- | --- |
| Heating element | In the upper service space above the drum, mounted to the frame under the top panel | Undo the four top-panel screws and lift off the panel. Undo the element's two bolts and lift it out intact. It uses the same component and mounting pattern as the electric oven. |
| Electric motor | Low at the rear | Remove the rear panel, undo the motor's four bolts and lift it out intact. |
| Motherboard | Above the working compartment | Remove the top cover, undo the board's two screws and lift it out intact. |

Remove the heating element before lifting the frame. Carrying a partially stripped dryer keeps the element in its mounting channel until you take it out.

## Dishwasher and electric oven

See the [current oven, countertop oven and dishwasher](#sol-appliances) above.

Undo the two bottom hinge bolts to lift the door away. The [dishwasher](../data/objects/dishwasher.tres) has a lower basket for plates and an upper basket for cups. Remove the rear panel to reach its motor, pump and heater. The [electric oven](../data/objects/electric_oven.tres) has a four-ring cooktop and two racks. The [countertop oven](../data/objects/countertop_oven.tres) has a flat lid and one low rack. Both heaters come out through the back with the door still attached. Each machine has a motherboard above its working compartment under the top cover.

| Load | Fasteners | Access | Recovery |
| --- | --- | --- | --- |
| Dishwasher and electric oven tops and sides, all rear panels | 4 screws each | Free access | 10 scrap each |
| Door | 2 bolts | Free access | 5 scrap |
| Control panel | 2 screws | Free access | 5 scrap |
| Motherboard | 2 screws | Remove top cover | Intact |
| Either oven heating element | 2 bolts | Remove rear | Intact |
| Countertop oven lid and sides | 4 screws each | Free access | 5 scrap each |
| Dishwasher pump and heating element | 2 bolts each | Remove rear | Intact |
| Dishwasher motor | 4 bolts | Remove rear | Intact |
| Frame with cavity and racks | None | Remove all other parts | 15 scrap |

| Model | Cooking space | Rear access |
| --- | --- | --- |
| Electric oven | ![Two wire racks](appliances/oven_01_inside.png) | ![Heater behind cavity](appliances/oven_01_heater.png) |
| Countertop oven | ![One low rack](appliances/countertop_oven_01_inside.png) | ![Heater above cavity](appliances/countertop_oven_01_heater.png) |

![Countertop oven with flat lid and two controls](appliances/countertop_oven_01.png)

### Dishwasher pump and heater

![Two dishwasher baskets with the door removed](appliances/dishwasher_baskets.png)

The lower basket has about 33 cm of clearance for plates. Both baskets stay with the frame. The back wall separates them from the service compartment.

![Rear view of the dishwasher heater, motor and pump](appliances/dishwasher_01_heater.png)

Remove the four rear screws and lift off the panel. The heater sits above the motor and pump. Crouch for the lower bolts. The three components can come out in any order with the door still attached.

## Refrigerator

![Refrigerator with the two doors off and four bolts on each liner.](appliances/refrigerator_01_freezer_liner.png)

The **two doors** come off independently. Four bolts hold each liner, and its shelves travel with it. Remove the top cover to reach the motherboard. Remove the rear cover for the compressor. 

## Microwave

The microwave motherboard now sits above the cavity beneath the lid.

Remove the lid for the motherboard and transformer or the rear for the magnetron. Both sides come off independently. The oven cavity and turntable stay with the frame. See the [full parts lists](APPLIANCE_REDESIGN.md).

## Shared components

The [generic component library](COMPONENT_LIBRARY.md) collects reusable components and their proposed appliance uses.

**One component unit (1 U) is 5 cm.** It is the width of a motherboard standing on edge. Give every component a whole number of units along each axis. A metre is 20 U. Plan appliance envelopes in 0.5 m increments. Panel thickness, fastener offsets and clearances use finer measurements. Dimensions below describe nominal bodies. Small hardware and trim can project past them. The placement tool reserves extra clearance and uses a 0.25 m floor grid.

**Workshop shelves** have 40 U (2 m) of clear width. The upper two shelves have 15 U of usable depth and the bottom shelf has 21 U. An upright standard motherboard occupies **1 × 4 × 6 U** in width, depth and height. Every component snaps to a 1 U grid. The left and front edges of the footprint align to grid lines so boards and motors can sit flush. The wheel moves any part in 1 U depth steps.

One row can hold **40 upright boards** or **six washer motors and four boards** side by side. Additional rows fit behind them according to their depth. Components keep their size when picked up, rotated and put away.

**One component has one definition.** The library owns its name, size, mounting pattern, connection type, salvage value and processing route. An appliance chooses the component's location, orientation and access cover. A motherboard keeps the same model, two screws and crafting uses in both machines.

### Implemented modules

Body sizes use width × depth × height before rotation. Spacing is measured between fastener centres on the face the player works on.

| Component | Body (U) | Body (m) | Pattern | Spacing (m) | Tool |
| --- | --- | --- | --- | --- | --- |
| Motherboard | 6 × 1 × 4 | 0.30 × 0.05 × 0.20 | B | 0.25 | Screwdriver |
| Electric motor | 6 × 6 × 5 | 0.30 × 0.30 × 0.25 | C | 0.20 × 0.15 | Wrench |
| Pump | 4 × 4 × 4 | 0.20 × 0.20 × 0.20 | B | 0.15 | Wrench |
| Legacy heat pump | 7 × 5 × 4 | 0.35 × 0.25 × 0.20 | B | 0.25 | Wrench |
| Heating element | 10 × 5 × 3 | 0.50 × 0.25 × 0.15 | B | 0.40 | Wrench |
| Drum | 12 × 12 × 12 | 0.60 × 0.60 × 0.60 | C | 0.50 × 0.50 | Wrench |
| Transformer | 4 × 4 × 4 | 0.20 × 0.20 × 0.20 | B | 0.15 | Wrench |
| Compressor | 8 × 8 × 6 | 0.40 × 0.40 × 0.30 | C | 0.30 × 0.20 | Wrench |
| Magnetron | 3 × 4 × 3 | 0.15 × 0.20 × 0.15 | B | 0.10 | Wrench |

### Mounting points

```text
    A · Centre           B · Pair          C · Four corners
  ┌─────────────┐     ┌─────────────┐      ┌─────────────┐
  │             │     │             │      │  ●       ●  │
  │      ●      │     │  ●       ●  │      │             │
  │             │     │             │      │  ●       ●  │
  └─────────────┘     └─────────────┘      └─────────────┘
```

The service face has its origin at the centre, with X to the right and Y up. Pattern A uses the origin. Pattern B places the two points half the spacing to either side. Pattern C uses all combinations of half the horizontal and vertical spacing. The motherboard centres are **(−0.125, 0)** and **(+0.125, 0)**. Rotating a component rotates its entire pattern.

| Fastener | Head diameter | Head height | Target diameter | Identification |
| --- | ---: | ---: | ---: | --- |
| Screw | 20 mm | 10 mm | 50 mm | Teal cross |
| Bolt | 40 mm | 20 mm | 70 mm | Steel hexagon |

Steel channels and threaded seats stay on the frame. The component carries its mounting ears. Each visible fastener has its own progress. Empty seats cannot be collected or paid out independently.

Press **E** on any attached part to carry the remaining device as one piece. Press **R** to turn it 90° and **E** again to set it down. The arrow on the floor marks the front. Partly turned fasteners keep their progress and loose covers travel with the device until individually lifted off.

Removing the last fastener makes a part ready to take separately. Press **E** on that part to pick it up immediately or leave it there for later. A loose cover still protects the parts underneath until you lift it off. The frame stays locked until every panel and module has come off.

Keep the original model at **1:1 scale** through release, carrying and placement. Individual parts can rotate to rest on their broad face. Whole devices stay upright. The drop area must fit the load. First Block saves remember which parts are loose at their mounts.

### Reserved sizes for future devices

These dimensions guide later designs. Older devices retain their individual recipes. Their rack components are fitted to whole units when the device is built.

| Component | Body size in metres | Fasteners | Spacing in metres |
| --- | --- | --- | --- |
| Power supply | 0.20 × 0.20 × 0.15 | 2 screws | 0.15 |
| Storage drive | 0.15 × 0.15 × 0.05 | 2 screws | 0.10 |
| Alternator | 0.50 × 0.60 × 0.50 | 4 bolts | 0.40 × 0.40 |
| Fan blades | 0.70 × 0.10 × 0.70 | 1 bolt | Centre |
| Radiator | 0.60 × 0.10 × 0.70 | 4 bolts | 0.50 × 0.60 |
| Engine | 1.00 × 0.80 × 0.80 | 4 bolts | 0.90 × 0.70 |
| Fuel tank | 0.80 × 0.50 × 0.40 | 4 bolts | 0.70 × 0.30 |

## Building another device

1. Start with the [washer](../data/objects/washing_machine.tres) or [microwave](../data/objects/microwave.tres). Define the footprint and sketch the steel frame and service openings first.
2. Select the individually reusable modules from the [component library](COMPONENT_LIBRARY.md); the [catalog](../data/objects/standard_components.tres) maps their stable IDs to resources. Enter `units` as a `Vector3i` in Godot's **width, height, depth** order. For example, the motherboard uses `Vector3i(6, 4, 1)`. The library converts to metres. The service face points along local +Z. Turning a part −90° around X moves that face to the top.
3. Give each placement a stable local key. For example, both appliances use `board` for their instance of `motherboard`. A cover comes before any part that requires its removal. Keep door hinges and panel screws on the accessible side. Lids set `edge_screws`, so nothing is screwed in from above.
4. Put the steel frame last in the removal order. The [appliance recipe](../scripts/salvage/appliance.gd) collects every preceding key into the frame lock and projects the module points onto the frame. The [module renderer](../scripts/salvage/device_module_art.gd) draws the shared parts and brackets. The [housing renderer](../scripts/salvage/appliance_art.gd) draws each appliance's exterior.
5. Check the preview after a quarter turn, aim at the actual fasteners from standing height, remove a cover, recover the module and inspect the empty mounts. Confirm the frame stays locked while anything remains attached.

**Save compatibility.** Fresh machines and untouched First Block appliances use these designs. Older First Block saves with fastener progress retain the [original recipe](../data/objects/legacy/) for each started appliance. This keeps loose loads, Workbench jobs and previous payouts associated with the right part IDs. My Plot saves the design and starts each salvage session fresh.
