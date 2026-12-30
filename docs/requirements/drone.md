# The salvage drone

**Status:** draft, 29 December. The developer said yes to everything under Agreed ("Yes, write it"). The [choices](#choices) are open and nothing is built.
Waits for the [job minimum](job-minimum.md), the selling list, the seat with its travel menu and the medium [truck](truck-workshop.md).

**Goal:** the player builds a helper from parts they saved, and it hauls while they take things apart.

The developer's words, 27 December: "we will use the parts for drones", "We can buy the drone frame and we need to add parts in it, motherboard car battery and a
tool", "screwdriver, wrench or hook", it takes work "closest to the workshop", "more drone will require workshop upgrade". 29 December: "lets plan the drone".

## Agreed

**Getting it**

- It belongs to the full game, not the demo.
- Sol sells the empty frame once the player has the medium truck. Its place, the drone bay, is in that longer workshop. The small truck has none.
- The player builds it by hand at that place: a motherboard and a car battery ("Battery pack") from their own rack, and the hook. Each is put in and
  fastened, the reverse of taking apart.
- It is built between jobs from kept parts, so that a job's minimum never loses a motherboard.
- One drone first. More need a workshop upgrade, the big truck.

**What it does**

- The first tool is the hook: it carries. The screwdriver and the wrench come later. The tool can be changed at the truck.
- It finds its own work: every loose part, closest to the truck first. A part that is unscrewed but still hangs in its place counts as loose ("Yes, take them").
- It never takes what the player holds, what is on the cart or what is stored on the truck.
- Small and medium parts only. Big ones, such as an empty fridge shell, stay the player's.
- It feeds the machines itself: metal to the Recycler, all else to the Burner, components to the parts rack. It never destroys a component.
- When the rack or a machine is full it waits with the part. It never drops or destroys it.
- The battery runs down. It flies back, charges at its place and goes on by itself.
- An on/off switch hangs at its place on the truck.

## Choices

None of these is agreed unless it says settled. The defaults are suggestions.

**Before round 1**

| # | Choice | Suggested default |
| --- | --- | --- |
| 1 | What it looks like | Two or three pictures are shown when its turn comes, and the developer picks |
| 2 | Is the hook bought apart | No, it comes with the frame. An empty frame with nothing to fit is no fun |
| 3 | Is the drone kept after closing the game | Yes, with the parts in it. Otherwise it would have to be built again every time. It needs a new save version: see [the save](#the-save) |
| 4 | Can its parts be taken out again | Yes, between jobs. They come out whole and go back on the rack |

**Before round 2**

| # | Choice | Suggested default |
| --- | --- | --- |
| 5 | Where medium ends and big begins | Medium is flat (up to 31 cm thick), up to 4 m long and 3 m wide, or a block up to 0.75 x 1.06 m and 66 cm high. So wall sheets, wood panels, iron roof sheets and car doors are the drone's. Sofa frames, long beams, trusses and gable ends are the player's |
| 6 | A part that is unscrewed but still hangs in its place | Settled 29 December: it counts as loose, so the drone fetches a roof sheet once its screws are out |
| 7 | Things that only lift off, such as cushions, rugs, books and insulation | Not loose while they are in their place. The drone takes them once the player has moved them |
| 8 | A loose part lying on furniture | It takes it, which also frees the furniture. It leaves alone what lies on the worktable |
| 9 | When a machine or the rack has no room | It sets off only for parts that have somewhere to go: with a full scrap tank it brings wood instead of metal. It waits with a part only if the place fills up on the way |
| 10 | Both want the Recycler | The player goes first. While the player stands at the rollers with metal, the drone waits |
| 11 | Rollers folded up, or the ramp closed | It never presses a button. It leaves that work and does other work, and its card says "Fold the rollers down" or "Open the ramp" |
| 12 | Snatching a part from under the player's nose | It leaves the part the player aims at, anything that came loose in the last 5 seconds, and what the player or the ladder stands on |
| 13 | Taking a part from the drone | Yes, with E, while it hovers and waits |
| 14 | Speed | 4 m/s empty and 3 m/s loaded. The player walks 4.4. Tuned by playing |
| 15 | At FINISH and while travelling | It is back in its place when the truck leaves. An ordinary part on its hook stays behind, like all loose parts. A component there isn't on the rack, so it doesn't count yet |
| 16 | At the start of a job | Switched off, so that nothing is hauled before the player says so |
| 17 | Sound | A soft hum that fades out after about 15 m and is quieter than the radio, and a click when it hooks a part |

**Later**

| # | Choice | Suggested default | By round |
| --- | --- | --- | --- |
| 18 | How it gets in and out of houses | Through open doors only: see [indoors](#indoors) | 4 |
| 19 | Working and charging time | 8 minutes and 90 seconds, tuned by playing | 5 |
| 20 | Which screws and bolts a drone may undo | None yet. Taking things apart is the player's fun, so decide after playing round 5 | 6 |
| 21 | How many drones in the big truck | Two | After 6 |
| 22 | Prices of the frame and later tools | First values are ours and are set when money is tuned. Don't ask now | 1, 6 |

**Needs a yes as something new:** the drone as a system, putting a part in (shared with [a house of your own](own-house.md)), a new save version, and the frame for sale.

## Facts from the code

- **A stripped shell is not a loose part.** What is left of an appliance is still a whole object that is carried whole. The drone only takes parts that came off.
- **Unscrewed parts stay in their place** until somebody takes them (`ready` in `scrap_line.gd`). Lying ones are in `dropped`, and so are the parts on the rack.
- **The cart already measures loads** (`cart_loads.gd`), and choice 5 uses its limits. The iron roof sheets are up to 3.7 x 2.9 m, too wide for the
  cart, so the drone's limit is a little larger. It would also allow the roof sheet in the [trailer](../TRAILER.md). All components are small or medium.
- **Machines:** the rollers and the Burner are outside, the parts rack is inside. The Recycler takes one load at a time, 3 seconds each.
- **The tank will often be full.** A wall sheet is 40 scrap, so the medium truck's 1000 are 25 sheets. Its two slots melt 200 a minute, with a press for every ingot.
- **Distance:** on the starting street the house stands about 20 to 40 m from the rollers. That is roughly 20 seconds a trip (estimate), or three loads a minute.
- **Not there yet:** a medium truck to buy, kept parts, a loose part without its appliance, and any flying or path finding. With no job running the tools are put away.

**Motherboards and battery packs in each thing**, counted in `data/`

| Object | Motherboards | Battery packs |
| --- | --- | --- |
| Washer, dryer, dishwasher, oven | 1 each | |
| Fridge, countertop oven, microwave, chest freezer | 1 each | |
| Television, water heater, boiler, indoor air conditioner | 1 each | |
| Outdoor air conditioner (in no house today) | 1 | |
| Home battery (in no house today) | 1 | 1, 2 or 3 |
| Car | none (its driving computer is a different part) | 3 |

| Place | Motherboards | Battery packs |
| --- | --- | --- |
| The starting street: one house, one car | 12 | 3 |
| The cul-de-sac, if all four houses have these appliances and two have cars | 48 | 6 |

One drone needs one of each. Today only the car gives a battery, so a job with a car has to stay open to the player. The selling list says "a drone needs one" beside both parts.

## Rules for every round

**One owner**

- A part is in one place: where it came off, on the ground, in the hands, on the cart, on the rack, in a machine or on the drone's hook.
- Choosing a part doesn't make it the drone's. It is the drone's only once it hangs on the hook. If the player takes it first, the drone looks for another.
- Once it is on the hook the player can't take it, except as in choice 13. Then it moves from the hook to the hands in one step.
- It pays when a machine takes it off the hook, once, by the same rules as from the hands.
- A thrown part belongs to nobody else until it has landed.

**Never in the way**

- It flies above head height, has nothing to bump into and pushes nobody. It never blocks a door, the rollers or the ramp for good.
- It has no work at the depot or on the player's own land, and stays in its place there.

**For the builder**

- Give the hook its own owner in `ScrapLine`, as `carted` has. Check again at the moment of taking: the part may be gone, held, loaded or removed by the plot editor.
- Leave out `racked_parts`, loads lying in the truck, and parts still in the air: `throwing.gd` puts those in `dropped` before they land.
- Respect `mount_blocker`: nothing comes off while something rests on it, and some parts wait until the object is turned over.
- Look for work when something comes loose or the drone is free, not in every frame. "Closest" is measured from one fixed point at the ramp.
- Each piece goes in its library, is shown once in the testing mode and gets its line in `tests/affected.ps1`.

### The save

- Sol's save keeps the frame, which parts are fastened in it, and its tool. Nothing about a running job is saved, as today.
- Fastening the last screw or bolt of a part is one save write: it leaves the kept parts and is in the drone. A part put in but not fastened is still on the
  rack after closing the game.
- The frame alone fits today's list of bought things. The parts in it need a new save version, which sets the old Sol save aside: credits, debt and
  tools start over. Suggested: plan the drone's place in the save when [kept parts](sol-base.md#10-keep-your-parts-and-sell-them) change it, so it happens once and not twice.

### Indoors

The largest technical risk. A house has a roof, a ceiling, inner walls and doors that swing, and the player keeps changing all of it.

**Suggested, the simplest thing that still feels right:**

- Under open sky the drone comes straight down from above. That works for the yard, the roof, and any room whose roof is off.
- Under a roof it flies in through doorways, about 2.2 m up. It uses only doors that stand open or are taken off, never windows, and opens none itself.
- If there is no open way, it leaves that part and takes the next. Its card says "4 parts behind closed doors".

**What the player sees:** open the front door, and the drone starts to come and go. A long panel hangs lengthwise and may brush through a door frame, as it does in
the player's own hands. When the roof is off, the drone comes in from above.

**If this fails or isn't fun:** the drone stays outside and the player throws parts out of the door. Rounds 1 to 3 already work like that.

## Rounds

| Round | Needs first |
| --- | --- |
| 1 | The medium truck, [kept parts](sol-base.md#10-keep-your-parts-and-sell-them), and buying from the truck |
| 2 | Round 1 |
| 3 | Round 2 and [components storage](components-storage.md) |
| 4 | Round 2 |
| 5 | Round 2 |
| 6 | Round 5, played |

Flying in and out of the truck comes with round 2, because the bay is inside. That is why the rack is a round of its own. Players get rounds 1 and 2
together, so that nobody buys a drone that does nothing.

`tools/Drone.cmd` opens a yard with the medium truck and a few parts, for trying each round without emptying a house. It never touches the player's save.

### 1. Build it

**The player gets:** Sol sells a drone frame. It hangs in the bay in the workshop. Between two jobs they take a motherboard and a battery from the rack, put
them and the hook in, and fasten each one. With the last bolt it lights up, lifts a little and settles again.

**Rules**

- For sale only with the medium truck, once. Too few credits: the button is dark and says how many are missing.
- The bay comes with the medium truck, also for a player who already owns it.
- A place in the frame that fits what is in the hands shows a preview. E puts the part in, the matching tool fastens it. Any order.
- A wrong part is refused with one line and stays in the hands. The bay's card says what is still missing.
- During a job the bay says "Build it between jobs".

**Pieces:** reused: the motherboard and battery from their libraries, their screws and bolts, the tools, the rack, the selling screen. New: the drone bay, the drone
frame, the hook, and putting a part in. If the first wall of [your own house](own-house.md#1-one-wall-by-hand) is built earlier, use its rule.

**Stays out:** flying, the switch, other tools.

**Done when**

1. A check buys the frame once and builds the drone in two different orders. A second frame is refused.
2. Every part has one owner at each step, and nothing is paid. The rack holds one motherboard and one battery less.
3. A check closes and reopens after each step: rack plus drone is always the same number of parts.
4. Every screw and bolt is in reach, and screenshots of the empty, half-built and finished drone have been looked at.

**Playtest:** did it feel like you made it?

### 2. It carries

**The player gets:** a switch at the bay. Switched on, the drone flies out over the ramp, hooks the closest loose part in the yard and feeds it to the rollers or the
Burner, then the next.

**Rules**

- It takes only what lies or hangs under open sky.
- Metal goes on the rollers, all else in the Burner. It leaves components where they are.
- Switched off, it finishes the load it has and flies home.
- The battery lasts for ever until round 5.
- The card at the bay says what it is doing, or why it waits: "Scrap tank full", "Rollers are up", "Nothing loose in reach".

**Pieces:** reused: the bay, the rollers, the Burner, the scrap tank, the cart's measures. New: the flying drone, its search for work, the hook as an owner, the switch, the hum.

**Stays out:** components, rooms with a roof, charging.

**Done when**

1. A check empties a yard of mixed parts, closest first. Each pays exactly once, and the total equals the same yard done by hand.
2. When player and drone go for the same part, one gets it. The same with a part being thrown, on the cart, or removed in the plot editor.
3. Big parts, whole objects, components and everything on the truck stay where they are.
4. With a full tank, folded rollers and a closed ramp nothing is lost, and it goes on by itself when there is room again.
5. FINISH in the middle of a flight pays and keeps only what it should.
6. Nobody is pushed or shut in. The frame rate with a full yard is reported, and pictures of it empty and loaded have been looked at.

**Playtest:** did it help, or did it get in your way? Did you change how you work?

### 3. Components on the rack

**The player gets:** the drone also brings motors, boards and other whole parts, and lays them on the parts rack.

**Rules**

- It uses any free place where the part fits and never moves a part that is already there.
- A component counts for the job's minimum once it lies on the rack.
- A full rack: it leaves components where they are. If the rack fills up on the way, it waits.
- Whatever the player takes off the rack and sets down outside may be brought back.

**Pieces:** reused: the rack and its places, the way in over the ramp. New: choosing a free place by itself.

**Stays out:** taking anything off the rack.

**Done when**

1. A check brings one of every kind of component, the 1 m battery too. Each lies whole on the rack and none overlap.
2. The job's count matches the rack at every moment.
3. With a full rack no component is ever burned, shredded or lost.

**Playtest:** did you trust it with the good parts?

### 4. Into the houses

**The player gets:** open a door, and the drone fetches loose parts from the rooms behind it.

**Rules:** as in [indoors](#indoors). An opened or closed door, a removed wall and a removed roof change its way at once. If the way closes behind it, it waits
inside, says so, and flies out when a door is opened.

**Pieces:** reused: the house as it stands, its doors. New: finding a way through rooms. Godot brings a path search, so no extra library is needed.

**Stays out:** opening doors, windows, other floors.

**Done when**

1. A check empties every room of the Family house of loose parts with the doors open, and of none with them closed.
2. A door closed in front of the drone or behind it never loses a part or leaves the drone stuck for good.
3. It works in a house changed in the plot editor and in a half-emptied one.
4. The drone itself never flies through a wall, ceiling or cupboard. Pictures in a doorway with a long panel have been looked at.
5. The time spent on finding a way is measured and reported.

**Playtest:** did it look like it knew the house? Did you mind the long panels?

### 5. Battery and charging

**The player gets:** a battery light on the drone. When it runs low the drone flies home, charges in its bay and goes on by itself.

**Rules**

- It never starts a trip that it can't finish. It always brings its part in before it goes home, and never falls.
- Waiting with a part, at a full machine or behind a closed door, uses no battery.
- If the ramp is closed, it waits outside and says so.
- At the start of each job it is full. The battery isn't saved.

**Pieces:** reused: the bay, the battery pack. New: the charge, its light and the charging cable or dock on the bay.

**Stays out:** wear, better batteries, charging by hand.

**Done when**

1. A check runs it through three charges in a row without losing a part or stopping.
2. It gets home from the farthest corner of the street with the longest way round.
3. The light can be read from 10 m away.

**Playtest:** was the break a nice rhythm or a nuisance?

### 6. Screwdriver and wrench

**The player gets:** two more tools for the drone. At the bay they take one out and fasten the other in, and the drone does that work instead of carrying.

Details after round 5 has been played, first of all choice 20.

- **Reused:** putting a part in and out, the search for work. **New:** the two drone tools and undoing a fastener by drone.
- **Stays out:** cutting steel joints, two tools at once.
- **Done when:** a check changes every tool for every other one with no part lost, and each fastener is undone once, by the player or by the drone.
- **Playtest:** did it take the boring screws, or the fun ones?

## Not in these rounds

- A second drone and its bay in the big truck
- Pointing at a part and telling the drone to fetch it
- Pressing the smelter's button, taking ingots, or loading the cart
- Whole appliances, furniture and other big things
- Hauling at the depot or on the player's own land
- A drone in the demo

## Where this meets other documents

- It replaces steps G to I and the drone choices of [the neighborhood](neighborhood.md#drones).
- The design brief's [drone mechanics](../../PLANETARY_SALVAGER_GDD.md#drone-mechanics) (five component slots), repeated in `PROJECT.md`, are outdated.
