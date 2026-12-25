# The family photo

**Status:** draft. Round 6 on the way to the [neighborhood](neighborhood.md). Needs the developer's yes on the choices below.

**Goal:** the player finds out who lived here, and has to decide what to do with them.

## Choices

| # | Choice | Default |
| --- | --- | --- |
| A | What happens to the photo | The player keeps, burns or leaves it |
| B | The game's reaction | None. No message, score or reward |
| C | Who is in it | The Marins: two parents and a girl in front of this house |

## What the player gets

1. One framed photo hangs at eye level on the wallpapered living room wall of a new Family house.
2. Up close it shows two adults and a girl of about 9 in front of the house when it was new. Low-poly, flat colors, faded,
   with simple faces.
3. **E** takes it off the wall in one piece. No fasteners.
4. The lining behind it can't be unscrewed until the photo is down.
5. A pale rectangle stays on the wallpaper where it hung, and stays on that panel when it is carried away.
6. **Keep:** the workshop has one empty hook by the bunk, near the two postcards. E hangs the photo there. E with empty
   hands takes it back.
7. **Burn:** the Wood burner takes it like other wood.
8. **Leave:** G sets it down anywhere. It stays where it was put.

## Rules

- The photo gives no scrap, isn't a crafting part, and the Shredder and Rubble bin refuse it.
- It exists once. It is on the wall, in hand, on the ground, on the hook or burned, and never in two places.
- Nothing in the interface explains the family. The name shown when aiming is only "Family photo".
- My Plot resets salvage each session, so the photo is back on the wall after a reload. Keeping it for good needs the saved
  street, which is a later round.

## Notes for the code

- Draw it from `Geo` shapes, like the postcards in `cabin.gd`. No image files.
- `freestanding` parts come off with E, `requires` handles the lining, and `material = "wood"` handles the burner.
- The hook is a new place a part can be. Extend `ScrapLine` ownership instead of tracking it separately.

## Not in this round

Height marks, calendar, shoe, plates, Sol notice, more photos, other families, sound.

## Done when

- [ ] A new check covers taking it down, the blocked lining, hanging and taking back, burning, and refusal at the Shredder.
- [ ] Every suite in `verify.ps1` passes.
- [ ] Screenshots show the photo from the doorway and up close, the pale rectangle, and the photo in the workshop.

**Playtest:** strip the house without being told about the photo. What did you do with it, and did you hesitate?
