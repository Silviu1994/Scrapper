# Round 2: the empty Family house

**Status:** waiting for the developer's yes on the choices below. Part of the [neighborhood](neighborhood.md).

**Goal:** walk through an empty home and feel that a family of three could live here.

## Choices

| # | Choice | Default |
| --- | --- | --- |
| A | How lining comes off | Two screws per panel at chest height |
| B | Changing a lined wall with F | Not in this round |
| C | Wallpaper | One wall in the living room. The rest is wood |

## Floor plan

12 × 6 m, two frame cells side by side. Measured from the rear left corner, X to the right and Y to the front.
The front is the side with the entrance.

| Room | X | Y |
| --- | --- | --- |
| Kitchen, open to the living room | 0 to 6 | 0 to 2.5 |
| Living room | 0 to 6 | 2.5 to 6 |
| Bathroom | 6 to 8 | 0 to 2 |
| Hall | 6 to 8 | 2 to 6 |
| Parents' bedroom | 8 to 12 | 0 to 3 |
| Girl's bedroom | 8 to 12 | 3 to 6 |

Inner walls and their 1 m doorways:

| Wall | Runs | Doorway |
| --- | --- | --- |
| Living room to hall | X 6, Y 0 to 6 | Y 4 to 5, open, without a door |
| Bathroom to hall | Y 2, X 6 to 8 | X 6 to 7 |
| Hall to bedrooms | X 8, Y 0 to 6 | Y 2 to 3 (parents), Y 4 to 5 (girl) |
| Between bedrooms | Y 3, X 8 to 12 | None |

The entrance is the existing 2 m door, X 2 to 4 on the front. Window openings, 1 m each: kitchen X 2 to 3 on the rear, living room Y 4 to 5
on the left, parents Y 1 to 2 and girl Y 4 to 5 on the right.

## What the player gets

1. **Family house** in the Buildings menu of My Plot, next to the Small house, which stays unchanged.
2. Every room is enclosed and lined on all sides. Steel shows only on the ceiling.
3. Inner doors open and close with E, like the front door. The living room opens straight into the hall.
4. The player can walk into every room, turn around in it and carry a wardrobe-sized load out through the front door.
5. Lining comes off before the steel behind it, on outer and inner walls. Aiming at a covered part names what to remove first.
6. The bathroom has the existing sink, toilet and pipes on the rear wall. No other furniture.
7. Everything can be dismantled down to bare ground, and wood burns in the Wood burner.

## Rules

- Inner walls stand on their own. Removing one never leaves another floating.
- Panels meet cleanly in every corner: no overlap, no flicker, no gap wider than 1 cm.
- The plan is data. A second house with other rooms must be possible without new code.
- Every layout that loads today still loads. Bump the layout version and keep accepting 6 and 7.
- The roof and frame stay the normal ones, so the roof rests on the frame and never on inner walls.

## Notes for the code

- Frame: `BuildingBlueprint` with width 2 and depth 1. The house: follow `small_house`, `_house_fittings()` and the bathroom in `PlotLayout`.
- `house_bathroom.tres` is placed for a 6 m house. Its position must follow the plan, not be copied by hand.
- The frame already has a post pair and a beam where the two cells meet, at X 6. The living room wall runs along it.
  The beam is 24 cm wide, so the wall there has to be at least as thick to cover it. The ground beam's cut marks are
  under the wall, so the beam must wait until the wall is gone.
- `ModularObject.mount()` only allows a `panel` with two fasteners from the panel library. Decide on purpose how lining fits that rule.
- `toggle_door()` checks a swing path made for exterior doors. Inner doors are narrower and need a clear swing in the hall.

## Not in this round

Floor, ceiling, glass, lamps, furniture, photo, saved progress.

## Done when

- [ ] A new check covers every room being reachable on foot, door use, removal order, full teardown, burning, and saving and reloading.
- [ ] A version 7 layout with a Small house loads unchanged.
- [ ] Every suite in `verify.ps1` passes.
- [ ] Screenshots of every room and the outside have been looked at.
- [ ] Reported: number of loads, number of fasteners, draw calls, frame rate on the developer's PC, and whether rooms are bright enough
      with the doors closed.

**Playtest:** walk in and name each room without being told. Is any of them too small or too dark? Then strip one bedroom. Fun or too long?
