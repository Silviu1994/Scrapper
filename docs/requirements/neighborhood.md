# Goal: a neighborhood

> **Changed on 29 December:** the demo now ends when the player reaches a certain rank and gets a free piece of land. The drone and the cul-de-sac belong to the full game. See Part 4 in [ROUNDS](../ROUNDS.md#next).

**Status:** map 1 (the one-house street) and its contract are built. Map 2 (the cul-de-sac) is started and paused. The
choice of maps, selling, buying and drones are not built. **Agreed** below is what the developer decided on 26 and
27 Dec; **Open choices** wait for a yes. Each step starts when the developer says go.
**Order:** the cul-de-sac is left for the end (27 Dec), whatever order the steps below suggest.

The player empties family homes, one contract at a time, while the workshop fills with what they kept.

Everything built from now on should make the **second and third house cheap**. If a piece only works in one house or on
one map, rethink it.

A **contract** is one round of play on a map. A **step** here is one round of development, as in [ROUNDS](../ROUNDS.md).

## Agreed

**Maps**

- The game is a demo with **two maps**: one house, and a cul-de-sac with four.
- **A contract is a place with its own contents** (newer, 27 Dec): smaller houses and a contract with just a car join
  these two. [Places](sol-base.md#places)
- **Map 1** is today's street, at its present size (63 × 45 m), unchanged.
- **Map 2** is a cul-de-sac on its own bigger plot, about 66 × 72 m. Extra room may be added if needed.
  - The workshop is at the open end of the road, facing up the street. The turning circle is at the other end.
  - Houses 1 and 2 stand side by side behind the circle, fronts towards it. Houses 3 and 4 face each other across the
    road below it. The road comes in from the right, just in front of the workshop.
  - Every house keeps its front yard, driveway, picket fence and back yard. Houses turn in quarter turns only.

**Contracts and tools**

- Each map is a **contract** with a minimum amount of iron. It can be ended only once that is collected.
- **Map 1 asks for 20 big ingots.** A first value, to tune after playing.
- **At the minimum the player may leave or stay.** Nothing ends by itself, and the count goes on.
- **A contract is ended at the workshop**, with a button like the CAST button that lights up once the minimum is
  reached.
- **Rank decides which contracts can be taken**, and the cul-de-sac is the top one. This replaces "only after the first
  contract" (27 Dec). [Ranks](sol-base.md#12-ranks-open-places)
- **The demo ends when the debt for the workshop is paid off** (newer, 27 Dec). [The debt](sol-base.md#3-the-bill)
- **The player sells between contracts**, and **buys upgrades between contracts**. What is earned and bought carries
  over.
- **There is money.** The player is paid for **all** ingots, the contract's minimum included, and **the contract states
  the minimum payment**.
- **The money is called credits.** Ingots are sold on one screen after the contract ends.
- **Upgrades cost no salvaged parts**, only credits. Parts kept whole (motors, power units, motherboards, the car's battery
  packs and drive unit, and so on) are for drones, and can be **sold** to Sol. **The booth sells no parts:** they come
  from contracts (newer than buying them, 27 Dec).
- **Between contracts the player goes to the corporation base** and buys tools, workshop upgrades and drone kits there.
  Nothing is bought during a contract. Parts are sold after FINISH too.
- **After closing the game**, credits, upgrades and kept parts are still there, in their own small save file. A
  half-emptied house is not kept.
- The player **starts with only the screwdriver, the wrench and the ladder**. The ratchet wrench and
  powered cutter are no longer free. The radio stays free. (Newer, 27 Dec: a new game starts with only the two tools,
  in a [tutorial](sol-base.md#6-the-fridge-job-tutorial); the workshop and ladder come after it, and are owed for.)
- **The screwdriver and the wrench become slower**, and the player can buy an **electric screwdriver** and an **electric
  wrench** that are faster. The electric wrench replaces the ratchet
  wrench. How fast each one is, is tuned by playing.
- **The powered cutter is bought between contracts**, and the steel joints of the house frame keep needing it. On the
  first contract the player strips a house to its steel skeleton, and takes the skeleton later.

**[Drones](#drones)**

- Drones are **in the demo, at its end**, as a taste of the full game. They are the last thing the player gets and the
  last thing built for the demo.
- The demo has **one drone**. **The workshop limits how many** the player can have: more than one takes a workshop
  upgrade.
- The player buys a drone frame and adds a motherboard, a car battery and one tool: screwdriver, wrench or hook.
- The drone finds work itself: of the things its tool can do, it takes the one **closest to the workshop**. The player
  does not point at objects.

## Open choices

None of these is agreed. The defaults are the manager's proposals.

| Choice | Suggested default |
| --- | --- |
| Order of building | Two maps to choose, then road, circle, workshop and one house; measure how it runs; then the other three |
| The four houses | The same house shape four times, with different siding, roof and door colours, rooms and furniture. A second floor plan later |
| Cars | At two houses; the other two driveways are empty |
| What "minimum payment" means | What the contract's minimum of iron sells for (map 1: 20 ingots), shown when choosing the contract; every further ingot adds at the same price. The manager's reading, not confirmed |
| Prices: an ingot, upgrades, the drone frame | Set once contracts and upgrades can be played. Don't ask the developer before then |
| A rack that fills during one contract | Open. One contract melts 55 at most: 54 on the rack and one in the tray or the hands. One house gives about 118 |
| The minimum for map 2 | None yet. Play map 2 first |
| Where the minimum is kept | A number in each map's data |
| New upgrades | A hand cart and a longer ladder |
| Is about 50 m too far to carry | Judge it after the first house on map 2 is played |

The choices about drones are in [Drones](#drones).

**Rack room between contracts:** selling solves it, as long as the rack starts each contract empty. Within one
contract it can still fill, see the table.

Auto mode is removed later, after the mechanic view. It is not part of these steps.

## Map 1: the street (built)

The map as the plot editor shows it; each character is one 3 m cell.

```
................|....
AAAAAA.FFFFFFFFF|....
AAAAAA.FFFFFFFFF|....
AAAAAA.FFFFFFFFF|....
AAAAAA.D..=.....|....
.......D..=.....|....
.......D..=.....|....
=====================
..........|..........

A    Family house, 18 × 12 m    F  workshop and ramp (kept clear)    D  concrete driveway
=    asphalt road               |  fence between lots                .  ground
```

| Item | Cell of its top-left corner (column, row, from 0) |
| --- | --- |
| House A | 0,1 |
| Road | Row 7, all 21 columns |
| Drive to the workshop | Column 10, rows 4 to 6 |
| Driveway (3 × 9 m) | 7,4 |

The house's lot is not on the map: it follows the house. It has 6 m of front yard and 3 m of back yard, a picket
fence along the road, down the outer side of the driveway and across to the plot's board fence, openings before the
front door, at the driveway and towards the workshop, a path of slabs from the door to the driveway, and a dead flower
bed under the front windows. The ground of the whole plot is packed dirt. The family's car stands on the driveway.

The house is furnished. The front door is in the middle and opens into the living room, and a back door beside the
sofa leads from it to the back yard. The kitchen is on the right. On the left, from the back: a bedroom, the bathroom
and a second bedroom. All open off the living room.

## Map 2: the cul-de-sac

22 × 24 cells of 3 m (66 × 72 m). Each character is one cell.

```
......................
..111111......222222..
..111111......222222..
..111111......222222..
..111111.D..D.222222..
.........D..D.........
.........D..D.........
.........====.........
.3333...======...4444.
.3333...======...4444.
.3333...======...4444.
.3333...======...4444.
.3333....====....4444.
.3333.....==.....4444.
....DDDDDD==DDDDDD....
..........==..........
..........============
..........============
...........=..........
...........=..........
......FFFFFFFFF.......
......FFFFFFFFF.......
......FFFFFFFFF.......
......................

1-4  houses, 18 × 12 m    F  workshop and ramp (kept clear)    D  concrete driveway
=    road and turning circle                                   .  ground
```

| Item | Cells (column, row, from 0) | Front or direction |
| --- | --- | --- |
| House 1 | 2,1 to 7,4 (x 6–24, y 3–15 m) | Down |
| House 2 | 14,1 to 19,4 (x 42–60, y 3–15) | Down |
| House 3 | 1,8 to 4,13 (x 3–15, y 24–42) | Right, to the road |
| House 4 | 17,8 to 20,13 (x 51–63, y 24–42) | Left, to the road |
| Turning circle | 6 × 6 from 8,7, the four corner cells left out | Centre at x 33, y 30 m; 18 m across |
| Road, 6 m wide | Columns 10–11, rows 13–17 | From the circle down to y 54 |
| Road in | Rows 16–17, columns 10–21 | From the right edge |
| Drive to the workshop | Column 11, rows 18–19 | Road to ramp |
| Driveways of 1 and 2 | Column 9 and column 12, rows 4–6 | Down to the circle |
| Driveways of 3 and 4 | Row 14, columns 4–9 and columns 12–17 | Across to the road; two 9 m pieces each |
| Workshop | 9 × 3 from 6,20 (x 18–45, y 60–69) | Ramp up the street |

Carrying distance to the workshop is about 30 m from houses 3 and 4 and about 50 m from houses 1 and 2.

### Changes from the sketch

- **Workshop** 2 to 3 m left (x 18–45, not about 20–47), to fit whole cells.
- **Drive to the workshop** added, 6 m, between the road in and the ramp. The ramp is taken to sit where it does on
  map 1, turned half round.
- **Driveways of 3 and 4** touch their house. Every other driveway stands one cell clear, but one cell lower these
  would run along the road in and take that side of the fence with it. Check that the car fits beside the platform.

### Fit, to settle while building

- The front fence of house 1 (y 20.75) and the upper side fence of house 3 (y 21.05) run 30 cm apart, and the same
  for 2 and 4. Lots that meet share one fence.
- A round circle leaves a gap of up to 2 m between its kerb and the foot of driveways 1 and 2. The circle piece paves
  up to a driveway that meets it.
- The fronts of houses 1 and 2 look down beside the circle, not onto it: the circle is below and between them.
- The 2.5 m of walking space inside the board fence stays, so the board fence is about 71 × 77 m.

## What a map is

A map is data: plot size, where the workshop stands and which way it faces, what stands where (houses, ground, cars,
yard things, fences between lots) and the contract's minimum. Nothing is built for one map only. Today these are
fixed in code and have to move into the map:

| What | Where it is now |
| --- | --- |
| Plot size, 21 × 15 | `scripts/salvage/plot_layout.gd` (`grid`) |
| Kept-clear workshop block | same file (`reserved`) |
| Workshop and player start | `scenes/plot.tscn` (Crawler and Player positions, never turned) |
| What stands where | `scripts/salvage/street.gd`: one house, one road row, one drive, one driveway, none turned |
| Fences between lots | `scripts/sites/fence.gd` (`RUNS`) |
| Board fence and packed dirt, 68 × 50 m | `scripts/sites/plot_yard.gd`, spans and slabs listed by hand |
| Ground the game covers | `scripts/sites/desert.gd` (`PLAY_AREA`); map 2 would reach past it |
| The one saved layout | `plot_layout.gd` (`PATH`, `user://custom_plot.json`) and `scripts/main.gd` |

**Saves.** Each map has its own layout file, so one never overwrites the other. Map 1 keeps today's file. A second
file of the same format needs no new layout version; raise it only if the format itself changes, which sets map 1's
saved layout aside. No migration.

## Tools: what stays behind without the cutter

Checked in the code. The only fastener that needs the cutter is the steel joint of the house frame (`rail` in
`data/objects/building_modules.tres`; the posts use the same joint). Everything else is a screw, a bolt the plain
wrench turns, or lifts off by hand: appliances, furniture, the car, walls, lining, roof sheets, roof plates and porch.

| Stays behind in one house | Count |
| --- | --- |
| Ground beams and top beams | 34 |
| Roof crossbeams | 6 |
| Posts | 12 |

No other part waits for them, so nothing else is blocked. By count from the code they are 40 scrap each, about 21 big
ingots per house.

**20 stays reachable.** The screwed roof sheets are worth about 38 big ingots, and everything outside the house about
19. The upper sheets need the ladder. This has not been tried in the game.

The game must say plainly that a steel joint needs the powered cutter. Today the hint says "Install the powered cutter
at the Workbench" (no longer the place), and the refusal says "Requires plasma cutter".

## Contracts and upgrades: what has to change

- `scripts/systems/game_state.gd` keeps ingots and bought upgrades only while the game runs. Money and upgrades need a
  save file, and ingots are sold at the end of a contract.
- `scripts/main.gd` gives the ratchet, powered cutter and radio at every start. That line goes.
- The `ingredients` in `data/upgrades/` go, with the code that takes parts for a purchase and shows them installed in
  the workshop.
- The upgrade screen opens at the workbench during play (`scripts/ui/upgrade_panel.gd`, `hud.gd`). It moves to the
  screen between contracts.
- Ingots collected must be counted per contract, separate from the balance.

This is a new system and a change to the economy: each needs the developer's yes before it is built.

## Steps

One step is one change to play. Each waits for the developer's yes.

### A. Two maps to choose

- **The player gets:** a choice of two maps at the start. Map 1 is as today. Map 2 is the bigger bare plot with the
  workshop at the bottom, facing up.
- **Rules:** maps are data; each has its own saved layout. New library piece: the map. Needs a yes (new system).
- **Done when:** a check covers choosing each map, saving a change on one without touching the other, and map 1's
  present save still loading.
- **Playtest:** is it clear which map you are on, and does the turned workshop work?

### B. The street with one house

- **The player gets:** the road in, the road, the turning circle, and house 1 with its yard and driveway.
- **Rules:** new library pieces: turning circle (ground), a 6 m road with one centre line. It reuses the house, yard,
  driveway, fence and car. Fences and grass treat the circle as road.
- **Done when:** a check covers that nothing overlaps and every drive meets a road; screenshots from the ramp and the
  circle have been looked at; draw calls and frame rate are reported. `tests/profile.gd` is never run without the
  developer's agreement: it cut the PC's power.
- **Playtest:** is 50 m too far to carry from house 1? Does it still run well?

### C. The other three houses

- **The player gets:** houses 2, 3 and 4, turned as on the map, with their yards.
- **Rules:** houses come from data. The lot fences must work turned, with a driveway on either side, with a driveway
  of two pieces and with a shared fence. One house is 420 loads and 939 screws. The laptop now runs on its weaker AMD
  graphics, so measure before going on.
- **Done when:** a check covers four houses placed, saved and loaded, with nothing overlapping; screenshots and frame
  rate are reported.
- **Playtest:** does it feel like a cul-de-sac or four copies? Is it playable at this frame rate?

### D. The contract

- **The player gets:** a count of iron collected against the minimum, and a way to end the contract from the workshop
  once it is reached. The contract states its minimum of iron (20 on map 1) and its minimum payment. It needs only
  map 1, so it can be built before A to C.
- **Rules:** follow the Open choices as agreed by then. New system.
- **Done when:** leaving is not possible below the minimum, is possible at it, and iron is never counted twice (an
  ingot moved between tray, hands and rack adds nothing).
- **Playtest:** is 20 the right number? Did you start on the house, and did you want to stay longer?

### E. Buying between contracts

Moved to [the Sol base](sol-base.md): a yard to walk in after FINISH, with a booth that sells and buys, a board for the
next contract and ranks, split into its own rounds.

### F. Four different houses

Colours, rooms, furniture and two empty driveways, from data. Details after C has been played.

### G. Build the drone

- **The player gets:** a drone frame for sale at the end of the demo. They put a motherboard, a car battery and a tool
  into it.
- **Needs first:** C, E, and an answer on when it goes on sale. New system, new library pieces (drone
  frame, drone tools) and economy.
- **Done when:** a check covers buying the frame, fitting the three parts, each part ending up in the drone with one
  owner, the drone still being there after the next contract, and a second frame being refused.
- **Playtest:** was it clear which parts to keep for it?

### H. The hook drone works

- **The player gets:** the drone fetches loose loads to the workshop, closest to the workshop first.
- **Done when:** a check covers that it picks only allowed work, takes nothing the player carries, and a load pays out
  exactly once.
- **Playtest:** does it help, or get in the way?

### I. The other drone tools and the end of the demo

Screwdriver and wrench on the same drone if time allows. Details after H has been played. The demo now ends when the
[debt is paid](sol-base.md#17-the-debt-is-paid-end-of-the-demo), not after this step.

## Drones

Drones are steps G to I, the last ones for the demo.

**Agreed:** they are in the demo, at its end, as a taste of the full game. The demo has one drone; more take a workshop
upgrade. The player buys a frame, then adds a motherboard, a car battery (the car's "Battery pack") and one tool:
screwdriver, wrench or hook. The drone finds work itself: of the things its tool can do, it takes the one closest to
the workshop. So it clears a map outward from the workshop; on map 2 it starts with houses 3 and 4.

**The manager's reading, not confirmed**

- The tool decides the job: the screwdriver takes out screws, the wrench takes out bolts, the hook carries loose loads
  to the workshop.
- The frame is bought between contracts with money, like the upgrades.
- No drone cuts steel joints.

**Open**

| Choice | Suggested default |
| --- | --- |
| When the frame goes on sale | Once half the debt is paid. [Choice 9](sol-base.md#open-choices) |
| Which tool the drone takes | The player chooses freely. The hook is built first; screwdriver and wrench if time allows |
| Can the tool be swapped afterwards | None yet |
| Where the drone's tool comes from: bought, or included | None yet |
| Nobody reaching the end without the parts | The game says early on to keep them, and map 2 always still holds them |
| A switch to turn the drone off | None yet |
| Charging | None yet |
| Do parts go into the frame by hand at the bench | None yet |
| The workshop upgrade for more drones | It belongs to the full game, and the closing screen may hint at it. This reading is not confirmed |
| What that upgrade is | A drone bay, one more dock per level, visible on the workshop. Highest number open |

The plan in [ROUNDS](../ROUNDS.md#next) has the drone before the cul-de-sac; that order waits for a yes.

For the full game, not the demo: whether two drones may carry the same tool.

**"Closest" picks only work that is allowed now:** not blocked by `requires`, nothing resting on it, not already being
worked on by the player or another drone, and within the drone's reach. A hook drone takes only loose loads the player
isn't carrying. A part pays out exactly once and always has one owner, also when a drone works on it.

For the build: the distance is to a fixed point, so work can be sorted once and updated when something comes loose,
instead of searching all parts every frame.

**Parts each map gives, counted in `data/`**

| Object | Motherboards | Battery packs |
| --- | --- | --- |
| Washer, dryer, dishwasher, oven | 1 each | |
| Fridge, countertop oven, microwave, chest freezer | 1 each | |
| Television, water heater, boiler | 1 each | |
| Air conditioner outdoor unit (in no house today) | 1 | |
| Car | none (its driving computer is a different part) | 3 |

| Per contract | Motherboards | Battery packs |
| --- | --- | --- |
| Map 1: one house, one car | 11 | 3 |
| Map 2, if all four houses have these appliances and two have cars | 44 | 6 |

One drone needs one of each, so both maps hold enough. In the full game the workshop upgrade sets the limit.

**Older design, replaced.** The design brief's
[drone mechanics](../../PLANETARY_SALVAGER_GDD.md#drone-mechanics) (one drone with five component slots), repeated in
`PROJECT.md`, is outdated: the developer's description above replaces it.

## What a house is made of

A house is data, not code. Changing the data gives a different home from the same kit:

- **Plan:** frame size, inner walls, doorways, windows
- **Finish:** wall, floor and ceiling look per room
- **Furniture:** which pieces, where, and in which color
- **Family:** photos and personal things

## Keep in mind

- Salvage resets each session until progress is saved. Step E saves what the player owns, not a half-emptied house.
- Fences that can be taken apart are not in these steps. Curved fences round the circle are optional.

## Keep it fast

- Measure the draw calls and frame rate of the street every step, on the developer's PC, and write them in `docs/ROUNDS.md`.
- Hide what is inside a closed house.
- Reuse meshes and materials through `Geo`. A second identical chair should cost almost nothing.
- Agree on a limit with the developer, now that there are real numbers to judge.

## Keep it pleasant

- A house takes one relaxed session to empty, not a week. Count loads and fasteners every step and report both.
- Every house can be entered and started from more than one place.
