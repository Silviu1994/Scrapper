# What is left

**The newest order is in [what to do next](next-steps.md)** (1 January).

**Status:** written on 30 December at the developer's request ("write requirements with what was left to go"). J1 is agreed. A6, B6, L1 and S2 are done. The start was rewritten later that day: S2 to S6 are
a draft with open [choices](#questions-for-the-developer). L2 is accepted. L3 and L4 are proposals.

**Goal:** from the first screw of the fridge to the mining garage, everything planned for the start, the depot and the garage can be played as one game.

This page is the order of work and what was learned while the nine pieces were joined. The rules of each round stay in its own file:
[truck garage](truck-garage.md), [depot](depot.md), [start of the game](game-start.md). Where this page differs from them, this page is newer.

## New requests

These are recorded for planning. None is included in L2.

### UI1. Game menu

**UI1 | Done | On master, 5ce9fbb and 33af2c4 | Accepted by the developer on 30 and 31 December**

Give the player a game menu. Chosen by the developer: a title screen (Play, Settings, Quit) and the Esc menu
(Resume, Settings, Quit), sharing one settings page with resolution, window or full screen, Low / High graphics,
a row for shadows and for each effect, a frame limit (30, 60 or Unlimited) and sound. The first start picks Low on a graphics chip inside the processor, High on a graphics card.

### UI2. Frame counter

**UI2 | Done | On master, 5ce9fbb | Accepted by the developer on 30 December**

Show the current frame rate in frames per second (FPS) during play. It stands at the top middle, above every
panel and also at the wheel, and is switched on the settings page (off at first). It updates once a second.

### PF1. Skip what's behind walls

**PF1 | Requested | Unclaimed**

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
| 3 | [A6](#a6-the-garage-as-a-place) | The garage as a whole place, in a preview | Done and kept | Yes |
| 4 | [J1](#j1-the-garage-on-the-travel-menu) | The garage as the second job | A6 | Yes |
| 5 | [S2](#s2-to-s6-the-start-of-the-game) | The demo job in the bay: bench and fridge, first ingot, first sale | Done and kept | Yes |
| 6 | [S3](#s2-to-s6-the-start-of-the-game) | Moving in: their things into the cab | Done and kept | Yes |
| 7 | [S4](#s2-to-s6-the-start-of-the-game) | Tools and manual from the tool wall | S3 | Yes, main choices picked |
| 8 | [S5](#s2-to-s6-the-start-of-the-game) | The landing | S2 | Yes, main choices picked |
| 9 | [S6](#s2-to-s6-the-start-of-the-game) | Task lines | S4 played, choice 8 | Choices open |
| 10 | [L4](#l4-a-dark-screen-that-moves) | Something moves on the dark screen of the drive | S2 closed | No |
| | [L2](#l2-small-repairs) | Small repairs and removal of windblown dust | Nothing | Accepted |

- The order is a suggestion. J1 and S2 can swap: the garage gives a second job to play, the demo job gives a new player a start.
- **Done and kept on 30 December: B6** (the old yard) **and L1** (the drive, 14.8 to 8.0 s; the first one 27.8 to 17.0 s).
- S2 to S6, J1 and L4 all change `scripts/main.gd`. Only one of them is open at a time.
- After row 9 comes the stop of the [development plan](../ROUNDS.md#next): play it all, then tune prices, times and the debt.

## The rounds

### L4. A dark screen that moves

What L1 left open. On the drive to the street one dark picture stands still for about 7 seconds, and about 16 the first time, because the place is built in one go. It looks as if the game has hung.

**The player gets:** something small moves while they wait, and the radio doesn't stutter.

**Rules**

- The building is spread over several pictures. That makes the wait no shorter, and at most a little longer.
- The place is complete when the screen clears. Nobody can walk or act before that.
- What moves is small and quiet, on the dark of today. What it is, is a question for the developer.

**Known:** most of the first drive's extra time is spent on things that are made for the first time, probably shaders (not confirmed). The wool in the walls takes about 1.5 s of it.

**Done when:** no picture stands still for more than a quarter of a second, the same parts stand on the street as before, and the drive takes at most a tenth longer.

**Playtest:** did it feel like driving somewhere?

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

### S2 to S6. The start of the game

Rules and done points: [start of the game](game-start.md#rounds). The IDs S2 to S4 now mean other rounds than before.

**Learned while joining**

- S1 is there: a new game opens on the sheet, then goes to the street. The name lives in the save, and a save with a finished job skips the sheet.
- The sheet needs no line about a later delivery: the truck is there from the start.
- In the depot the tools are away and nothing can be carried. The first visit is the one exception.
- The guide line at the bottom is empty in the depot on purpose. The task lines may use that spot.
- **Checked in S2:** the family house's 37 components fit beside a kept motherboard and compressor.

**Learned in S2**

- **Older fault, repaired in [L5](#l5-screws-that-keep-turning):** a screw on the fridge's compressor or liners can stop turning while the button is held. The head and its hit box move out as it turns
  and leave the crosshair (`scrap_component.gd`, `update_bolt`). Progress is kept, the player has to aim again.
- **Answered in [L6](#l6-a-line-that-points-to-the-ladder):** the fridge's motherboard is needed for the demo job, and its two screws face up at 1.97 m. From the floor nothing shows it and nothing says to use
  the ladder. The ladder works on every side, and no order loses the board. The game has such a line for roof bolts only (`hud.gd`, "Climb up with the ladder").
- The Factory stock box covers the bench's legs in the first view, and nothing on screen points to the truck behind the player. For S6 to answer.
- From the fridge to the rollers is 19.7 m, and the rollers are folded at the start.
- Esc on the skip question goes back into the game, "Keep going" goes back to the menu. FINISH does the same.
- Not run: a failed save at signing, FINISH or skip, those buttons pressed twice, loads on the cart or the worktable.

### L5. Screws that keep turning

**Status:** agreed on 30 December ("Yes, fix them"), built and on master ("push it as it is"). Tested afterwards with real input: works. Older and the same as before: a half-turned frame, roof or sheet bolt aimed at afresh at its very tip often misses from the side.

**Now:** on the fridge's compressor and liners a screw can stop turning while the button is held and the mouse is still. The head and its hit box move out as it turns and leave the crosshair.

**The player gets:** a screw that was started turns until it is out, as long as they hold the button and keep aiming at it.

**Rules**

- Looking away, letting go, walking out of reach or changing the tool stops it, as today. Progress is kept, as today.
- Holding the button never jumps to the next screw or to another part by itself in a way it doesn't today.
- Times, tools, order, reach and what blocks a part stay as they are. The screws look and move as today.
- It holds for every fastener of every library, not for the compressor alone.

**Done when**

1. With real input, all screws of the compressor and both liners come out in one hold each, from several standing places.
2. A check finds no fastener in the whole library that loses the aim while it turns.
3. Looking away stops the screw.

**Playtest:** does unscrewing feel steady?

### L6. A line that points to the ladder

**Status:** dropped on 31 December ("Keep it removed"). The height rule is gone, so whatever the tool reaches can be undone and nothing sends the player to the ladder. The code and its check were removed; the text below is history.

**Suggested, not agreed:** the line stays until the board is really taken, not only unscrewed. `tests/ladder_line.gd` asks the finder and doesn't see whether the card draws the line.

**The player gets:** when a part lies on top of a thing, too high to see its screws from the floor, the card says so: "Motherboard on top / Climb up with the ladder".

**Rules**

- It shows while the player looks at the thing from below, the part is free to be taken off, and its screws face up above the player's eyes.
- It gives way to anything more useful on the card: a fastener under the crosshair, its progress, a blocked part's reason. It is gone once the player's eyes are above the screws or the part is off.
- It is for things standing free: appliances, furniture and fixtures. Not for buildings, whose roofs have their own line, nor for vehicles on a lift, where the lift button does the job.
- It follows from the part's screws and height, and from what the thing is. No list of names, nothing for the fridge alone.
- The fridge and all other things stay as they are.

**Done when**

1. In the demo job, with the top panel off, looking at the fridge from the floor on any side shows the line. With the panel on, or the board off, it doesn't.
2. On the ladder the card is as today.
3. A list of all library things says where the line appears. It appears nowhere that the screws can be turned from the floor.
4. Nothing is cut off at 1280x720.

**Playtest:** does a new player get the ladder by themselves?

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
| Now | Is the [order](#order) right? The garage or the start first? | The garage first |
| L4 | What moves on the dark screen | The truck's small lamp with the name of the place |
| S6 | [Task lines](game-start.md#choices) on screen, or none | After playing S4 |

## For the developer to judge while playing

Not checked by any agent, because only a person can.

- After FINISH, was it clear where to go?
- Did the full rack annoy you?
- In the truck previews: are the cab frame's small dark bolts easy to find, and is the frame too big to carry?
- In the hall: are 74 sheets too many?
- Does it run smoothly in full screen? On the laptop the widest view of the street gave 31 frames a second.

## Not in these rounds

Truck sizes, ranks, the small contract, the drone, the free land and your own house. They have their own files and their places in [ROUNDS](../ROUNDS.md).
