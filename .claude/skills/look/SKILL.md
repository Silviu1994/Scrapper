---
name: look
description: Take screenshots of Scrap Town and look at them. Use after any visual change, or when the developer asks how something looks.
argument-hint: "[house, appliances, furniture, workshop, vehicles, street or a description]"
---

Show: $ARGUMENTS

Run Godot with a window, not `--headless`. Find the executable the same way `tests/verify.ps1` does, then from the
project root:

    & $engine --path . --script res://tests/house_render.gd

| To see | Script | Option |
| --- | --- | --- |
| House, bathroom, waste stations | `house_render.gd` | |
| Workshop | `render.gd` | `-- --sol-workshop-only` |
| Appliances | `render.gd` | `-- --sol-only` |
| Desk, locker, shelving, toolbox | `render.gd` | `-- --furniture-only` |
| Vehicles | `render.gd` | `-- --vehicles-only` |
| Signs, lamps, gate | `render.gd` | `-- --street-only` |

The images are saved under `%APPDATA%\Godot\app_userdata\Scrap Town - The First Block\`. Both scripts print each path.
Open the images and check scale, gaps, floating or overlapping parts, readable fasteners, and whether the mood fits
`docs/DIRECTION.md`. If no view covers the change, add a camera to the closest script.

Tell the developer what you saw, including what looks wrong. A screenshot can't show how it feels to play.
