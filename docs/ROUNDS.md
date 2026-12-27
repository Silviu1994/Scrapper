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
- **Shower.** A glass screen, a steel pipe and head, and a ceramic tray. Glass is a new material that the Burner takes.
- **Storage and kitchen.** A wardrobe, a kitchen counter, a sink counter and a bookshelf.
- **A television.** A deep set with a screen: four screws open the back, the motherboard comes out whole, then the case.
- **A water heater.** A tall tank in a two-piece jacket. A low cover hides the motherboard and heating element.
- **A chest freezer.** A long box with a lifting lid and a wire basket. The compressor and thermostat sit under the tub floor.
- **A ready-made kitchen.** A 6 × 6 m lined room in the editor, with 5 m of units on the back wall, a table and four chairs.
- **A TV cabinet.** A low steel box with two wood doors and a wood top. The television stands on it.
- **Bedroom furniture.** A double bed with two pillows and a middle leg, and a chest of drawers: the drawers lift out
  together, the wood top is screwed on, and the steel box comes last.
- **An armchair.** A seat cushion and a back cushion lift off and leave a small steel frame.
- **A desk and a bedside table.** The desk is turned over like the tables. The bedside table gives a drawer, a top screwed from the sides and a steel frame. The furniture menu has two columns.
- **An air conditioner outdoor unit.** A fan behind a round grille, a compressor behind a side cover and a coil across the back.
- **A heating boiler.** The control board is behind the control panel, the gas burner (a new shared part) behind the front
  door and the pump behind the back. The heat exchanger comes off last.
- **The street.** A first visit finds a road and a furnished 18 x 12 m Family house with a living room, kitchen,
  bathroom and two bedrooms.
- **A fitted kitchen.** Base cupboards, drawers, sink unit, tall cupboard and four wall cupboards, which hold the wall
  behind them until they are down.
- **Grass.** Dry patches grow around the houses: scenery, with nothing to take or bump into.
- **A room library.** The Family house is put together from four rooms: living room, kitchen, bathroom and two
  bedrooms. Placing rooms in the F6 editor is not built.
- **Fences.** Low picket fences mark the yards. They are solid scenery and can't be taken apart.
- **A warmer look.** Sandy yard, dusty road, a floor finish in every room, a red front door and cream inner doors. Softer
  light with contact shadows, on the Forward+ renderer. Floors are part of the ground and stay when the house is gone.
- **Outdoor furniture.** A washing line with laundry still on it, a porch bench, a garden table, a garden chair and a
  charcoal grill, all in the furniture menu. The starting street has the bench by the front door and the rest behind
  the house.
- **Wall screws.** The lining's screws are small flush wood screws, as easy to aim at as before. Beside a window they sit
  just under the trim.
- **Bolts, cut marks and aim glow.** Bolts are plain steel hexagons and cut marks are painted. A screw, bolt or mark
  lights up only while the matching tool is aimed at it.
- **Room decor.** The Family house has floor lamps, curtains, rugs and pictures. They come off by hand, go to the
  Wood burner and pay nothing. A rug can still be pulled from under furniture, and the editor ignores lamps.
- **The house looks like a house.** A roof edge, window trim, corner boards and a doorstep outside; a ceiling, boxed
  posts and unbroken floors inside, with only the cut marks showing where the ground beams are. The cliffs have no
  stripes and the paving no grey stains.
- **Radiators.** Five steel radiators under windows in the Family house, two bolts each, 15 steel. They hold the
  lining behind them. Windows with furniture against them have none.
- **Kitchen things.** A kettle, two pans and two stacks of plates stand on the counters and the dining table. Steel is
  shredded, plates go to the Burner, and what they stand on stays until they are taken off.
- **A coat rack.** Three coats hang by the Family house's front door. They lift off, then two screws free the board.
- **A mirror and a towel rail.** In the Family house bathroom. The glass and the towel lift off by hand, then
  the steel backing and rail unscrew for the Recycler. The wall behind waits for them.
- **A clock and a calendar.** They hang in the kitchen, come off by hand and hold the wall behind them. The calendar
  has a birthday circled, four days after the evacuation.
- **Books and a dead plant.** Books on the bookshelves come off before the shelves, and a dried potted plant stands in a
  living room corner. Both are taken by hand, burned and pay nothing.
- **A toy box.** In the child's bedroom: a bear, a ball and a wooden train lift out, then the two screwed ends come off.
- **A testing mode for agents.** Only the new or changed thing stands in the yard; agents take it apart once, check it and
  take pictures. Tests stay in the library that changed. The new before-commit command and the load were not tried.
- **Screws in line.** On every appliance the corner screws stand in one line, from the lid down, with the bottom door bolts
  of the ovens and the dishwasher. The lid caps are a little wider. The fridge's door bolts are still 1 cm off.
- **Codex manager.** Codex and Claude now share the project files, approval steps, agent roles and Godot testing rules.
- **Ingots by hand.** Scrap collects in the Recycler. At 100 a button by the furnace door lights up and melts one big ingot,
  worth five old ones. It is carried alone and stacked on the iron rack, short end out, 54 in all. Upgrade prices match.
- **Living room.** The [sofa and armchair](<../tools/Living room.cmd>) have woven upholstery and dark steel frames. The walnut coffee table, fluted TV cabinet and bookshelves share brass details.
- **Bedrooms.** The [single](<../tools/Single bed.cmd>) and [double beds](<../tools/Double bed.cmd>) have bare mattresses that lift off by hand. The [bedside tables](<../tools/Bedside table.cmd>) have fluted walnut drawers.
- **Storage and study.** The [wardrobe](<../tools/Wardrobe.cmd>), [chest and wide dressing cabinet](<../tools/Bedroom storage.cmd>) and [desk and chair](<../tools/Desk and chair.cmd>) share the bedroom finishes.
- **Fitted kitchen.** The [base, tall and wall cupboards, drawer unit, sink unit and dining table](<../tools/Kitchen.cmd>) have cream panels and walnut tops.
- **Bathroom.** [Porcelain sink and toilet, glass shower, walnut mirror and brass towel rail](<../tools/Bathroom.cmd>) in the existing layout.
- **Porch and backyard.** [Slatted bench and garden table, striped sling chairs, enamel grill and washing line](<../tools/Backyard.cmd>) with the same dismantling steps and payouts.
- **A real house.** The Family house has siding outside, insulation, wood panels inside, a red roof of screwed iron
  sheets, a back door and a stone base. The iron sheets go to the Recycler, the insulation is only cleared away.
- **Yard and driveway.** Packed dirt, a fence around the plot, and a driveway beside a house set back from the street.
- **A car in the driveway.** The Sol hatchback, the first piece of the [vehicle library](VEHICLE_LIBRARY.md). It stays
  where it is and is taken apart there; its parts are carried.
- **Ladders.** Work above reach needs one. They hang at the workshop, are carried and set up by hand.
- **Mechanic view.** V lights the fasteners that fit the tool in hand within 6 m: bright is ready, faint is blocked, blue
  arrows are out of reach. In Auto the last tool's marks stay lit. Not played by hand or measured for speed yet.
- **The first contract.** Melting 20 ingots lights a FINISH button on the back of the workshop. The player may leave or stay.
  A short result follows, then the same map again until selling and the second map exist.

## Next

**Goal: a neighborhood.** [Maps, contracts and steps](requirements/neighborhood.md)

- **The cul-de-sac** (started, paused 27 Dec until the developer says go): the second map, with its ground, workshop and
  first house. It opens after the first contract.
- **Selling and buying between contracts** (planned): every ingot is sold and upgrades are bought between contracts,
  starting with only screwdriver, wrench and ladder.
- **Auto mode goes away** (agreed), once the developer has played the mechanic view.
  [Requirements](requirements/mechanic-view.md)
- **One drone, at the end of the demo** (planned, built last): a bought frame with a motherboard, a car battery and a
  tool, taking the job closest to the workshop.

- **Components storage** (agreed; starts when the developer says go; the car and house are committed). Both racks
  flat against the wall, shallower shelves, free placing without the wheel. [Requirements](requirements/components-storage.md)
- **Rooms, bathroom and living room** (agreed). Lining, sofa, low table, toilet, sink, shower and television are built.
  [Requirements](requirements/family-house-rooms.md)
- **Pipes, round 2: take them** (agreed). [Requirements](requirements/pipes.md)
- **Finish and furnish it.** [Home components](requirements/home-components.md)
- **The family photo.** [Requirements](requirements/round-3-family-photo.md)

Build only what a requirements file asks for. If its status is still waiting or draft, get a yes on its choices first.

## Later, in no fixed order

- More of the Marins: height marks, calendar, shoe, plates, Sol notice
- More than one drone, through a workshop upgrade. [Drones](requirements/neighborhood.md#drones)
- Comfort items to craft for the workshop, which also gives iron a purpose
- **Parked idea: wood and fabric build comfort.** Iron and components make the workshop stronger. Planks and cloth make
  it feel like home: a shelf, a curtain, a better chair, a blanket for the bunk. The player could still burn wood.
  Start small, with planks and two or three comfort items. Until the developer picks this up, wood is only burned
- Rewrite README and DEVELOPMENT.md to match the game

## Open questions for the developer

- Contracts and the cul-de-sac: see the [open choices](requirements/neighborhood.md#open-choices), first of all the
  money's name, the rack filling during a contract and whether 50 m is too far to carry.
- The drone: when it goes on sale, how the demo ends and whether its tool can be swapped.
  [Choices](requirements/neighborhood.md#drones)
- "Wreck salvage I" costs 4 iron, a motor and a motherboard, and does nothing now that there are no wrecks. Remove it or
  give it a new job? The same goes for tool 3, the powered cutter: only its plasma mode (5) has something to cut.
- Only the table top gives wood, and nothing gives ceramic.
- Which part is the most fun: taking things apart, hauling, or building up the workshop?
- Should ceramic and glass ever give something back? (Wood and fabric: see the parked idea.)
- Is the frame rate good enough? On the developer's PC the street start runs at about 90 FPS (1223 draw calls) and the
  living room at about 55 (1703).
