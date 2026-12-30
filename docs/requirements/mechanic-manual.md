# Scrapper Manual

**mechanic-manual | Accepted | Codex / Terra | master** — Pagination passed 186 headless and 82 windowed checks.

Each spread counts as one page. Next and Previous move through the overview, steps and individual parts.
The index shows the opening page of each item, even when filtered. Searching for a part can open its illustration directly.

**mechanic-manual | Implemented and verified | Codex / Terra | e2ad3cf**

The manual passed 120 headless checks and 70 windowed checks before integration.

Press **M** during play to take out your bound Scrapper Manual. Aim at an appliance or piece of
furniture first to open its illustrated spread. Use **M** or **Esc** to put the book away and resume play.

## What each entry shows

- **Overview** shows the intact model and its in-game name. **Other side** switches between front and rear.
- **Steps** shows the mounted part at each stage, highlights its fasteners and names the tool and approach.
  Rim screws have views of both edges. Pieces worked from underneath are shown turned over.
- **Parts** shows each load by itself, the quantity, the removal step and its destination. Search by
  appliance, furniture or part name from **Index**. Search covers both the **Appliances** and
  **Furniture** sections. Select a match by part name to go directly to its illustration.

The index covers the floor-device catalog except the car, plus the indoor air conditioner and wall
cupboard. The three home battery sizes have separate entries. The illustrations use clean copies of
the equipment, with the same parts and fasteners you see in the yard. Browsing leaves the equipment
and save untouched.

## How to check it

Run `tests/testing_mode.gd -- --pieces mechanic_manual` in Godot. It checks catalog coverage, removal
order, part search, the pause and resume keys, and isolation from the live game. With a window it also
captures the washer overview, a rim screw step, an isolated motherboard and work from under the low table.
