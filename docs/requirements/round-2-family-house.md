# The empty Family house

**Status:** rewritten as small steps. Each step waits for the developer's yes before it is built. Part of the
[neighborhood](neighborhood.md).

**Goal:** walk through an empty home and feel that a family of three could live here.

## Steps

One step is one round. Play each before agreeing on the next.

The house is made only of existing components. A missing one gets a requirement in
[house components](house-components.md) and is built before the house uses it.

| Step | What you get | Needs your yes on |
| --- | --- | --- |
| 1 | The empty shell: roof, front door, windows | Built |
| 2 | Wood lining inside the outer walls | Built. The layout version did not need to change |
| 3 | Inner walls and doors, so there are rooms | A new system, and C |
| 4 | Bathroom | What goes in it |

| # | Choice | Default |
| --- | --- | --- |
| A | How lining comes off | Two screws per panel at chest height |
| B | Changing a lined wall with F | Not possible for now |
| C | Wallpaper | One wall in the living room. The rest is wood |

## Floor plan

12 × 6 m, two frame cells side by side. Measured from the rear left corner, X to the right and Y to the front.
The front is the side with the entrance. Sizes are frame sizes: lining and inner walls make the rooms a bit smaller.

| Room | X | Y |
| --- | --- | --- |
| Kitchen, open to the living room | 0 to 6 | 0 to 2.5 |
| Living room | 0 to 6 | 2.5 to 6 |
| Bathroom | 6 to 8 | 0 to 2 |
| Hall | 6 to 8 | 2 to 6 |
| Parents' bedroom | 8 to 12 | 0 to 3 |
| Girl's bedroom | 8 to 12 | 3 to 6 |

## Step 1: the shell

- **Family house** in the Buildings menu of My Plot. It places a 2 × 1 steel frame with everything already fitted.
- Front door: the 2 m door, X 2 to 4 on the front.
- Windows, the existing 1 m window panel: kitchen X 2 to 3 on the rear, living room Y 4 to 5 on the left,
  parents Y 1 to 2 and girl Y 4 to 5 on the right.
- All other walls are steel sheets, with all 24 roof plates on.
- It is an ordinary frame: F still changes it, and it saves like one. No new layout version.
- 81 loads and 230 fasteners to strip.

**Done when:** a check covers placing, the door, full teardown, saving and reloading. Screenshots inside and out have
been looked at.

**Playtest:** is 12 × 6 m the right size? Is stripping it one relaxed session?

## Step 2: lining

- Wood panels 1 or 2 m wide inside every outer wall, and one with a window hole. They burn in the Burner.
- Lining reaches the underside of the top beams (about 2.86 m), so no steel strip shows above it.
- Lining stands clear of the posts, so each outer wall takes about 20 cm off the room.
- The lining comes off before the steel behind it. Aiming at a covered part names what to remove first. The sheet
  bolts are outside, so this is a rule in the game, not something in the way.
- The layout has to remember that a house is lined: new version, old layout set aside, no migration.

**Playtest:** does it feel like a home rather than a warehouse? Fun or too long with the extra layer?

## Step 3: inner walls

Inner walls and 1 m doors are new: a frame only takes fittings on its outer edges today.

| Wall | Runs | Doorway |
| --- | --- | --- |
| Living room to hall | X 6, Y 0 to 6 | Y 4 to 5, open, without a door |
| Bathroom to hall | Y 2, X 6 to 8 | X 6 to 7 |
| Hall to bedrooms | X 8, Y 0 to 6 | Y 2 to 3 (parents), Y 4 to 5 (girl) |
| Between bedrooms | Y 3, X 8 to 12 | None |

- Walls are data, so a second house with other rooms needs no new code.
- Walls are 24 cm thick, to cover the beam at X 6 and its cut marks. That beam waits until the wall is gone.
- Walls reach as high as the lining. They stand on their own: removing one never leaves another floating.
- Panels meet cleanly in corners: no overlap, no flicker, no gap wider than 1 cm.
- Inner doors open and close with E. Each needs a clear swing in the hall.

**Playtest:** name each room without being told. Is any too small or too dark? The hall and bathroom have no window,
and lamps come later.

## Step 4: bathroom

The old sink, toilet and pipes were removed. Agree what goes in first. See [home components](home-components.md).
The room is under 2 × 2 m once lined.

## For every step

- Every suite in `verify.ps1` passes, and screenshots have been looked at.
- Report loads, fasteners, draw calls, and frame rate on the developer's PC.

## Not in these steps

Floor, ceiling, glass, lamps, furniture, photo, saved progress.
