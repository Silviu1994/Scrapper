# Generic component library

This is the design reference for reusable salvage components. Appliances select components from this library instead of giving the same component a different identity for each machine. The [appliance catalog](APPLIANCE_CATALOG.md) shows which appliances yield them. Each component has an individual reusable resource in [data/objects/components](../data/objects/components/). This document combines implemented definitions with proposed appliance uses.

## Sol components

![Top row shows motherboard, motor, pump and drum. Bottom row shows heating element, transformer, magnetron and compressor.](appliances/sol_components.png)

Each tile shows a recovered part at its own scale. The metal rings around the empty bolt holes travel with the part. The support brackets stay on the appliance frame.

| Washer behind the front panel | Dishwasher behind the rear cover |
| --- | --- |
| ![Board, drum and pump](appliances/sol_bay_washer.png) | ![Heater, motor and pump](appliances/sol_bay_dishwasher.png) |
| **Microwave with lid and rear cover removed** | **Refrigerator behind the rear cover** |
| ![Transformer above the magnetron](appliances/sol_bay_microwave.png) | ![Compressor on its four mounts](appliances/sol_bay_refrigerator.png) |

## Size and recovery

The washer is a **1 × 1 × 1 appliance-unit cube**, with each side measuring 1 m. Component dimensions below use appliance units, in **width × depth × height**, before rotation. For mounting and shelving, the smaller component unit remains 5 cm (0.05 appliance units). Sizes are nominal bodies; hardware and clearances can extend beyond them.

**Intact** components are recovered whole, stored or used in crafting. Metal loads such as the drum go to the Recycler and have a scrap yield. Mounting brackets remain on the appliance frame.

## Component definitions

| Generic component | Role and planned uses | Size (appliance units) | Mounting | Recovery | Status |
| --- | --- | --- | --- | --- | --- |
| Motherboard | Controls in all nine appliances | 0.30 × 0.05 × 0.20 | 2 screws, 0.25 apart | Intact | Shared |
| Electric motor | Drives moving machinery; washer, dryer and dishwasher | 0.30 × 0.30 × 0.25 | 4 bolts, 0.20 × 0.15 spacing | Intact | Shared definition exists |
| Pump | Moves fluid; washer and dishwasher | 0.20 × 0.20 × 0.20 | 2 bolts, 0.15 apart | Intact | `generic_pump` shared by both machines |
| Heating element | Provides heat; washer, dryer, dishwasher, both ovens and water heater | 0.50 × 0.25 × 0.15 | 2 bolts, 0.40 apart | Intact | Shared by all six machines |
| Drum | Rotating drum; washer and dryer | 0.60 × 0.60 × 0.60 | 4 bolts, 0.50 × 0.50 spacing | 10 scrap | Shared definition exists; metal load |
| Transformer | Power conversion; microwave | 0.20 × 0.20 × 0.20 | 2 bolts, 0.15 apart | Intact | Shared definition exists |
| Gas burner | Fires the heat exchanger; heating boiler | 0.30 × 0.20 × 0.30 | 2 bolts, 0.20 apart | Intact | Heating boiler |
| Magnetron | Microwave generation; microwave | 0.15 × 0.20 × 0.15 | 2 bolts, 0.10 apart | Intact | Shared definition exists |
| Compressor | Refrigerator rear bay | 0.40 × 0.40 × 0.30 | 4 bolts, 0.30 × 0.20 spacing | Intact | Shared |
| Leg frame | Holds a table top; dining table | Set by each recipe | 4 screws from below, through corner tabs | 10 scrap | Shared by furniture |
| Wood top | Table top; dining table | Set by each recipe | None, free once the legs are off | Burner | Shared by furniture |
| Seat pad | Chair seat | Set by each recipe | 4 screws from the sides, through the frame rails | Burner (fabric) | Shared by furniture |
| Cushion | Mattresses, sofa cushions and the garden chair's slung cloth | Set by each recipe | None, lifts off by hand | Burner (fabric) | Shared by furniture |
| Wood board | Chair back, headboard, porch bench seat and back | Set by each recipe | Screws from behind through the back posts, or from below through tabs for the bench seat | Burner | Shared by furniture |
| Ceramic piece | The whole toilet, the sink basin and the shower tray | Set by each recipe | None, lifts off by hand | Burner (ceramic) | Shared by furniture |
| Tap | Sink tap | Set by each recipe | 2 bolts through its base plate | 5 scrap | Sink |
| Glass screen | Shower screen | Set by each recipe | None, lifts off by hand | Burner (glass) | Shower |
| Shower pipe | Shower head, riser and mixer | Set by each recipe | 2 bolts through its base plate | 5 scrap | Shower |
| Ground post | Upright steel post on a foot plate; washing line | Set by each recipe | 4 bolts down through the foot plate | 10 scrap | Washing line |
| Cabinet box | Wardrobe box, kitchen cabinets and TV cabinet | Set by each recipe | None, free once everything on it is off | 15 scrap, set by the recipe | Wardrobe, counters, TV cabinet |
| Steel shell | Grill lid and bowl | Set by each recipe | Bolts through a hinge leaf or through tabs | 5 scrap | Grill |
| Wire grate | Charcoal grate | Set by each recipe | None, lifts out by hand | 5 scrap | Grill |
| Tube frame | Holds a chair, bed, sofa, sink or bookshelf together | Set by each recipe | None, free once everything on it is off | 10 or 15 scrap, set by the recipe | Shared by furniture |
| Vise | Bolted through the top; workbench | Set by each recipe | 4 bolts down through its foot | 10 scrap | Workbench |
| Bench frame | Legs and rails under a plank top; workbench | Set by each recipe | 4 screws from below, through corner plates | 15 scrap | Workbench |
| Drawer unit | Two drawers hung at one end; workbench | Set by each recipe | 2 bolts through the end rail | 10 scrap | Workbench |
| Hook panel | Pegboard with bare hooks on two uprights; workbench | Set by each recipe | 4 bolts from behind | 15 scrap | Workbench |
| Steel shelf | Loose shelf of the workbench and tool cabinet | Set by each recipe | None, lifts out by hand | Set by the recipe | Workbench, tool cabinet |
| Tool drawer | Steel drawer; tool cabinet | Set by each recipe | None, lifts out by hand | 5 scrap | Tool cabinet |

The workbench and tool cabinet say where a generated place may stand them, in the `stands` metadata of their recipes: back against a wall, with `front_free` metres clear in front. Neither may stand before a door or in the way of a lift.

Spacing is in appliance units between fastener centres on the service face. See the [device standard](DEVICE_STANDARD.md#mounting-points) for mounting patterns and hardware. Dimensions, mounting and recovery should remain consistent when a component is reused; the appliance determines where it sits and which cover protects it.

## Appliance selections

All nine appliances below are playable. The dryer uses a heating element and has no pump.

| Appliance | Intact components | Other shared components |
| --- | --- | --- |
| Washing machine | Motherboard, electric motor, pump, heating element | Drum: 10 scrap |
| Dryer | Motherboard, electric motor, heating element | Drum: 10 scrap |
| Dishwasher | Motherboard, electric motor, pump, heating element | — |
| Electric oven | Motherboard, heating element | — |
| Countertop oven | Motherboard, heating element | — |
| Microwave | Motherboard, transformer, magnetron | — |
| Refrigerator | Motherboard, compressor | — |
| Television | Motherboard | — |
| Water heater | Motherboard, heating element | — |

See the [washer, dryer and dishwasher service routes](DEVICE_STANDARD.md#washer-pump-and-heater) and [microwave and refrigerator redesign](APPLIANCE_REDESIGN.md) for access and teardown. Panels, doors, frames and liners are appliance loads rather than generic components in this table; their yields are recorded in the [appliance catalog](APPLIANCE_CATALOG.md).

## Adding or changing a component

1. Set `recovery` on the component resource. Use `"intact"` for storage and crafting or `"scrap"` for a metal load. A metal load's payout follows from its size. The historical `scrap` field is an ingot weight grade. The recovery field controls Recycler access even when the module and mount have new IDs.
2. Register the resource in `standard_components.tres`. Choose a stable module ID and supply its visual in `device_module_art.gd`. Enter dimensions in 5 cm units in Godot X, Y, Z order (width, height, depth). The shared compressor has its own cylindrical housing with four connected bolt sleeves.
3. For each appliance, document its location, access cover, removal path and any dimensions or clearance that need validation.
4. Keep component and part IDs stable. Plan how existing saves, stored components and crafting recipes map to any replacement before implementing it; never duplicate recovered parts or payouts.

The [component catalog](../data/objects/standard_components.tres) maps stable IDs to the individual resources in `data/objects/components/`. When creating an appliance, add an assembly entry with a unique local `key`, the desired `module` ID, its `center`, optional `rotation` and its `requires` access covers. For example:

```gdscript
{"key": "pump", "module": "generic_pump", "center": Vector3(-0.2, 0.16, 0.25), "requires": ["front"]}
```

The appliance expands the component resource into its dimensions, fasteners, recovery and shared visual; do not copy those definitions into the appliance. Use `generic_pump` for new generic pumps and `compressor` for the reusable compressor. The washer and dishwasher reference `generic_pump` under the local key `pump`. Older machines already in progress retain their original parts, including the dryer’s `heat_pump`.
