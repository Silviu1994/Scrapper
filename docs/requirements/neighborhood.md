# Goal: a neighborhood

**Status:** map agreed, and the street is already standing when the game starts. Nothing is built yet.

A small street of family homes that the player empties, house by house, while the workshop fills with what they kept.

Everything built from now on should make the **second and third house cheap**. If a piece only works in one house, rethink it.

## The street

On My Plot, at its present size (63 × 45 m). The map is as the plot editor shows it; each character is one 3 m cell.

```
.....|..........|....
.....|.FFFFFFFFF|....
.....|.FFFFFFFFF|....
.AAAA|.FFFFFFFFF|BBBB
.AAAA|....=.....|BBBB
.....|....=.....|....
.....|....=.....|....
=====================
..........|..........
...CCCC...|...DDDD...
...CCCC...|...DDDD...
..........|..........
..........|..........
..........|..........
..........|..........

A-D  Family house, 12 × 6 m     F  workshop and ramp (kept clear)
=    road plate                 |  fence                 .  ground
```

| Item | Cell of its top-left corner (column, row, from 0) |
| --- | --- |
| Houses A, B, C, D | 1,3 · 17,3 · 3,9 · 14,9 |
| Road | Row 7, all 21 columns |
| Drive to the workshop | Column 10, rows 4 to 6 |

Every front door faces the road.

## Rounds

One round is one change to play. Each waits for the developer's yes.

### 1. The street

- With no saved layout, the game starts with the four houses, the road and the drive.
- They are ordinary layout items: the plot editor can move and remove them.
- A layout saved before this round is set aside as a backup, without overwriting an earlier backup. New layout version,
  no migration.
- `CLAUDE.md` no longer says that the plot starts empty.

**Done when:** a check covers a first start, moving a house, saving and reloading, and setting an old layout aside.
Screenshots from the start point and from the road have been looked at. Draw calls and frame rate are reported.

**Playtest:** are the houses well spaced? Does the drive meet the ramp sensibly? Does it feel like a street?

### 2. Grass

- Dry, yellowed patches around the houses. None on the road, the drive or inside a house.
- Scenery: nothing to take apart, and it does not block walking or dropping loads.

**Playtest:** does it look abandoned rather than tended?

### 3. Fences

- Low (about 1 m), along the middle of the `|` cells.
- Scenery and solid. Every house can still be reached from the road.
- They stay where they are if a house is moved in the editor.

**Playtest:** does each house feel like it has its own yard? Do the fences get in the way of hauling?

### 4. Different houses

A second plan and family, made only from data. Write the details after rounds 1 to 3 have been played.

## What a house is made of

A house is data, not code. Changing the data gives a different home from the same kit:

- **Plan:** frame size, inner walls, doorways, windows
- **Finish:** wall, floor and ceiling look per room
- **Furniture:** which pieces, where, and in which color
- **Family:** photos and personal things

## Keep in mind

- All four houses start identical: lined, with no furniture. Stripping one is 102 loads and 272 fasteners, so the
  street is 408 loads.
- Salvage resets each session, so the street cannot be emptied over several sittings until progress is saved.
- Fences that can be taken apart, and saved progress, are not in these rounds.

## Keep it fast

- Measure the draw calls and frame rate of the street every round, on the developer's PC, and write them in `docs/ROUNDS.md`.
- Hide what is inside a closed house.
- Reuse meshes and materials through `Geo`. A second identical chair should cost almost nothing.
- Agree on a limit with the developer after round 1, when there is a real number to judge.

## Keep it pleasant

- A house takes one relaxed session to empty, not a week. Count loads and fasteners every round and report both.
- Every house can be entered and started from more than one place.
