# Reusable appliance panels

The [panel catalog](../data/objects/standard_panels.tres) supplies seven definitions. The washer, dryer, dishwasher and electric oven share `washer_top`. The electric oven also uses `full_sheet` for the rear and sides. The countertop oven uses `small_sheet` for its flat top, rear and sides and `control_strip` for its controls. The washer and dryer also share `washer_front`. The microwave uses `small_sheet` and `microwave_front`. The refrigerator uses `full_sheet`, `tall_sheet` and the two-screw `control_strip`. Every appliance lid sets `edge_screws`: its screws go through the front and back rim into tabs on the frame, so the top stays clean.

![A resized solid top, an offset rectangular cutout and the generic compressor with four connected mounts.](appliances/library_review.png)

*Godot preview of two test panels and the [shared compressor](COMPONENT_LIBRARY.md). The rectangular panel illustrates a new recipe option.*

## Adding a panel

Select a catalog ID with `panel`, give it a stable local `key` and set its center in metres. Include rotation and access prerequisites where needed. For example, the washer front requires the door to come off first.

```gdscript
{"key": "front", "panel": "washer_front", "center": Vector3(0, 0.4, 0.426), "requires": ["door"]}
```

Each entry gets its own copy. Override `size` in local width, height and thickness order. The shared top finishes scale with the panel. Keep fasteners clear of the opening. Use one opening per panel.

- **Round opening.** Use the front definition with a `porthole` dictionary. Specify the inner radius, outer lip radius and vertical center offset in metres. Keep the lip inside the panel.
- **Rectangular opening.** Start from a solid definition. Set `opening` to a width and height in metres. Use `opening_x` to move it horizontally from center. Positive `opening_y` moves it up from the local center. Leave material on all four sides. The same four strips form the visible metal and collision shapes. Use `paint` to override the default steel finish.

```gdscript
{"key": "service", "panel": "washer_top", "center": Vector3(0, 0.5, 0.45),
 "size": Vector3(1, 1, 0.04), "opening": Vector2(0.8, 0.7), "opening_y": 0.05}
```

For a new shared definition, add a resource under `data/objects/panels/` and register its stable ID in the catalog. Check the preview, mounted panel and loose panel after removal.

## Panel recovery

Each started 0.5 m² of one face gives 5 scrap. Subtract the opening before rounding. The calculation allows for floating-point noise at exact half-metre area boundaries. An assembly entry can override the result with `scrap_yield`.

| Panel | Material area | Scrap |
| --- | ---: | ---: |
| Shared top | 0.98 m² | 10 |
| Washer or dryer front | About 0.48 m² | 5 |
| Rectangular example above | 0.44 m² | 5 |
| Solid 0.8 × 0.625 m panel | 0.50 m² | 5 |
| Solid 1 × 0.501 m panel | 0.501 m² | 10 |

The microwave front uses `opening_x = -0.15` to shift its opening left and leave space for controls. Both offsets default to zero. Inline panels keep their existing rates. See the [appliance catalog](APPLIANCE_CATALOG.md#size-based-panel-yields) for details.
