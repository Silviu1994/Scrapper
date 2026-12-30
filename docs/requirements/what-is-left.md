# What is left

**Status:** written on 30 December at the developer's request ("write requirements with what was left to go"). A6, B6 and J1 are agreed. S2 to S4 are agreed in their course,
their [choices](#questions-for-the-developer) are open. L2 is accepted. L1 and L3 remain proposals.

**Goal:** from the first screw of the fridge to the mining garage, everything planned for the start, the depot and the garage can be played as one game.

This page is the order of work and what was learned while the nine pieces were joined. The rules of each round stay in its own file:
[truck garage](truck-garage.md), [depot](depot.md), [start of the game](game-start.md). Where this page differs from them, this page is newer.

## New requests

These are recorded for planning. None is included in L2.

### UI1. Game menu

**UI1 | Verified | Claude | `wip/performance`, e559b2d | Accepted by the developer | Next: merge into master after L2 is committed**

Give the player a game menu. Chosen by the developer: a title screen (Play, Settings, Quit) and the Esc menu
(Resume, Settings, Quit), sharing one settings page with resolution, window or full screen, Low / High graphics
and sound. The first start picks Low on a graphics chip inside the processor, High on a graphics card.

### UI2. Frame counter

**UI2 | Verified | Claude | `wip/performance`, e559b2d | Accepted by the developer | Next: merge into master after L2 is committed**

Show the current frame rate in frames per second (FPS) during play. It stands at the top middle, above every
panel and also at the wheel, and is switched on the settings page (off at first). It updates once a second.

### PF1. Skip what's behind walls

**PF1 | Requested | Unclaimed | Best after UI1 and UI2 are merged**

**Why:** "this game should work on a potato" (30 December). The game also draws the rooms the player can't see.
On Low graphics at 1600 x 900 the living room takes 1,987 draws, the street 268.

**Wanted:** what stands wholly behind closed walls and doors is not drawn. The game looks the same.

**Done when:**

- Opening a door shows the room behind it from the first moment the door moves. Nothing pops in.
- The same holds for windows, and for every door, wall panel, ceiling or roof piece that is taken down.
- Looking in from the street, from the roof and from a ladder shows what it shows now.
- Parts out of sight can still be counted, saved and paid for as now.
- The living room takes clearly fewer draws, measured in the same view before and after.

**Open:** how the game finds out what is hidden, and what that costs a weak processor. Try it on one house first.

## Order

| # | Round | What the player gets | Needs first | Yes? |
| --- | --- | --- | --- | --- |
| 1 | [L1](#l1-a-shorter-drive) | A shorter dark screen on the drive | A measurement on the new PC | No |
| 2 | [A6](#a6-the-garage-as-a-place) | The garage as a whole place, in a preview | B5 kept, B6 idle | Yes |
| 3 | [B6](#b6-the-old-yard-goes) | Nothing new: the old Sol yard is gone | A6 closed | Yes |
| 4 | [J1](#j1-the-garage-on-the-travel-menu) | The garage as the second job | A6 | Yes |
| 5 | [S2](#s2-the-fridge-job) | The tutorial: a fridge in the bay | B6, choices 2 to 5 | Choices open |
| 6 | [S3](#s3-your-truck-arrives) | The truck backs in | S2, choice 6 | Choices open |
| 7 | [S4](#s4-the-first-sale) | First sale, then the family house | S3, choices 7 and 8 | Choices open |
| 8 | [L2](#l2-small-repairs) | Small repairs and removal of windblown dust | Nothing | Accepted |

- The order is a suggestion. J1 and S2 can swap: the garage gives a second job to play, the fridge gives a new player a start.
- B6 and A6 are never open at the same time. Both change `scripts/main.gd` and how a scene is put together.
- After row 7 comes the stop of the [development plan](../ROUNDS.md#next): play it all, then tune prices, times and the debt.

## The rounds

### L1. A shorter drive

**Now:** 14.8 seconds from "Drive there" to standing on the street, measured on the laptop. Nearly all of it is one frozen dark picture of about 13.9 seconds. Before the joining it was 14.5, so it is an old problem.

| What takes the time | Seconds |
| --- | --- |
| Making about 709 parts, one after another (`ScrapTown.setup`) | 9 |
| Grass | 3.4 |
| Everything else | under 1 |

**First:** measure the same drive on the new PC. Under about 5 seconds there, this round can wait or be dropped.

**The player gets:** a drive that is clearly shorter, and a screen that never looks as if the game has hung.

**Rules**

- Find out first which step of making a part is slow. Repair that before spreading the work over several pictures.
- The place is complete when the screen clears. Nothing pops in, and nobody can walk or act before that.
- If a wait remains, something small moves on the dark screen, and the radio and other sounds don't stutter.
- The street has the same parts, places and look as before.

**Stays out:** a driving scene, fewer things on the street, keeping several places in memory at once.

**Done when**

1. Before and after are measured on the same PC, three drives each: to the street, the depot and back.
2. The drive to the street takes at most half as long as before. If that can't be reached, the report says what stands in the way.
3. A check finds the same parts, owners and places as before, also with the player's edited street.
4. Pictures of the street before and after show the same.

**Playtest:** did the drive feel like a drive, or like waiting?

### B6. The old yard goes

Rules, list and done points: [depot, B6](depot.md#b6-the-old-yard-goes).

**Learned while joining**

- The contract board is already deleted, the seat does its work. The booth, its map and "Sol yard" on the travel page are still there.
- The yard or the booth is still named in 14 scripts, `data/contracts.tres`, about 20 test files, `tools/garage_yard.gd` and `tools/sol_base_preview.tscn`. Search again before starting.
- Two helpers serve the seat too and stay: the save and the bill, sell and tool pages. `booth_screen.gd` goes only once nothing at the seat needs it.
- The booth's sign ("WE BUY IRON") and the yard's guide line ("Sell first at the Sol booth") go with it. The travel page's "Sell first at the Depot" stays.
- `tests/round_trip.gd`, `seat.gd` and `depot.gd` already check the new way. Move the yard's checks for walls, two visits, payment and refusal there before deleting them.

**Also done when:** the travel page shows only the family house and the Depot, and a save made before this round opens in the depot with everything in it.

### A6. The garage as a place

The developer selected A6 first. Check [the garage status](truck-garage.md#a6-the-garage-as-a-place) before starting B6.

Rules and done points: [truck garage, A6](truck-garage.md#a6-the-garage-as-a-place).

**Learned while joining**

- The lift, the truck and the hall already fit together: `VehicleLift.stand(...)` puts a vehicle on its lift. The posts are 4.9 m apart.
- In the hall there are 1.38 m free beside the truck, 0.76 m between the truck and a post, and 0.24 m between a post's carriage and the wall. The truck stands 1.2 m off the middle,
  or the lift's button faces the middle post. Keep these places: the tester walked round it, up and down, without getting stuck.
- The truck's counts are 56 loads and 1080 scrap. With the 74 of the hall, 6 of the bench and 8 of the cabinet that makes 144 loads, not 143.
- With the truck raised the hall ran at 40 to 44 frames a second on the laptop. The bench, the cabinet and the workshop truck come on top. Below 40 there, say so.
- The testing mode can't set out a whole house beside many other pieces ("no space for it"). Show the garage alone.

**Also done when:** the old single previews (`Mining truck`, `Mine hall`, `Vehicle lift`, `Garage furniture`) still open, or were deleted because this one shows the same.

### J1. The garage on the travel menu

Rules and done points: [truck garage, J1](truck-garage.md#j1-the-garage-on-the-travel-menu).

**Learned while joining**

- The traction motor already has its price, 40 credits.
- A job asks only for as many components as fit the empty rack. The garage's ten fit, so all ten are asked for.
- What the player keeps is weighed by the same rule as at the family house (`KeptStock.refusal`), and the page ends with "Sell first at the Depot". No second rule.
- After the family house a player has about 45 ingots. The garage needs room for 23, so nearly everyone sells first. That is meant.

### S2. The fridge job

Rules and done points: [start of the game, S2](game-start.md#s2-the-fridge-job).

**Learned while joining**

- S1 is there: a new game opens on the sheet, then goes to the street. The name lives in the save, and a save with a finished job skips the sheet.
- The sheet needs its extra line in this round: "Your workshop is delivered when your first job is done."
- In the depot the tools are away and nothing can be carried. The fridge job is the one exception.
- The guide line at the bottom is empty in the depot on purpose. The task lines may use that spot.

### S3. Your truck arrives

Rules and done points: [start of the game, S3](game-start.md#s3-your-truck-arrives). Nothing new was learned. The bay's floor shading fits only the small truck, which is the one that arrives.

### S4. The first sale

Rules and done points: [start of the game, S4](game-start.md#s4-the-first-sale-and-off-to-work).

**To check first:** whether the family house's 37 components fit beside a kept motherboard and compressor. If not, the travel page sends a new player back to the selling page before their very first
job. That has to be clear, or the task line has to ask for the sale.

### L2. Small repairs

**L2 | Accepted | Codex / Terra | master** — Six repairs and removal of windblown dust.
The combined manual and L2 run passed 189 checks. All three L2 previews passed and exited cleanly.

Each was found by the testers. None blocks playing.

| What the player sees | Wanted |
| --- | --- |
| In the F menu the button "Double door" reads "Double doo" | The whole word |
| FINISH in a preview puts the tools away until it is restarted | No FINISH button where the job asks for nothing |
| The dark box at the top left of the previews is half empty | It is as high as its text |
| A double click on "Sell 1" sells two | One click, one sale. Two quick, separate clicks may still sell two |
| Small parts put on the rack first can leave 2 to 4 big ones without a place | The message says to move small parts, not only that the rack is full |
| The mining truck's tyres look solid black in the hall | The tread can be seen |
| Windblown dust drifts across the yard | Remove airborne dust while retaining surface dirt and rust |

**Done when:** each has been seen working once, and what can be checked by a test has one.

### L3. Paused work: decide, don't build

| Work | Where it is | Question |
| --- | --- | --- |
| The cul-de-sac, map 2 | `.claude\worktrees\culdesac`, from 26 December, not saved in Git | It is older than the truck, the car and the depot. Suggested: start again from [its requirements](neighborhood.md#map-2-the-cul-de-sac) and keep the copy only to look things up |
| Sol news on the radio | `.claude\worktrees\news`, `tools/radio/news*.py`, not saved in Git | Agreed, voice samples first. Suggested: keep, and let the developer hear the samples when the start of the game is done |

**Until this is decided, copy these folders to the new PC and delete nothing in them.** They are on neither GitHub nor `master`.

## Questions for the developer

Asked when the round comes up, not all at once.

| Before | Question | Suggested |
| --- | --- | --- |
| Now | Is the [order](#order) right? The garage or the fridge first? | The garage first |
| L1 | How long may a drive take? | About 5 seconds |
| S2 | The [task lines](game-start.md#the-task-lines) as written? | Yes |
| S2 | Skipping: "Skip the start" in the Esc menu, asked once? | Yes |
| S2 | Do Sol's machines stay in the bay afterwards, switched off? | Yes |
| S2 | A low striped barrier in front of the arriving truck? A picture is shown | Yes |
| S3 | Nobody is seen driving the truck in? | Yes |
| S4 | Does Sol take its quarter of the very first sale? | Yes |
| S4 | May the player drive off without selling? | Yes |

## For the developer to judge while playing

Not checked by any agent, because only a person can.

- After FINISH, was it clear where to go?
- Did the full rack annoy you?
- In the truck previews: are the cab frame's small dark bolts easy to find, and is the frame too big to carry?
- In the hall: are 74 sheets too many?
- Does it run smoothly in full screen? On the laptop the widest view of the street gave 31 frames a second.

## Not in these rounds

Truck sizes, ranks, the small contract, the drone, the free land and your own house. They have their own files and their places in [ROUNDS](../ROUNDS.md).
