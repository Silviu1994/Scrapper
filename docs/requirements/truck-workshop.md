# The truck: a workshop that grows

truck-workshop | Verified | Codex/Terra | workshop at 6283fe1 | Medium and large testing-mode previews, 24/24 checks and 44/44 smelter regression, eight photos reviewed | Awaiting player review. Purchases, street fit and persistent steel inventory remain outside this preview.

**Status:** agreed by the developer on 28 December ("Yes, start"). Rounds 1 and 2, the small truck and the
scrap tank with the 60 s smelter, are built and kept (28 December). Prices wait for round 3, the drone bay waits for the drone round.

**Goal:** the player lives in a small truck they know, buys a longer workshop for it and walks into the bigger one.

This replaces [round 5 of the Sol base](sol-base.md#5-recycler-upgrades-at-the-booth). It builds on the ladder and
worktable on the side and the scrapper in the wall (worktree `table`).

## Settled (28 December)

The developer's words: "i want to implement upgradable workshop, scrapper storage 500, smelter 1min smelt time",
"bigger workshop more smelters 1-2-4", "i care more about how the workshop will look", "we need a small one for the
start", "lets make it from two parts like a truck, we have the cabin with the bed and the second part is the workshop",
"we upgrade the workshop only", "longer trailer but we need to think what we will add in it, the smelter is only one
part, we have the drone bay also, we can have other things", "remove Workbench", "we will have a bigger smelter, 1-2-4
slots", "stacked for the 4 smelters", "the bigger workshop has a bigger scrap storage".

**The truck**

- A fixed **cabin** in front: bed, steering wheels, radio, later the ID badge.
- A **workshop trailer** behind it, with the ramp at the back, on big wheels.
- The cabin is reached from inside the workshop, through a door and a short covered passage.
- Only the workshop is upgraded.

**The three sizes**

| | Small (start) | Medium | Big |
| --- | --- | --- | --- |
| Length in wall panels | 3 | 5 | 7 |
| Iron smelter slots | 1 | 2, side by side | 4, stacked two by two |
| Steel smelter slots | none | 2 | 4 |
| Iron scrap storage | 500 | 1000 | 2000 |
| Steel scrap storage (separate tank) | none | 1000 | 2000 |
| Drones | none | a bay for one | a bay for more |

- The iron smelter is one machine about one panel wide. Each slot has its own door, button and tray.
- Medium and large also have a separate steel smelter fed by a dedicated scrapper that accepts whole beams.
- One purchase per size at the Sol booth, with everything in it. Nothing in the table is bought apart.
- The screen goes dark for a second, and the bigger truck stands in the Sol yard, to walk into.
- Since 29 December, here and in round 3: the booth is the screen at the driver's seat, and the yard is the loading bay of [the depot](depot.md), with the whole truck inside.

**Melting and storage**

- One ingot takes 60 s and 100 scrap, with one press for each ingot.
- A full scrapper refuses a load that does not fit, so nothing is lost.

**Small workshop**

- The smelter behind the rollers, a scrap tank that visibly fills, the iron rack, a tool wall that shows the tools you
  own and a small parts rack.
- The ladder, worktable, ROLLERS button and SOL roller panel stay on the same side as now.
- No Workbench, no lockers. Free places stay free.
- Shredder I, Smelter I and "Wreck salvage I" go with the Workbench.

## Facts from the code

- Today's workshop is one 12 m piece with 5 outer panels, 2.3 m apart. So (estimate) small is about 7 m, medium is
  today's 12 m and big is about 16.5 m, each without the cabin and passage. The bed and dashboard are inside those
  12 m today and move to the cabin.
- On the roller side, ladder, table, rollers and button take about 6.5 m today. They only just fit 7 m.
- The Burner stands outside, beside the ramp, and is not part of this.
- The iron rack is 2 m wide and holds 54 (`data/line.tres`). Today's parts rack is also 2 m wide.
- **55 ingots** is the most a contract can melt today: 54 on the rack and one in the tray or hands.
- A 20-ingot contract needs at least **20 minutes of melting** with 1 slot, 10 with 2 and 5 with 4. Melting runs while
  you work, but each ingot needs a press and a trip to take it. Today 20 ingots melt in under 2 minutes.
- Map 1 holds about 118 ingots of scrap. Melting even 55 takes 55 minutes with 1 slot.
- The fridge tutorial's one ingot will mean a 60 s wait for a new player.
- A contract of 20 pays 200 credits, Sol keeps 50, so about **150** are left. Electric tools cost 250 each, the cutter
  400, and the debt is 750.
- **Save:** the Sol save already lists what was bought, so a size can be one more item there (suggestion). No new save
  version is needed for that, and Shredder I and Smelter I were never written to it.
- **Street layout:** 27 m are kept clear for the ramp, workshop and yard, with the workshop parked by today's 12 m. The
  big truck should fit in 27 m only if it parks nearer the back (estimate, not checked). If the kept area has to change,
  the layout version goes up and the saved street is set aside. That needs a yes.
- **The depot's bay** takes the whole truck, about 32 m long inside. With its ramp the medium truck needs 21.6 m and the big one 26.2 (from `truck_layout.gd`, not checked in game).

## Open choices

The defaults are our suggestions.

| # | Choice | Suggested default | By round |
| --- | --- | --- | --- |
| 1 | "Small parts rack": today's parts rack, or a new smaller one | Today's rack as it is. [Components storage](components-storage.md) wants room for one house and one car, which a smaller rack may not give | 1 |
| 2 | How the iron rack fits the small workshop | Today's rack, 54 ingots, in every size | 1 |
| 3 | Can tools be taken from the tool wall | No, it only shows them. Keys work as now | 1 |
| 4 | Ingots left in the trays and the 55 limit, with 4 trays | Keep 55 in every size: a button stays dark if its ingot would be the 56th | 3 |
| 5 | Scrap still in the tank at FINISH (up to 5, 10 or 20 ingots) | Lost, as today, and the FINISH question says how many ingots stay behind | 2 |
| 6 | Prices | Medium 500, big 1000 credits | 3 |
| 7 | Can big be bought without medium | No, one step at a time | 3 |
| 8 | Is 60 s right for the tutorial's ingot | Yes, keep one rule everywhere. Look at it when the tutorial is played. Now in [the start of the game](game-start.md#choices), choice 12 | Its round S2 |
| 9 | Where the drone is built, now that the Workbench goes | Settled 29 December: in the drone bay, so the first drone needs the medium workshop. [The drone](drone.md) | 4 |
| 10 | One steering wheel or two | One, as picked on 27 December, with room for the ID badge beside it | 1 |

## Rounds

Each new piece goes in its library, is shown once in the testing mode and gets its line in `tests/affected.ps1`.

### 1. The truck, in its small size

**The player gets:** a truck on big wheels. A short workshop with the ramp at the back, a door at the front, a covered
passage and a cabin with the bed, steering wheels and radio. Melting and storage work as today.

**Rules**

- Only the small size.
- The smelter, iron rack, parts rack and tool wall are inside. The ladder, worktable, ROLLERS button and SOL roller
  panel stay on their side.
- The tool wall shows only what is owned.
- The Workbench, Shredder I, Smelter I, "Wreck salvage I" and the lockers are gone, with the code only they used.
- The FINISH button and the Burner stay by the ramp.
- The same truck is in the street and in the Sol yard.
- Free wall and floor stay empty.

**Pieces**

- Reused: ramp, wall panels, ribs and lamps, smelter, scrapper, both racks, bed, dashboard, radio, ladder, worktable.
- New: a one-panel trailer section (the length is made of these), the big wheel, the cabin, the door with its covered
  passage, the tool wall, the steering wheel. Today's workshop is one 12 m piece, so splitting it is the main work.

**Done when**

1. A check walks from the ramp to the bed and back.
2. A check finds the smelter, both racks, ladder, worktable, rollers, radio and FINISH usable.
3. Nothing overlaps the ladder, table or lowered rollers.
4. The saved street loads with the truck in its kept area.
5. Screenshots outside, inside the workshop and in the cabin have been looked at.

**Playtest:** does it look like a truck you live in, and is the small workshop cosy or cramped?

### 2. The scrap tank and the slow smelter

**The player gets:** a tank that fills as the scrapper works, 500 at most, and an ingot that takes a minute.

**Rules**

- 60 s an ingot, 100 scrap, one press each.
- A load is refused if its scrap does not fit in what is left. The player keeps it, and a short line says why. A load
  worth no scrap always goes in.
- The load being shredded counts against the room.
- Pressing for an ingot frees 100 at once.
- The tank and the smelter show the same number.

**Pieces:** reused: smelter, scrapper, the scrap counter. New: the scrap tank.

**Done when**

1. A check fills to exactly 500, sees the next load refused and still in the hands, casts, and feeds it.
2. No load ever pays less than its full scrap.
3. An ingot takes 60 s.
4. A screenshot shows the tank empty, half full and full.

**Playtest:** did you keep working while it melted, or stand and wait?

### 3. Medium and big at the booth

Built right after round 2. **Prices are settled first** (choices 6 and 7).

**The player gets:** two bigger workshops at the booth. Buy one, the screen goes dark for a second, and it stands in
the yard with a wider smelter and a bigger tank.

**Rules**

- Sizes, slots and storage as in the table above. The cabin does not change.
- Bought in the Sol yard only, once, in one save write. The bigger truck is kept after closing the game.
- Each slot melts on its own, from the one tank. One button, one ingot, one tray.
- An ingot still melting at FINISH counts, in every slot.
- No drone bay yet: its place stays free, and comes with the size already owned in round 4.

**Pieces:** reused: the trailer section, wheels, booth screen, Sol save. New: the 2-slot and 4-slot smelter built from
the same slot, the bigger tanks, the size in the booth's list.

**Done when**

1. A check buys each size once, restarts, and finds the same size.
2. Too few credits: the button is dark and says how many are missing.
3. A check melts 4 at once and pays each ingot exactly once, also at FINISH.
4. Every size parks in the street and in the Sol yard without overlapping anything.
5. Screenshots of both sizes have been looked at, and the frame rate is reported.

**Playtest:** when you walked into the bigger one, did it feel like yours had grown?

### 4. The drone bay

**The player gets:** a bay for one drone in the medium workshop and for more in the big one. The medium bay is built in
[round 1 of the drone](drone.md#1-build-it), where its rules, done-when points and playtest question are.
Reused: the trailer sections. New: the bay.

## Needs a yes

- Prices (round 3).
- A layout version, only if the kept area has to change.

The new pieces, the slower smelter, the storage limit and the three sizes are covered by the yes of 28 December.

## Not in these rounds

- Upgrading the cabin
- Buying slots, storage or a bay apart
- A faster scrapper or smelter
- Driving the truck
- Lockers, comfort items or anything else in the free places
- The drone itself
- The ID badge and the arrival drive, which are in [the start of the game](game-start.md)
