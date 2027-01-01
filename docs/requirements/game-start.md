# The start of the game

**Status:** 30 December. S1 is built and kept. S2 is agreed ("Yes, build it", with choices 2 and 3 as suggested) built, tested and kept ("Keep it"). S3 and S4 are agreed on 31 December ("Yes, build both"), as things the player does: "leave it as part of the game, the player will to those actions". A cutscene was considered and dropped. S3 is built, tested and kept (1 January, "Keep it"). S4 is not started. S5 has its main choice picked, S6 is open.

**Newer than this page:** jobs are handed in at Sol's kiosk in the depot, there is no FINISH button and the wheel only drives. The Compactor took the Burner's place. The height rule is gone. Where this page says otherwise, the game is right.

**Goal:** the player lands in the colony, moves into their truck, learns the work on a bench and a fridge, and leaves for their first house.

**S2, S3 and S4 now mean something else.** The old ones (the fridge job with Sol's machines, the truck backing in, the first sale) are dropped. S5 and S6 are new.

## The course

The developer's words, 30 December, in order: "we need another device, to show the removal of unwanted parts", "lets think again", "the player lands in the colony, gets the contract, set his belongings in the truck, gets the tools and scrapper manual", "we need a demo job, an appliance that has also things to trow", "i dont want to rework anything", "The bench". Skipping: "In the Esc menu".

1. The player lands in the colony with their own things.
2. They sign Sol's contract (S1, built).
3. The truck is there from the start. In its cab they put their belongings in place by hand.
4. They get the hand screwdriver, the hand wrench and the [Scrapper Manual](mechanic-manual.md).
5. A demo job in the depot's bay: the porch bench and the fridge, **both exactly as they are**. It ends with the first ingot.
6. At the wheel: the first sale, then the family house.

**Still holds from before:** it can be skipped and is never repeated. The motherboard and the compressor are the player's to sell or keep. "Nothing is free" (27 December).

## Choices

**Picked by the developer on 30 December: 1, 4, 5, 6 and 7,** each as suggested. The other defaults are the manager's and ours, not agreed yet.

**The developer would notice these**

| # | Choice | Suggested default | Before |
| --- | --- | --- | --- |
| 1 | Which machines do the work in the bay | **Picked:** the truck's own Recycler, smelter and Burner. No Sol machines | S2 |
| 2 | How the demo job ends | As every job: with the first ingot melted and both parts on the rack, FINISH lights and the player presses it. The other way: it ends by itself | S2 |
| 3 | Which comes first | The bench, then the fridge. It is a suggestion only: both stand there, and either order works | S2 |
| 4 | Which belongings are the player's | **Picked:** the family picture, the teddy bear, the toy car and the plant, all in the truck today | S3 |
| 5 | How they are put in place | **Picked:** they wait in a bag on the bunk. E takes the next one into the hands, E on its faint outline sets it down. Each has one fixed spot, where it is today | S3 |
| 6 | How the tools and the manual are handed over | **Picked:** they hang on the truck's tool wall, the book on the ledge under them. E takes each. The other ways: all in the bag, or already in hand as today | S4 |
| 7 | What is seen of the landing | **Picked:** a dark screen with the sound of a ship, the sheet, then the player stands in the bay and the ship lifts off behind the halls | S5 |
| 8 | Task lines beside the manual | Yes, the [eight short lines](#the-task-lines): the manual shows how a thing comes apart, not how the truck works. The other way: no lines at all | S6 |

**Ours, or can wait**

| # | Choice | Suggested default | Before |
| --- | --- | --- | --- |
| 9 | What skipping leads to | The wheel of the truck in the bay, belongings in place, tools owned, racks empty. It asks once | S2 |
| 10 | Must the player place their things before the job | No. The bag stays until it is empty | S3 |
| 11 | May the player drive off without selling | Yes, as after any job | S2 |
| 12 | Melting time of the first ingot | 60 seconds, as everywhere. The wait is for the compressor. Look at it when played | S2 |
| 13 | The cab already looks lived in (tallies under "DAYS OUT", slippers, jacket, mug) | Leave it as it is | S3 |
| 14 | Learning the ladder | One line at the family house, the first time something is too high: "The ladder hangs on the side of your truck." | S6 |

**Needs a yes as something new:** the bag, the handed-over book, the ship, and the task lines.

## The bill

- The truck being there from the start changes nothing on the sheet. It says "Supplied to you on account" and lists the workshop 600, ladder 50, radio 40, screwdriver 30 and wrench 30. All of it is supplied that day.
- The planned extra line, "Your workshop is delivered when your first job is done", is **dropped**. It is not in the game.
- The belongings are the player's own and are on no bill.
- Sol takes its quarter of the first sale, as of every sale. Nothing to build.

## The demo job

| | Porch bench | Fridge | Together |
| --- | --- | --- | --- |
| Loads | 3 | 10 | 13 |
| For the Burner | Seat and back, wood | None | 2 |
| Scrap for the Recycler | 10, the steel frame | 115 (frame 15 of it) | **125**, an ingot takes 100 |
| Components | None | Motherboard, compressor | 2 |
| Screws and bolts | 8, the seat's from underneath | 36 | 44 |

- The seat's screws teach turning a thing over (T while carrying it).
- The bench is steel 10 and the fridge without its frame is 100, so 110 is there even with the fridge's frame left standing.

### The job minimum here

- The [usual rule](job-minimum.md) asks for half of the iron, rounded down, and half of one ingot is **zero**. This job's share is **the whole**: 1 iron. It is one number in the job's data (`iron_share`).
- Components: the fridge's 2. The bench adds none.
- The corner reads "Components 0 / 2" and "Iron 0 / 1".
- It is not on the travel page, and doesn't count as the first house that opens [the garage](truck-garage.md#j1-the-garage-on-the-travel-menu).

### The bay, by the numbers

Not tried in the game. The bay is 14 m wide. From the back fence to the ramp's foot are 6 m of free floor.

| Thing | From the back fence | From the middle line | Size |
| --- | --- | --- | --- |
| Fridge | About 3 | 3, away from the Burner | 1 x 1, 2 high |
| Porch bench | About 3 | 3, towards the Burner | 1.2 x 0.55, 0.9 high |
| Burner (the truck's own, where it always stands) | 4.7 to 6.5 | 2.7 to 3.9, house side | 1.8 x 1.2 |
| Recycler rollers (the truck's own) | About 16 | 3 to 5.5, house side | 1.5 m left to the fence |

- From the fridge to the rollers is a walk of about 13 to 15 m. The cart and throwing are there if the player finds them. Watch it in the playtest.
- **The first visit** has what every job has: Burner, rollers, smelter, tank, ramp buttons, ladder, worktable, cart, and a radio and picture that can be carried.
- **Every later visit** is as today: none of that works or stands on the floor, the tools are put away, nothing is carried, and there is no bench or fridge.

## The task lines

One line in one spot, where the bottom guide line is today. It shows the first thing not yet done, so every order works. No line names a number key.

| # | On screen | Done when |
| --- | --- | --- |
| 1 | "Put your things in the cab." | The bag is empty |
| 2 | "Take your tools and the manual from the tool wall." | Both tools taken and the book opened |
| 3 | "Take the bench apart. Press T while carrying to turn it over." | The bench is in three loads |
| 4 | "Wood goes to the Burner. Lower the rollers for the steel." | Both boards burned, one load shredded |
| 5 | "Strip the fridge. Motherboard and compressor go on the parts rack." | Both on the rack |
| 6 | "Melt an ingot at the smelter." | The ingot is melting |
| 7 | "Press FINISH at the back of the truck." | The job is finished |
| 8 | "Sit at the wheel. Sell, then drive to the family house." | The house job has begun, and no line is shown again |

## Quitting and skipping

| The player is at | Closing the game keeps | "Skip the start" |
| --- | --- | --- |
| The landing or the sheet, unsigned | Nothing. It comes again | Not offered |
| Moving in | The name and each thing already placed. The rest is in the bag | Offered |
| Taking the tools and the book | The same. They hang on the wall again | Offered |
| The demo job, anywhere before FINISH | The same. Bench and fridge are whole again, no ingot | Offered |
| After FINISH, before or after the sale | At the wheel, with what is left | Not offered, it is over |
| At the first house | At the wheel, as after every job left early | Not offered |

- **FINISH is the only write of the job,** as on every job: the ingot, the parts and "done" in one. If it fails the job stays open. So nothing is kept twice or half.
- "Skip the start? Your truck will be waiting." One write: skipped, all belongings in place. It pays nothing and gives no parts. The debt and the tools are the same as without skipping.
- A skipped or finished start never comes back, also after a restart.

### What the save needs

No new version. `sol_save.gd` already has a "start" section with defaults.

| Entry | Holds | When missing |
| --- | --- | --- |
| Name (built) | The signed name | Ask once, with the sheet |
| `fridge` (there, unused) | The demo job: open, done or skipped | Done with any finished job, else open |
| `placed` (new, S3) | The belongings put in place | **All of them**, so finished saves keep a full cab. A new game writes an empty list at signing |
| `lines_ended` (there, unused) | S6 | Over with any finished job |

A signed save with nothing under "start" is from before there was one. Without a running job it opens in the depot, at the wheel, with no demo job and the belongings in place.

## Rounds

| Order | Round | Needs first |
| --- | --- | --- |
| 1 | S2, the demo job | Depot B6, better [A6](truck-garage.md#a6-the-garage-as-a-place), choices 1 to 3 |
| 2 | S3, moving in | S2, choices 4 and 5 |
| 3 | S4, tools and manual | S3, choice 6 |
| 4 | S5, the landing | S2, choice 7. Can come any time after it |
| 5 | S6, task lines | S4, choice 8, and a playtest of S4 |

After each one a new player can play from the sheet to the family house.

**Files shared with A6 and J1.** Don't have them open at the same time.

| Round | Shared | Its own |
| --- | --- | --- |
| S2 | `main.gd` (A6, J1), `map_plan.gd` and what stands on a place (A6), `contracts.tres` and `contract_terms.gd` (J1), `tests/affected.ps1` | `hud.gd`, the job's data |
| S3 | `main.gd`, `scrap_town.gd`, `tests/affected.ps1` | `cabin.gd`, `sol_save.gd`, the bag |
| S4 | `main.gd`, `tests/affected.ps1` | `tool_wall.gd`, the book |
| S5 | `main.gd`, `tests/affected.ps1` | `road_shade.gd`, `game_audio.gd`, the ship |
| S6 | `main.gd`, `tests/affected.ps1` | `hud.gd`, the line |

New pieces go in their library, are shown once in the testing mode and get their lines in `tests/affected.ps1`. `tools/Game start.cmd` opens a new game each time and never touches the player's save.

### S1. Sign here (built and kept)

A new game opens with Sol's contract sheet (`agreement_sheet.gd`). The player types their name and signs. An ID badge with the name and "Trainee" hangs by the wheel, and the bill is made out to them.

#### The name

At most 20 characters: letters, also with accents, spaces, hyphens and apostrophes. With nothing typed it is "Contractor". E on the badge changes it, between jobs only.

### S2. The demo job

**The player gets:** after signing they stand in the depot's bay behind their truck, with a porch bench, a fridge and both hand tools. They take both apart, melt the first ingot, press FINISH, sit down, sell, and drive to the family house.

**Rules**

- The numbers, the bay, [quitting and skipping](#quitting-and-skipping) as above. "Skip the start" is in the Esc menu.
- During the job the travel page is dark, "Finish this job first", as on any job. Selling shows an empty stock.
- FINISH works as at the house. Then the tools are put away and the wheel's screen sells and travels at once.
- The Depot on the travel page still says "You are here".
- There is no plot editor or part fitting here.

**Pieces:** reused: the depot's bay, the truck and all its machines, the porch bench, the refrigerator, the job count, FINISH, the seat's pages. New: the bay's first visit as data (what stands on it, its job, the machines on), the skip button.

**Stays out:** belongings, handing over the tools, the ship, task lines, Sol's machines, the gate opening, any change to the bench or fridge.

**Done when**

1. A check does the job bench first, fridge first, and with the stripped fridge fed as one piece. Each time one ingot and two parts are on the racks, each owned once.
2. Selling the ingot alone pays 10 with 3 to Sol. Selling all three pays 35 with 9 to Sol. After a restart the numbers are the same.
3. A check quits before FINISH: bench and fridge are whole, nothing is on the racks.
4. A check skips at once, mid-job, with full hands and with an ingot melting: at the wheel, nothing paid, never offered again.
5. With loads thrown and dropped in every corner and by the truck, every load can still be fetched and the job finished.
6. A save with a finished job opens the depot as before this round: nothing added on the floor, machines off.
7. Pictures of the first view and of the walk to the rollers have been looked at. The time from signing to FINISH is reported.

**Playtest:** give it to someone new. Where did they stop and not know what to do? Was the walk to the rollers too long?

### S3. Moving in

**The player gets:** on a new game the cab has none of their things. A bag waits on the bunk. They take each thing out and set it in its place.

**Rules**

- Choices 4, 5 and 10. The outline shows only for the thing in the hands. The radio stays on its shelf: it is Sol's.
- A new game starts just inside the cab, so that the bag is found (the manager's suggestion, kept with the round). The demo job is then behind the player, down the ramp.
- While a thing is in the hands nothing else is done with them. It can only go to its own spot, or back in the bag.
- Each thing set down is saved at once. The empty bag goes.
- The radio, the ladder and thrown parts can't be put where a thing still has to go.
- After the picture is placed it works as today.

**Pieces:** reused: the four things as they are drawn, the carried hands, the card. New: the bag, the outline of a spot.

**Stays out:** choosing the spot, moving the bear, car or plant again, new belongings, any story about them.

**Done when**

1. A check places the four in two orders, and quits after each one: placed ones are there, the rest are in the bag, nothing is twice.
2. A save with a finished job, and a skipped one, show the full cab and no bag.
3. The job can be finished with the bag untouched, and the bag is still there at the house.
4. Pictures of the cab empty, halfway and full have been looked at.

**Playtest:** did the cab feel like yours? Which thing did you want to put somewhere else?

**For the builder:** the bear and toy car are already nodes of their own in `cabin.gd`. The plant is drawn into the dashboard's one batch and needs a node of its own. The picture is `Gear` on its stand: hide it and don't let it be aimed at until placed.

### S4. Your tools and the manual

**The player gets:** on a new game their hands are empty. On the tool wall hang the screwdriver and the wrench, with the Scrapper Manual below. They take them, and the book opens.

**Rules**

- Choice 6. E takes a tool from the wall, as today. E on the book takes it and opens it. From then M opens it.
- M also works before the book is taken, so nothing has to be saved.
- Nothing can be unscrewed without the tool, and the card says which one.

**Pieces:** reused: the tool wall and its hanging tools, the manual. New: the closed book as an object.

**Stays out:** new pages in the manual, locking it, the cutter.

**Done when**

1. A check takes them in every order, then does the job.
2. Quitting and skipping at each step leave two usable tools, once each.
3. A later visit and the house are as today, without the book on the ledge.
4. A picture of the wall with tools and book has been looked at.

**Playtest:** did you open the book again during the job?

### S5. The landing

**The player gets:** a new game begins in the dark with the sound of a ship coming down. The sheet comes. After signing they stand in the bay, and the ship lifts off behind Sol's halls.

**Rules**

- Choice 7. The dark takes a few seconds, and any key passes it. The player can look and walk while the ship leaves.
- Only for an unsigned game. The ship is seen only, outside the fence, and gone for good afterwards.

**Pieces:** reused: the dark of the drive, the depot's scenery. New: the ship and its sound.

**Stays out:** the inside of the ship, a pilot, a voice, landing on screen.

**Done when**

1. A check sees it on a new game, never on a signed one, and can pass the dark at once.
2. Closing during it brings it again. Nothing is saved before signing.
3. Pictures of the ship from the bay have been looked at.

**Playtest:** did you feel you had arrived somewhere far?

### S6. The task lines

**The player gets:** one short line at a time, from moving in to the family house.

**Rules:** [the lines](#the-task-lines), if choice 8 is yes, and choice 14. Skipping or starting the house ends them. Drop or reword lines that the S4 playtest shows are not needed.

**Pieces:** reused: the bottom guide line. New: the list of lines and what ends each.

**Stays out:** arrows, markers in the world, lines on later jobs.

**Done when:** a check does the steps in two orders and always sees the first one not done. After the house begins no line comes back, also after a restart.

**Playtest:** did a line ever tell you what you already knew?

## The family house after the demo

Read from `kept_stock.gd` and `job_rule.gd`, not run:

- The house asks for all its components (37 when last counted), or as many as an **empty** rack takes, because a motherboard and a compressor can be sold.
- A kept motherboard and compressor are then packed on the rack first. If the asked parts no longer all fit, the travel page is dark: "No room on the rack for this job's 37 components. Sell first."
- Nobody gets stuck: the sell page is on the same screen.
- The one kept ingot is no problem: the house's iron, about 45, and one more fit in 54.
- **Not known:** whether the shelves have room for both parts beside the 37. S2 reports it from a check. If they don't, line 8 asks for the sale first.

## Conflicts

- [The depot](depot.md) says nothing in the bay is used or carried. The first visit is the one exception.
- The older tutorial in TASTE (no workshop or ladder until it is over, the truck drives in) is replaced by the newer words above.
- The code calls the bear somebody's, "left there" (`cabin.gd`). With choice 4 it is the player's own.
- [DIRECTION](../DIRECTION.md) says nothing about a ship or a landing. No story is added with them.

## Not in these rounds

- Why the colony failed, or anything about the family in the picture
- A voice or people
- Starting a new game from the menu
- Teaching the cart, throwing, the worktable or the tool shop
- Reworking the bench, the fridge or any other object
