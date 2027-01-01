# Rounds

Before starting a round, check [who is working on it](requirements/README.md) and claim its ID.

Each round is one small change the developer can try in 5 to 10 minutes. Keep this page short. When a round
is kept, move it to Done as one line.

## Done

- **New prices.** An iron ingot sells for 20, walls give 40 scrap per square metre and roofs 10, the truck on Sol's bill costs 50,000, and the ladder and tools have their new prices. The Family house job asks for 30 iron ingots ([economy notes](economy.md)).
- **Scrap by size.** Every metal piece pays for its size, in fives: roof 5, appliance 10 and wall 20 scrap per square metre ([economy notes](economy.md)).
- **[House surface dirt](requirements/house-components.md#hd1-house-surface-dirt).** Stronger, irregular grime spreads from wall bases and corners, dust settles in broad floor patches, and stains spread from roof seams. Dirt has soft edges and stays on removed walls and roof sheets.
- **[Generated houses](requirements/generated-houses.md).** Play a furnished house by seed in three sizes, with an exterior window in every room and a pitched or finished flat roof.
- **House wall and door fasteners.** Open lined walls from either side. Steel sheets lifted from the yard expose the insulation with the lining still fixed. Interior door leaves have one bolt per hinge.

- **[The compactor](requirements/compactor.md).** It replaces the Burner: a ram presses everything that isn't metal into blocks, dropped into a bin with no limit. It is on wheels, on the truck's far side, and is pushed like the cart.
- **[Scrapper Manual pagination](requirements/mechanic-manual.md).** Numbered spreads run from overview through steps and parts. The index lists each item's opening page.
- **[L2 small repairs](requirements/what-is-left.md#l2-small-repairs).** Fixed six issues and removed windblown dust while retaining surface dirt and rust.
- **[Game menu and settings](requirements/what-is-left.md#ui1-game-menu).** The game opens on a title screen, and Esc opens a menu. Both lead to one settings page:
  resolution, full screen, Low or High, shadows and each effect by itself, a frame limit of 30, 60 or Unlimited, a frame counter and sound. Low has no shadows or effects.
- **A loading screen.** After Play and on the way to another place, the workshop truck drives under the Colony Salvage plate and arrives when the place is ready.
- **[Scrapper Manual](requirements/mechanic-manual.md).** Press M for clean illustrations, removal steps and recoverable parts under Appliances and Furniture.

- **Salvage rust and a manual test yard.** The colony's salvage uses a shared weathered finish. Open `Test Yard.cmd` to try
  the same live appliances, furniture, batteries and fixtures clean or weathered. Every launch starts fresh and leaves both saves alone.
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
- **Ladders.** For getting closer to what the tool can't reach. They hang at the workshop, are carried and set up by hand.
- **Mechanic view.** V lights the fasteners that fit the tool in hand within 6 m: bright is ready, faint is blocked. In Auto the last tool's marks stay lit. Not played by hand or measured for speed yet.
- **The first contract.** Melting 20 ingots lights a FINISH button on the back of the workshop. The player may leave or stay.
  A short result follows, then the same map again until selling and the second map exist.
- **The bill.** The player owes Sol 750 credits for the workshop, ladder, radio and two tools. Sol keeps a quarter of every
  sale, and extra payments are taken at the Depot. Not judged yet: whether the share and the debt feel fair.
- **Slow hand tools and the tool shop.** The hand screwdriver and wrench take 1.5 s. The Depot sells the electric screwdriver
  and wrench (0.5 s) and the cutter; bought tools stay. The ratchet is gone. About 90 ingots can be had by hand.
- **The workshop's side.** The ladder and a folding worktable hang on hooks, are carried and set up anywhere flat. The SOL panel
  folds down as the Recycler's rollers with a button, and the Smelter stands inside behind it. Screwdriver on 1, wrench on 2.
  In the plot editor something built close to the rollers can block them.
- **The key bar.** A small bar at the bottom shows the owned tools with their keys, and while carrying the keys that work for
  that load. The old tool panel is gone, and hints sit above the bar. Not shown in menus or the plot editor.
- **Sol refrigerator.** Rounded cream doors, a stepped liner with two deep shelves and a shallow crisper, and visible power and logic wiring that stays supported through teardown.

- **Sol washing machine.** Cream enamel, chrome and smoked glass surround a lowered, centered drum. The motor, pump and heater have fitted mounts, with accessible fasteners and the original teardown and recovery.

- **Sol dryer.** The low smoked-glass door has a right hinge, with a lint filter and grille below. Frame-mounted ducts connect the heater, drum and filter, with the original teardown and recovery.

- **Sol dishwasher.** A flush cream console and door, a brushed chrome pull, and two wire baskets in a stainless tub. The rear service bay connects the spray loop, heater and drain. Dismantling yields 65 scrap and four intact components.

- **Sol electric oven.** A continuous cream surround frames the smoked-glass door, flush with the control panel. Four cast hotplates, two racks and connected heating elements fit the steel chassis. Dismantling yields 65 scrap and two intact components.

- **Sol countertop oven.** Flush cream controls and a continuous glazed door surround sit above a steel frame. The shallow oven has one wire rack, a guarded fan and two connected heating loops. Independent top and rear access preserve nine loads, 24 fasteners, 50 scrap and two intact parts.

- **Sol microwave.** A continuous cream enamel door with perforated smoked glass sits flush with the controls. The rounded cavity has a driven glass turntable, and a waveguide connects the magnetron to the cavity. Independent service routes preserve ten loads, 28 fasteners, 40 scrap and three intact components.

- **Sol television.** Convex smoked glass and a physical speaker grille sit in a rounded enamel case. The four-screw rear cover exposes a docked motherboard. Three loads yield 15 scrap and the intact board. The assembled TV fits on its cabinet.

- **Sol home battery.** Three floor-standing models hold one, two or three of the same battery packs used in the car. A front service cover exposes two bolts per pack and the shared motherboard, so the packs can be removed independently and stored intact.

- **Sol indoor air conditioner.** The living-room unit hangs from the lining. Its cover opens access to the coil, blower and control board. The backplate comes off last and frees the lining. Six loads yield 25 scrap plus the intact motor and board.

- **Sol water heater.** A front service cover protects the board and heating element. Two jacket halves lift away from a welded steel tank with keyed pipe fittings. Six loads and 14 fasteners yield 40 scrap and two intact parts.

- **Sol boiler.** The console, front door and rear panel give independent access to the board, burner and pump. The pipework and clipped wiring stay on the heat exchanger frame. Ten loads and 26 fasteners yield 65 scrap and three intact parts.

- **Sol chest freezer.** Four rounded cream enamel sheets surround a welded steel frame. The chrome-handled lid opens to a lift-out wire basket and a removable stepped liner. The front thermostat and rear compressor have independent service access. Dismantling yields 85 scrap and two intact components across 12 loads and 34 fasteners.

- **Sol outdoor air conditioner.** Rounded cream enamel surrounds a recessed wire grille and shaft-mounted fan. The rear condenser connects to a vibration-mounted compressor and service ports, with clipped wiring to the upper control board. Independent service routes preserve ten loads, 29 fasteners, 55 scrap and three intact components.

- **A truck to live in.** The workshop is a truck on big wheels: ramp, a trailer of three wall panels, a short passage and a fixed cab
  with the bed, the steering wheel and the radio. A tool wall shows the owned tools. The Workbench and its upgrades are gone.
- **One minute an ingot, and a scrap tank.** The Recycler fills a tank of 500 scrap beside the smelter and refuses more when it is full.
  One press melts 100 scrap into an ingot in 60 seconds, also while the player is away. FINISH says how much scrap stays behind.

- **A cart.** A flat Sol trolley with a parts bin hangs on the truck's side away from the house. It carries 4 sheets and 4 small parts, or one
  whole appliance or bulky frame instead of the sheets. Two arms slide out under long loads. Flat ground only, slower when full.
- **The ramp is the back door.** A RAMP button outside and one inside fold it up and down. It waits when something is in the way.
- **A radio to carry, and six songs.** G lifts the radio, it stands anywhere flat and plays on in the hands. Frontier FM and Orbit AM play three songs
  each, one after the other, made by `tools/radio/compose.py`.
- **Throwing.** Left click throws the loose part in the hands: a sheet 3 m, a small part 5 m. Aimed at the open rollers or the Burner, it goes in.
  Thrown outward from the roof, it slides down the slope and falls into the yard.

- **The minimum of a job.** A job asks for every component and half of the iron found there, and only for as many components as fit the rack.
- **Your parts stay yours** (B2, B3). Ingots and the components on the rack come along after FINISH, are saved, and are sold from a list. Old saves are set aside.
- **Sit down at the wheel** (B4). The seat's screen has Travel, Sell, Buy and Bill. It replaces the contract board.
- **The Sol depot** (B5). A loading bay with the truck inside, where the game opens once a job is finished.
- **Sign the Sol contract** (S1). A new game starts with a sheet to sign; the name goes on the badge.
- **A vehicle lift, a mining truck and a tall hall** (A1, A2, A3, A5). Only in previews so far: [truck](<../tools/Mining truck.cmd>),
  [lift](<../tools/Vehicle lift.cmd>), [hall](<../tools/Mine hall.cmd>). The truck gives 56 loads and 1080 scrap.
- **A workbench and a tool cabinet** (A4). [Preview](<../tools/Garage furniture.cmd>). The drawer unit turns to face the player when taken.
- **No dust in the truck, and no crash between the maps.** The game now runs on Direct3D 12.
- **Roofs and doors come apart as built.** Front door leaves wait for nothing. The ridge cap comes off first, in 3 m
  lengths, then the iron from the top down. The porch roof is two iron sheets on two timber frames. Around inner doors only
  the leaf and its casing are white. The house gives about 300 more scrap.
- **Never trapped.** Space pulls you up over a ledge up to about chest height, except with a big load. "I'm stuck" in the
  Esc menu puts you inside the truck. With the middle roof sheets still on, the button is the only way out of the roof space.
- **No height rule.** Whatever the tool reaches can be undone, so the card line that pointed to the ladder (L6) is dropped.
- **Screws keep turning** (L5). A started screw turns until it is out while the button is held; its aiming spot no longer moves away with the head.
- **The demo job** (S2). A new game starts in the Depot's bay with a porch bench and a fridge: one ingot, two components, FINISH, first sale, then the
  family house. "Skip the start" is in the Esc menu. [Open it](<../tools/Game start.cmd>).
- **The old Sol yard is gone** (B6). Its booth too. The travel page shows the family house and the Depot.
- **The wheel only drives** (B6). A Sol kiosk behind the ramp hands in jobs, gives the next one, sells, buys and takes payments, also for the demo job. No FINISH at a job; the wheel lists the Depot and the taken job. This replaces FINISH and selling at the wheel in the lines above.
- **A shorter drive** (L1). The street appears after 8 s instead of 15 on the laptop, the first time after 17 instead of 28.
- **The truck garage** (A6). A complete job in its own [preview](<../tools/Truck garage.cmd>) with a mining truck on a lift, a hall and two pieces of furniture. Rack 10 components and melt 23 iron to finish.
- **No height rule** (30 December). Whatever the tool reaches can be undone; the ladder is only for getting closer.
- **Moving in** (S3, 1 January). A new game starts inside the truck's cab. The family picture, bear, toy car and plant wait in a bag on the bunk; E takes one out, E on its teal outline sets it down. They can be left for later.

## Next

**Start here: [what to do next](requirements/next-steps.md)** (1 January). Building is paused until the developer asks.

**First: [what is left](requirements/what-is-left.md)** of the truck garage, the depot and the start: the order, what was learned while joining and the questions still open.
In short: S4 to S6, the [start of the game](requirements/game-start.md), J1 the garage on the travel menu, and L4, a moving picture on the drive (suggested).
They take the place of steps 6, 7 and 8.

**The development plan for the demo,** in order. Goal: [a neighborhood](requirements/neighborhood.md).

**Part 1, the loop**

1. **A place to sell, and jobs to choose:** done, [the depot](requirements/depot.md) and its seat.
2. **Sol buys iron:** done.
3. **The bill:** done.
4. **Slow hand tools and the tool shop:** done.
   - **Ladder, worktable, Recycler and Smelter on the workshop:** done.
   - **Truck with a growing workshop** (agreed, replaces step 5): a fixed cabin and a workshop trailer in three sizes.
     [Requirements](requirements/truck-workshop.md). The small truck, the scrap tank and the 60 s smelter are done.
     Next: medium and big, bought on the depot's screen (prices open; both are too long for the street strip by 3 and 8 m). The drone bay comes with the drone.
   - **Key bar at the bottom:** done.
5. **Recycler upgrades at the booth:** replaced by the [truck workshop](requirements/truck-workshop.md).
6. **The tutorial:** the demo job ([S2](requirements/game-start.md#s2-the-demo-job)) and moving in ([S3](requirements/game-start.md#s3-moving-in)) are done. Next [S4 to S6](requirements/game-start.md#rounds): tools and manual, landing, task lines.
7. **The workshop drives in:** dropped (30 December). The truck is there from the start.
8. **The ID badge:** done, round [S1](requirements/game-start.md#s1-sign-here).

**Stop:** the developer plays the loop and the tutorial; prices, speeds, scrap values and the debt are tuned.

**Part 2, reasons to choose**

9. **Components storage** (agreed, planned by another session): racks flat on the wall, parts placed freely.
   [Requirements](requirements/components-storage.md)
10. **Keep parts and sell them:** done, rounds B2 and B3 of [the depot](requirements/depot.md).
11. **The first small contract** (draft): a car or a small house, with what can be found there on the travel page. The truck garage is a job besides these.
    [Requirements](requirements/sol-base.md#11-the-first-small-contract)
12. **Ranks open places** (draft). [Requirements](requirements/sol-base.md#12-ranks-open-places)

**Stop:** play, tune.

**Part 3, tidy up**

13. **Auto mode goes, fewer tool slots** (agreed, once the developer has played the mechanic view).
    [Requirements](requirements/mechanic-view.md)
14. **Small fixes** (noted, no requirements yet except the [rooms](requirements/family-house-rooms.md)): bathroom
    layout, grass through the garden table, machine hints while holding the ladder.

**Part 4, the land: the end of the demo** (29 December)

- **A rank gives the land.** At a certain rank (step 12) Sol gives the player a free piece of land. They drive there, find a bare steel frame,
  and the demo ends with a closing screen that shows what the full game has. Which rank is open.
  Its requirements are round 3 of [A house of your own](requirements/own-house.md) (draft). Needs steps 11 and 12.

**Stop:** play the whole demo from start to end, and time it.

**After the demo: the full game**

- **A room of your own** (draft, [requirements](requirements/own-house.md)): one room for living, bought new from Sol and built by hand. Its first round, one wall,
  needs nothing before it and can be tried at any time.
15. **The drone** (draft, the main points agreed 29 December): a bought frame, built by hand from a kept motherboard, a car battery and a hook. It hauls loose
    parts to the machines and the rack by itself. Six rounds. [Requirements](requirements/drone.md)
    It comes after the job minimum, the selling list, the seat with its travel menu and the medium truck.
16. **The cul-de-sac** (started and paused): the last map, the top rank's contract.
    [Requirements](requirements/neighborhood.md#map-2-the-cul-de-sac)
17. **The debt is paid** (draft; no longer the ending, 29 December): the workshop is yours, and the game goes on.
    [Requirements](requirements/sol-base.md#17-the-debt-is-paid-end-of-the-demo)
18. **The welding torch** (agreed, no requirements): joins new steel to your own house, so it can grow beyond the first room.
19. **The end of the game: a knock** (agreed 29 December): "the game ends when the house is done, a short outro with the player in the house and we hear a knock".
    Round 7 of [A house of your own](requirements/own-house.md). The house is done when its four rooms
    each have [their minimum](requirements/own-house.md#minimum-for-each-room) (agreed).

Build only what a requirements file asks for. If its status is still waiting or draft, get a yes on its choices first.

## Later, in no fixed order

- **A faster smelter** (asked for on 1 January, future work, not built): an ingot takes 30 s, the smelter holds up to 4 finished ingots, and one press starts it; no pressing again for each ingot.
- [PF1 Skip what's behind walls](requirements/what-is-left.md#pf1-skip-whats-behind-walls) (asked for on 30 December): a faster game indoors.

- **Pipes, round 2: take them** (agreed). [Requirements](requirements/pipes.md)
- **Finish and furnish it.** [Home components](requirements/home-components.md)
- **The family photo.** [Requirements](requirements/round-3-family-photo.md)
- More of the Marins: height marks, calendar, shoe, plates, Sol notice
- More than one drone, with the big truck. [The drone](requirements/drone.md)
- **Sol news channel** (agreed 29 December, voice samples first): a third station on the radio. A calm newsreader in gibberish, only names such as
  Sol and Sunfinch can be understood, between a short jingle and soft music.
- **The scrapper's family picture** (agreed 29 December, done): a picture in the truck's cab, near the radio, that can be taken in hand.
  Silhouettes of a man holding a toddler in his arms, and a woman holding a small girl by the hand. It is the scrapper's own family; the game never explains it.
  It is also in the [trailer](TRAILER.md).
- **Usable cab doors** (asked for on 29 December: "the doors of the truck cant be used, we need to change the way everything fits").
  The two side doors are only drawn on: the dashboard and the foot of the bunk stand behind them. Agreed ("yes, make the cab longer"), built, tested and kept: a cab about 1.2 m longer
  (3.8 to 5.0 m), with the bunk and the radio at the back, a free strip from door to door in the middle, and the wheel, seat and dashboard in front.
  The small truck becomes 13.0 m, and the street keeps 13.5 m clear. Comes before sitting down.
  The bunk and the radio swap sides, so that the bunk's end doesn't close off the seat.
- **The minimum of a job** (agreed 29 December, now round B1 under Next, [requirements](requirements/job-minimum.md)): "yes, finish the job first then leave here we need to have a minimum required to end the task", "all the components and half of the iron or something like this", "each job will tell you want the full yield is".
  Replaces the minimum of 20 iron. It is worked out from what stands in the place, so generated jobs get it too. "Half" may still change.
  Counted on the starting street, without the steel frame: 37 components and 91 iron, so the minimum would be 37 and 45. The small truck's rack holds
  54 ingots, so the whole yield doesn't fit in it, nor do two such houses in a row.
- **A driver's seat at the wheel** (asked for on 29 December, done). Sitting down in it, with travel, selling and buying on its screen, is round B4 of [the depot](requirements/depot.md#b4-sit-down-at-the-wheel).
- **A teddy bear and a small car in the truck** (asked for on 29 December, done): the bear on the bunk, the toy car on the dashboard. The game never
  explains them.
- **A house of your own** (the developer's idea, 29 December, [requirements](requirements/own-house.md) in draft): the scrapper builds a house of their own. It begins as a
  bare steel frame. Every piece is put in by hand, the reverse of taking it apart. Every part of it, appliances and furniture too, is bought
  new from Sol with what the old houses earn. The appliances in the old houses are rusted. It starts as one room for living, and the frame is that big. It stands on its own land, a map of its own, not at the
  Sol yard. The land is free and comes with a rank; getting it ends the demo, and the building is in the full game. A bare steel frame stands
  there from the start. A welding torch lets the player add more steel later. Open: which rank gives the land.
- **Neighbours for your own house** (the developer's wish, 29 December, no requirements yet): the plot stands next to other houses that are
  being built, part of the new colony. They grow while the player works: each time the player comes home from a contract, something is further along.
  The street is a cul-de-sac ("we could have a cul du sac"), a new place and not the old one built again. The layout planned for the [old cul-de-sac](requirements/neighborhood.md#map-2-the-cul-de-sac),
  four plots around a turning circle, could serve both (suggested). Open: whether anyone is seen there.
- **Industrial places** (the developer's wish, 29 December): "i want to go with something more industrial". They follow the old mine's work, and
  each has something new to do. The first is [the truck garage](requirements/truck-garage.md), under Next.
  Other ideas, not agreed: pump station, miners' canteen and dormitory, conveyor line, silos, mine entrance.
- **Generated jobs** (the developer's goal for the end, 29 December, no requirements yet): "in the end i want to procedural generate each job". So every new place,
  room and object goes into its library with the rules for where it may stand, never built for one job only. Agreed, "Yes, a mix": the places that teach or tell the story stay handmade, the jobs between them are generated.
  Suggested handmade: the demo job, Family house, truck garage, old cul-de-sac and mine entrance. It starts after four or five handmade places.
  - **Flat roofs** (requested 30 December). Build a finished flat roof for generated houses. The exposed steel plates in the current preview are only the base.
  - **Roof colour** (requested 30 December). Vary the roof colour between generated houses.
- **Orders from Sol** (agreed 29 December as the use for kept parts, no requirements yet): Sol asks for certain components and the player delivers
  them from the truck. Suggested: an extra beside the jobs, paid above the normal price, shown on the depot's screen, never needed to finish a job.
  Whether the jobs themselves become orders is the next point, and stays undecided.
- **Kept parts and drones** (the developer, 29 December: "and drone slots"): a kept motherboard and battery go into [the drone](requirements/drone.md).
  Other uses are left open: "we will see in future what else we can do". Don't build from that.
- **Contracts are orders** (an idea, don't build from it: "my plan may change, still thinking about it", 29 December): "the contract will be for iron, steel and compoents, its up to the player from were it takes them".
  An order and a place are two things: the order says what Sol wants, the player picks where to work. Open: what gives steel and what gives iron (there is only
  iron today; "steel is for the full game, we will not be able to cut the frame of the house for now"), whether one order may take several places, and how an order is handed in. Changes the minimum of 20 iron per place, and steps 10 to 12.
- **Keepsake shelf** (liked by the developer on 28 December, not planned yet): keep one small thing from each house, such as a radio, a
  lamp or a photo, on a shelf in the truck. It stays there for good and earns nothing.
- **Parts tester** (future idea, for the atmosphere): a spot in the workshop where a salvaged motor or motherboard is plugged in and
  comes to life. It changes no prices.
- Comfort items to craft for the workshop, which also gives iron a purpose
- **Parked idea: wood and fabric build comfort.** Iron and components make the workshop stronger. Planks and cloth make
  it feel like home: a shelf, a curtain, a better chair, a blanket for the bunk. The player could still burn wood.
  Start small, with planks and two or three comfort items. Until the developer picks this up, wood is only burned
- Rewrite README and DEVELOPMENT.md to match the game

## Open questions for the developer

- New scrap values, at the first stop when prices are tuned (the developer: "Later, when tuning", 27 Dec): today about 99 of the 118 ingots of map 1 are the house itself, a fridge gives 1
  and the car about 2. The manager suggests more for appliances and the car, less for house sheets.
- Drone before cul-de-sac? The plan has it that way. That is the manager's reading and needs a yes.
- Which small contract comes first, a car or a small house? [Choices](requirements/sol-base.md#open-choices)
- Contracts and the cul-de-sac: see the [open choices](requirements/neighborhood.md#open-choices), first of all the
  rack filling during a contract and whether 50 m is too far to carry.
- The drone, when its turn comes: its look, whether the hook is included, and the new save version.
  [Choices](requirements/drone.md#choices)
- Tool 3, the powered cutter: only its plasma mode (5) has something to cut. Remove it or give it a new job?
- The truck workshop: see its [open choices](requirements/truck-workshop.md#open-choices).
- Only the table top gives wood, and nothing gives ceramic.
- Which part is the most fun: taking things apart, hauling, or building up the workshop?
- Should ceramic and glass ever give something back? (Wood and fabric: see the parked idea.)
- Is the frame rate good enough? On the developer's PC the street start runs at about 90 FPS (1223 draw calls) and the
  living room at about 55 (1703).
