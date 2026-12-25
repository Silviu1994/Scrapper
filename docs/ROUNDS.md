# Rounds

Each round is one small change the developer can try in 5 to 10 minutes. Keep this page short. When a round
is kept, move it to Done as one line.

## Done

- **Round 1: cleanup and wall shadows.** Removed the old buildings, appliance versions, backpack and refinery,
  save migration and the m12 to m30 tests. Wall sheets now cast shadows, so rooms are enclosed and darker.
- **Round 2: an empty plot.** Removed First Block, its saves, vehicles, street objects, old furniture and equipment, and
  the Small house with its bathroom. The plot starts empty. Steel frames, roads, shelves and the seven Sol
  appliances remain, all on the component library.
- **Round 3: a dining table, turned over.** The first home piece: steel legs for the Shredder, a wood top for the Wood burner.
  Its screws are underneath, so the player turns it over with T while carrying it. Whole objects and loose parts can
  be set on any flat top, and nothing comes off an object that carries a load. New `appliance` skill for how things
  are really built.
- **Round 4: clean lids.** Every appliance lid is held by two screws in its front rim and two in its back rim, going into
  steel tabs on the frame. Nothing is screwed in from above.
- **Round 5: a service bench.** A fixed steel bench near the ramp, 0.6 m high, with room to walk all the way around. Set
  objects and loose parts on it to take them apart at a good height.
- **Round 5: the empty Family house.** Buildings menu: a 12 x 6 m steel shell with roof, front door and four windows,
  81 loads. Built from existing parts only; missing ones are in [house components](requirements/house-components.md).
- **Round 6: a chair and a bed.** The chair has a seat screwed through the side rails of an open steel frame and a wood
  back screwed from behind. The single bed has bedding and a mattress that lift off and a screwed headboard. Fabric is
  a new material that burns like wood.
- **Two machines instead of four.** One Burner for wood, fabric and ceramic. One Recycler that shreds and smelts, so scrap is no longer carried up the ramp.
- **Round 7: a sofa and a low table.** Sofa cushions lift off in two loads and leave a steel frame. The low table is
  turned over like the dining table, and things can be set on it.
- **Wood lining.** The Family house's outer walls are lined with 21 wood panels, two screws each, that come off before the steel behind them.
- **Pipes, round 1: see them.** Water and drain pipes behind the lining, made from the washer and dishwasher standing
  against it. They can't be taken yet.
- **Toilet and sink.** The toilet is one ceramic piece. The sink gives a steel tap, a ceramic basin and a steel stand.
- **A television.** A deep set with a screen: four screws open the back, the motherboard comes out whole, then the case.
- **The street.** A first visit finds a road and a furnished 18 x 12 m Family house with a living room, kitchen,
  bathroom and two bedrooms.
- **A fitted kitchen.** Base cupboards, drawers, sink unit, tall cupboard and four wall cupboards, which hold the wall
  behind them until they are down.
- **Grass.** Dry patches grow around the houses: scenery, with nothing to take or bump into.
- **A room library.** The Family house is put together from four rooms: living room, kitchen, bathroom and two
  bedrooms. Placing rooms in the F6 editor is not built.
- **Fences.** Low picket fences mark the yards. They are solid scenery and can't be taken apart.

## Next

**Goal: a neighborhood.** [Map and rounds](requirements/neighborhood.md)

- **The shower** in the bathroom, once it is committed. [Requirements](requirements/family-house-rooms.md)
- **Pipes, round 2: take them** (agreed). [Requirements](requirements/pipes.md)
- **Finish and furnish it.** [Home components](requirements/home-components.md)
- **The family photo.** [Requirements](requirements/round-3-family-photo.md)

Build only what a requirements file asks for. If its status is still waiting or draft, get a yes on its choices first.

## Later, in no fixed order

- More of the Marins: height marks, calendar, shoe, plates, Sol notice
- Comfort items to craft for the workshop, which also gives iron a purpose
- **Parked idea: wood and fabric build comfort.** Iron and components make the workshop stronger. Planks and cloth make
  it feel like home: a shelf, a curtain, a better chair, a blanket for the bunk. The player could still burn wood.
  Start small, with planks and two or three comfort items. Until the developer picks this up, wood is only burned
- Rewrite README and DEVELOPMENT.md to match the game

## Open questions for the developer

- "Wreck salvage I" costs 20 iron, a motor and a motherboard, and does nothing now that there are no wrecks. Remove it or
  give it a new job? The same goes for tool 3, the powered cutter: only its plasma mode (5) has something to cut.
- Only the table top gives wood, and nothing gives ceramic.
- Which part is the most fun: taking things apart, hauling, or building up the workshop?
- Should ceramic and glass ever give something back? (Wood and fabric: see the parked idea.)
- Do shadows cost too much? One house view went from 259 to 303 draw calls. Frame rate is unmeasured.
