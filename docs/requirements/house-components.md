# Components the Family house is missing

The [Family house](round-2-family-house.md) is made only of existing components. Where one is missing, it gets a
requirement here and is agreed and built before the house uses it.

**Step 1 needs nothing new:** beams, posts, steel sheets, window panels, the 2 m door and roof plates all exist.

Sizes are starting points, width × height × depth in metres. Steel yields are not set: agree them before building.

| Requirement | Used in | Status |
| --- | --- | --- |
| R1 Wall lining | Step 2 | Waiting for yes |
| R2 Inner wall | Step 3 | Waiting for yes |
| R3 Inner door | Step 3 | Waiting for yes |
| R4 Toilet | Step 4 | Waiting for yes |
| R5 Bathroom sink and pipes | Step 4 | Waiting for yes |
| R6 Shower | Step 4 | Waiting for yes |

## HD1 House surface dirt

HD1 | Kept | Codex / Terra | master | Family house 220/220, street 133/133, affected pieces 258/258, preview 9/9 | Stronger, smoother finish verified

Show distinct, irregular grime at wall bases and corners, broad dusty patches on floors
and weather stains along roof seams. Keep soft edges and fade fine grain at a distance.
Dirt follows removed walls and roof sheets.
Keep gameplay unchanged.

## R1: wall lining

- 2 or 1 × 2.86 × 0.07, plus a 1 m one with a 0.7 × 0.9 window hole matching the window panel.
- Built from the `wood_board` library component. One load, burns in the Burner.
- Two screws at chest height, from the room side (choice A in the house plan).
- From the room, the lining and wool cover the sheet's nuts. From the yard, the siding covers its bolt heads.
- **Done when:** both kinds cover a sheet with no steel showing below the top beam, and come off and burn.

## R2: inner wall

- 2 or 1 × 2.86 × 0.24.
- Loads, in order: lining on one side (R1), lining on the other (R1), steel studs.
- The studs are the new part: a Sol steel frame, two bolts, goes to the Recycler.
- Stands on its own, and covers the floor beam under it.
- **Done when:** it can be stripped from either side and nothing is left floating.

## R3: inner door

- 1 × 2.86 × 0.24 doorway with a leaf about 0.9 × 2.1.
- Loads, in order: wood door, wood surround, steel frame.
- Opens and closes with E. Close the door and undo one bolt on each of its three hinges to lift it off.
- **Done when:** the player walks through it, and a blocked swing says so.

## R4: toilet

- 0.4 × 0.8 × 0.7.
- Loads, in order: ceramic tank lid lifted by hand, ceramic bowl after two bolts at the floor.
- Ceramic goes to the Burner. The water pipe (R5) comes off before the bowl.

## R5: bathroom sink and pipes

- Sink 0.6 × 0.85 × 0.45: steel tap, ceramic basin, steel stand.
- Pipes: one steel run along the rear wall that serves sink, toilet and shower. Each fixture blocks its own
  connection, and the pipes block the lining behind them.

## R6: shower

- 1 × 2.1 × 1, as listed in [home components](home-components.md).
- Loads, in order: glass screen, steel head and pipe, ceramic tray.
- Glass goes to the Burner and is a new material.
- Check that toilet, sink and shower leave room to stand in a room under 2 × 2 m. If not, leave the shower out.
