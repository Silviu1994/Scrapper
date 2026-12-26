---
name: look
description: Take screenshots of Scrap Town and look at them. Use after any visual change, or when the developer asks how something looks.
argument-hint: "[plot, appliances, components, workshop or a description]"
---

Show: $ARGUMENTS

Run Godot with a window, not `--headless`. Find the executable the same way `tests/verify.ps1` does, then from the
project root:

    & $engine --path . --script res://tests/render.gd -- --plot-only

| To see | Option |
| --- | --- |
| Empty plot, editor, pause menu, waste stations | `--plot-only` |
| Workshop | `--sol-workshop-only` |
| Appliances | `--sol-only` |
| Appliance lids, front, back and opened | `--board-mounts-only` |
| Dining table, standing and turned over | `--furniture-only` |
| Garden table, whole, turned over and legs off | `--garden-table-only` |
| Television, front, back and opened | `--television-only` |
| Water heater, whole, opened and bare | `--water-heater-only` |
| Heating boiler, whole, opened and bare | `--boiler-only` |
| Air conditioner, whole, opened and bare | `--air-conditioner-only` |
| Chest freezer, front, back, opened and bare | `--chest-freezer-only` |
| Service bench in the yard | `--bench-only` |
| Family house, editor, outside and inside | `--house-only` |
| Objects on top of other objects | `--stacking-only` |
| Library components and open appliances | `--components-only` |
| Recycler: loading, furnace and ingots | `--recycler-only` |
| Wall sheet in the Recycler | `--shredder-only` |

The images are saved under `%APPDATA%\Godot\app_userdata\Scrap Town - The First Block\`. The script prints each path.
Open the images and check scale, gaps, floating or overlapping parts, readable fasteners, and whether the mood fits
`docs/DIRECTION.md`. If no view covers the change, add a camera to the closest script.

Tell the developer what you saw, including what looks wrong. A screenshot can't show how it feels to play.
