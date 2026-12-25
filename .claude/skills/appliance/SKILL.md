---
name: appliance
description: Work out how a Scrap Town appliance or piece of furniture is really built before making or changing it, so its parts, fasteners and teardown make sense. Use whenever adding, redesigning or fixing an object the player takes apart.
argument-hint: "[object to design or fix]"
---

Object: $ARGUMENTS

The player should think "of course it comes apart like that". Work this out before writing a recipe.

## 1. Look at the real thing

Answer these in a few lines, and show them to the developer before building a new object:

- **What holds it up?** That is the frame. What hangs on it, and what only rests on it?
- **What do people touch, see or use?** Those faces stay clean.
- **How did the factory put it together, and which way up?** Taking it apart is that order backwards.
- **Where would a repair person start?** That is the first cover.

## 2. Put fasteners where a factory would

- **Never on a face people use.** No screw heads on a table top, seat, shelf, worktop or the middle of a door.
- **Every fastener holds two real parts together.** Name both: through the steel tab, into the wood. If you had to
  invent a block for it to bite into, it is in the wrong place.
- Tables, chairs, beds and desks are screwed together **from below**, up through the frame into the top or seat.
- Machines are closed with screws at the back, the sides, along a rim or under an edge, and hinge bolts at the door.
- When the part comes off, the other part shows the empty hole.
- Enough to really hold it: each hinge, each corner of a top or large panel. Within that, as few as possible.
- Screws hold wood, thin sheets and boards. Bolts hold hinges, motors and other heavy parts. Fabric, glass and ceramic
  lift off by hand once free.

## 3. Give the player a way to reach it

**Leave the screw where it really goes, then make it reachable.** Never move it to a wrong place because that is easier
to aim at. The player already has these ways:

- Walk around the object, or carry it out with E and turn it with R.
- Turn furniture over with T while carrying it.
- Set it on the service bench in the yard (0.6 m high, open on all sides), or on any flat top.

If none of them is enough, propose a new way to the developer. Then check:

- Eyes are about 1.6 m up and reach is 3 m. Rails and overhangs must not hide a head, on the ground or on the service bench.
- Add a new object to `tests/bench.gd`, which takes everything apart on the bench while standing.
- When something can't be undone yet, the card says what to do: "Turn it over first".

## 4. Decide the parts

- **Order follows gravity and how it is held.** An appliance frame comes off last. A table lies on its top, so its legs come
  off first and the top last. Nothing may be left floating.
- A cover blocks what is behind it, through `requires`. A part never passes through another on its way out.
- Reuse the component and panel libraries first. A new shared part goes in the library, not in one recipe.
- Appliances are puzzles with a few ways in. Furniture is 2 to 4 loads.
- Each part has one destination: rack or Workbench, Shredder, Wood burner or Rubble bin. No part is paid for twice.
- Scrap follows the existing rates: panels by area, 10 or 15 for a frame. Ask before inventing others.

Sizes, hardware and mounting patterns are in `docs/DEVICE_STANDARD.md`, shared parts in `docs/COMPONENT_LIBRARY.md`.

## 5. Build it

- Recipe in `data/objects/*.tres` with the `appliance.gd` script. Covers come before what they protect. The last entry is locked by all the others.
- Register it in `device_catalog.gd`. Furniture also goes in `FURNITURE`.
- A part's fasteners sit on its local +Z face. Use `rotation` to point that face where the screws are, `seat_depth` to sink
  them behind it (table legs), and `edge_screws` for a lid: two screws in its front rim, two in its back rim. The frame gets the steel tabs they go
  into, but its posts must reach the underside of the lid.
- Set `undone_from_below` on the recipe when the object has to be turned over first.

## 6. Check it

- Add checks: every fastener can be reached standing, the last part stays locked until the end, each part goes to one place.
- Use the `look` skill. Look at it whole, half open, and as a bare frame. For every fastener ask: what is it screwed
  into, and would a factory put it there? If you can't answer, redesign it before showing it.
