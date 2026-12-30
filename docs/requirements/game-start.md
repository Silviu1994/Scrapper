# The start of the game

**Status:** draft, 29 December. The course of the start, everything under Agreed, has the developer's yes ("Yes, write it"). The contract text and the other [choices](#choices) are open. S1 is built and kept (30 December).
Waits for [the depot](depot.md): its new save (B2) for the first round, its loading bay (B5) for the rest.

**Goal:** the player signs on with Sol, learns the work on one fridge, and watches their own truck arrive.

The developer's words: "the first contract will be in the sol yard, a fridge", "this will be some kind of tutorial", "after the tutorial you would get your workshop and leader" (the
ladder), "we start with the two tools", "nothing is free" (27 December). "in the depo" (29 December).

This replaces rounds 6 (the fridge job), 7 (the workshop drives in) and 8 (the ID badge) of [the Sol base](sol-base.md). [What changed](#what-changed-from-the-older-rounds) is at the end.

## Agreed

1. A new game opens with a **sheet of paper with the Sol logo**: who you are, what you owe, and a line where the player signs their name.
2. Then they stand in **the depot's loading bay, between closed gates**, with a hand screwdriver and a hand wrench. A Sol Recycler and smelter stand beside the fridge. The truck isn't there.
3. **Short lines on screen, one task at a time:** unscrew a panel, carry it, feed the Recycler, take the motherboard out whole, make the first ingot. A task already done is passed over.
4. **The gate opens, the truck backs in** and lowers its ramp. It brings the ladder. The badge hangs by the wheel with the signed name.
5. The player takes the ingot and the fridge's whole parts aboard, sits down at the wheel, makes the **first sale on its screen**, and picks the **family house** as the first job.

Also agreed:

- It can be skipped, and is never repeated.
- The truck, ladder, radio and both tools are on the bill. So is the player's name, which they type.
- The motherboard and the compressor are the player's to sell or keep.

## Choices

The defaults are suggestions.

**Must be answered before round 1**

| # | Choice | Suggested default |
| --- | --- | --- |
| 1 | The words on the contract sheet | Picked 29 December: [the text below](#the-contract-sheet), "Yes, use it" |

**Can wait**

| # | Choice | Suggested default | Before |
| --- | --- | --- | --- |
| 2 | The task lines, and three that were not in the agreed list | [The table below](#the-task-lines). New: strip the rest, the compressor, and bringing things aboard | S2 |
| 3 | What skipping looks like | "Skip the start" in the Esc menu, which asks once. The player then sits at the wheel of the truck in the bay. They don't see it drive in | S2 |
| 4 | Sol's machines afterwards | They stay in the bay for good, rollers folded up and lights off, and can't be used. So the bay doesn't change behind the player's back | S2 |
| 5 | Keeping the player away from the moving truck | A low striped barrier across the bay until the ramp is down: see [the bay](#the-bay-at-the-start). A picture is shown | S2 |
| 6 | Who drives the truck in | Nobody is seen, and the game doesn't comment. The cab points away from the player, and the seat is empty when they get there | S3 |
| 7 | Does Sol take its quarter of the first sale | Yes. The debt starts with the signature, and this sale shows how the bill works. The older suggestion paid the first ingot in full | S4 |
| 8 | Must the player sell before the first job | No. The line suggests it, but they may drive off with everything on the racks | S4 |

**Ours to decide**

| # | Choice | What we do |
| --- | --- | --- |
| 9 | Signing with nothing typed | The name is "Contractor" |
| 10 | Changing the name later | E on the badge, at the depot only, because nothing is saved during a job |
| 11 | Sol's rollers at the start | Already folded down, so that there is one thing less to learn. The truck's own rollers are folded up at the first house, where their card already explains the button |
| 12 | Melting time of the first ingot | 60 seconds, as everywhere. The compressor fills the wait. Look at it when it is played |
| 13 | The mechanic view (V) | Not a task. The key bar already shows it |
| 14 | Learning the ladder | One line at the family house, the first time something is too high: "The ladder hangs on the side of your truck." |

**Needs a yes as something new:** the task lines, the truck that moves by itself, and Sol's standing Recycler and smelter. A font shipped with the game, only if [the letters](#the-name) need it.

## The contract sheet

A cream sheet like today's bill, with the Sol logo on top. Draft:

> **SOL CORPORATION**
> Contractor agreement
>
> Our first colony here was built for mining. It failed.
> We are starting again, this time to settle. The old sites have to be cleared first.
>
> You are one of many contractors. You take apart what was left behind. We buy the metal, and every component that comes out whole.
>
> Supplied to you on account:
>
> | | |
> | --- | --- |
> | Mobile workshop | 600 |
> | Ladder | 50 |
> | Radio | 40 |
> | Screwdriver | 30 |
> | Wrench | 30 |
> | **You owe** | **750 credits** |
>
> We keep a quarter of every sale until it is paid. No interest. No deadline.
>
> Signed: ____________________

- The button under it says "Sign". Enter does the same.
- The list, the total and the quarter are read from the bill's own data (`data/sol_bill.tres`), so the sheet can never disagree with it.
- Round S2 adds one line: "Your workshop is delivered when your first job is done." Before that round it wouldn't be true.
- It doesn't say **why** the colony failed. That reason is still open in [DIRECTION](../DIRECTION.md#proposed-telling-the-story).

### The name

- At most 20 characters: letters, also with accents, spaces, hyphens and apostrophes. Anything else isn't typed. Spaces at the ends are cut.
- While the sheet is open, letters only type: V, E, G and the rest do nothing in the game. Losing the window's focus doesn't lose the text.
- Esc opens the usual menu with Quit. It never signs.
- It appears on the badge and on the bill ("Made out to"), exactly as typed.

**Letters such as ș, ț, ă, â, î.** The project ships no font. The screens ask Windows for Bahnschrift, then Arial. Text on objects, such as the badge, uses Godot's built-in font. Both Windows fonts are on
the developer's PC, but **whether each font has these letters was not checked**. Round S1 checks it, for capitals and for the older ş and ţ that some keyboards type. Suggested: the badge uses the
same font as the screens, so there is one answer. On a computer without these Windows fonts another one is used. If a letter is missing, one font has to be shipped with the game, which needs a yes.

## The bay at the start

The same bay as on every later visit, from [the depot](depot.md#the-bay): 32 m long and 14 wide. In metres, from the back fence to the gate:

| Stretch | Length | What is there |
| --- | --- | --- |
| Work floor | 5.7 | Fridge, Sol's machines, the player |
| Barrier | | A low striped barrier across all 14 m, 0.3 before the ramp's foot |
| Ramp, lowered | 4.0 and 0.3 to spare | Empty until the truck comes |
| Small truck | 13.0, 5.0 of it the cab | Empty until the truck comes |
| In front of the nose | 9 | Empty, then the gate |

**Which way the truck stands.** It backs in through the gate, so the ramp ends up towards the fridge and the nose towards the gate. The way from the machines up the ramp is then about 5 m, and the truck can leave
forwards. Both cab doors open into the free 3.8 m beside the truck.

**On the work floor** (by the numbers, not tried in the game):

- **Sol's machines** stand along the back fence in one half: smelter, scrap tank and rollers side by side, about 5.5 wide and 0.8 deep. The rollers reach 2.5 m out, which leaves 2 m to the barrier. They are at the
  outer end, clear of the ramp.
- **The fridge** (1 x 1 x 2) stands in the other half, about 7 x 5.7 m, with more than a metre free on every side. All its parts can lie around it.
- With the rollers folded up, the machines leave the floor behind the ramp free on every later visit, as the depot asks.

**Never hit, never under it.** This follows from the place and not from the player's care:

- Until the ramp is down, the player and everything they carry, drop or throw stay on the work floor. Over the low barrier goes the same unseen wall as over the fence.
- Nothing can therefore lie in the truck's way, not even the whole fridge, which can be carried.
- The player may walk, look and work on while the truck comes.
- **The order:** gate opens, truck backs in, truck stops, gate closes, ramp comes down, barrier opens. So the gate is never open while the player can reach it.

## The task lines

One line, always in the same spot, small, clear of the crosshair and the messages. It shows the first task that isn't done yet. It goes by what has happened, not by the order, so every order works.

| # | On screen | Done when | From round |
| --- | --- | --- | --- |
| 1 | "Unscrew a panel of the fridge." | One panel is free | S2 |
| 2 | "Take it off and carry it." | A part of the fridge is in the hands | S2 |
| 3 | "Feed it to the Recycler." | One load is shredded | S2 |
| 4 | "Take the motherboard out whole. It is under the top." | It is off the fridge | S2 |
| 5 | "Strip the rest. The doors need the wrench. 45 / 100 scrap" (new) | 100 scrap | S2 |
| 6 | "Press the button on the smelter." | The ingot is melting | S2 |
| 7 | "While it melts, unbolt the compressor at the back." (new) | It is off the fridge | S2 |
| 8 | "Bring the ingot and both parts aboard. 1 / 3" (new) | All three are on the truck's racks | S3 |
| 9 | "Sit down at the wheel." | The player sits | S4 |
| 10 | "Sell your first ingot." | An ingot is sold | S4 |
| 11 | "Pick your first job: the family house." | A job has begun | S4 |

- No line names a number key, because the tool keys change when [Auto mode goes](mechanic-view.md).
- The truck comes as soon as the ingot is ready, even with a line still open. The fridge stays, so the compressor can still be taken out.

## The fridge, checked in the code

| | |
| --- | --- |
| Loads for the Recycler | 10, all metal, so no Burner is needed |
| Scrap | **115**: top 10, back 20, two sides 20 each, control panel 5, doors 5 and 10, liners 5 and 5, frame 15 |
| Whole parts | Motherboard and compressor |
| Fasteners | 36 screws and bolts, 54 seconds of turning with the hand tools |
| Ingot | Takes 100 |

- **Enough for one ingot, with 15 to spare.** It is not exactly 100, as an older note says. Everything but the frame makes exactly 100. With the frame, up to 15 may be left on the fridge.
- **Nothing is lost on the way.** Every load pays in full, also when the stripped fridge is fed as one piece. The tank holds 500. There is no Burner to put metal into, and no way to throw a part past the fence or the barrier.
- The Recycler refuses the motherboard and the compressor, as today.
- No ladder is needed: every fastener is under 2.2 m.
- The spare scrap stays with Sol.

### The job minimum here

The [usual rule](job-minimum.md) asks for all components and half the iron, rounded down. Half of one ingot is **zero**, so this job needs its own share.

- The fridge job's share is **the whole**: 1 iron and 2 components. That is one number in the job's data, and the rest of the rule stays the same.
- The corner shows "Components 0 / 2" and "Iron 0 / 1", so the player meets the rule on its smallest case.
- There is no FINISH button for it. The job ends by itself when all three things lie on the truck's racks, and then the tools are put away.
- It never appears on the travel page, and doesn't count as the first house that opens [the garage](truck-garage.md#j1-the-garage-on-the-travel-menu).

## Quitting and skipping

| The player is at | Closing the game | "Skip the start" |
| --- | --- | --- |
| The sheet, unsigned | Nothing saved. The sheet comes again | Not offered. Signing without a name is enough |
| The fridge, anywhere before the ingot is ready | The name is kept. The job starts again with a whole fridge | At the wheel, truck parked, racks empty |
| The ingot is ready, the truck is coming or loading | At the wheel, with the ingot and both parts on the racks | The same |
| At the wheel, before or after the sale | At the wheel, with what is left | The task lines end |
| At the first house | At the wheel, as after every job left early | Not offered, it is over |

- **One save point in the middle:** when the ingot is ready, one write holds "fridge done", the truck, the ingot and both parts. Only when it is on disk does the gate open. If it fails, the game says so and tries again.
- In the world the player still carries the three things aboard. A restart reads the save and puts them on the racks, so nothing is ever there twice.
- Skipping before the ingot pays nothing and gives no parts. It still gives the truck, ladder, radio, tools and debt.
- Skipping asks once: "Skip the start? Your truck will be waiting."
- Done or skipped, it never comes back.

### What the save needs

So that the depot's [version 4](depot.md#what-the-save-holds) covers both, with no version of its own:

| Section | Holds | When missing |
| --- | --- | --- |
| Name | The signed name | Ask once, with the sheet |
| Start | Signed or not. The fridge: open, done or skipped. Task lines ended or not | With a finished job in the save: all of it is over. Without one: from the beginning |

- The truck needs no entry of its own: it has come once the fridge is done or skipped.
- **A save on disk no longer means "open at the depot".** After signing there is a save, but the fridge isn't done. So the game opens at the wheel only once the fridge is done or skipped.
- Where the ingot and the two parts lie is written by the depot's own sections, with places the game picks.
- A save from before round S1 has no name. It is asked once, and the game then goes on where it was, without the fridge.

## Rounds

| Round | Needs first |
| --- | --- |
| S1 | Depot B2 and choice 1 |
| S2 | S1, depot B1 to B5, better B6 too, so that nothing is built on the old yard |
| S3 | S2 |
| S4 | S3 |

New pieces go in their library, are shown once in the testing mode and get their lines in `tests/affected.ps1`. `tools/Game start.cmd` opens a new game on the sheet, from S3 on also straight at the truck's
arrival. It never touches the player's save.

### S1. Sign here

**The player gets:** a new game opens with Sol's contract sheet. They type their name and sign. In the truck's cab a Sol ID badge hangs beside the wheel, with the logo, their name and "Trainee". The bill
is made out to them.

**Rules**

- The sheet and the name as [above](#the-contract-sheet). Signing is saved at once.
- Until S2 the game goes on as it does then: on the street, with the truck there.
- The badge hides neither the wheel, the dials nor the way to the seat, and the truck's screen doesn't cover it. It can be read sitting and standing.
- The title is Trainee until [ranks](sol-base.md#12-ranks-open-places) are built. They only have to change that word.

**Pieces:** reused: the paper look of the bill, the Sol logo, the steering wheel, the save. New: the contract sheet with its name line, the ID badge as a library piece.

**Stays out:** the fridge, a picture on the badge, more than one player.

**Done when**

1. A check signs with ș, ț, ă, â and î, in capitals too, restarts, and reads the same name on the badge and the bill.
2. A check shows that the screen's font and the badge's font both have every one of these letters.
3. Nothing typed, 20 letters, 21 letters, digits and only spaces behave as above. The longest name fits on the badge and the bill.
4. With the sheet open, no key does anything in the game. Closing the game unsigned brings the sheet back.
5. A save with a finished job but no name is asked once and keeps its credits, tools and parts.
6. Pictures of the sheet, and of the badge from the seat and from the aisle, have been looked at.

**Playtest:** did you know who you are and what you owe? Did the badge feel like yours?

### S2. The fridge job

**The player gets:** after signing they stand in the loading bay in front of a fridge, with two hand tools. One line at a time leads them to their first ingot. Then the screen goes dark for a moment, and they sit at the
wheel of their own truck, with the ingot and both parts on its racks.

**Rules**

- The bay, the task lines 1 to 7, the job's numbers, quitting and skipping as above.
- The gate, the barrier and the empty place for the truck can be seen from the start.
- Only the ingot can be made here. With it in the hands no tool works, as today. It goes back into the tray, as there is no rack yet.
- The family house is the first job on the travel page.
- The plot editor, fitting parts and the FINISH button do nothing here.

**Pieces:** reused: the bay, the refrigerator, the hand tools, the rollers, smelter and tank with their buttons and cards. New: the task line, Sol's standing Recycler and smelter (one housing around the same
machines), the striped barrier.

**Stays out:** the truck driving in, carrying things aboard, lines for the seat and the sale.

**Done when**

1. A check does the job in the listed order, in another order, and with the stripped fridge fed as one piece. Each time it ends at the wheel with one ingot and two parts.
2. A check quits before the ingot is ready and after it: before, a whole fridge again; after, at the wheel with exactly one ingot and two parts.
3. Skipping at each step leads to the same truck. Nothing is paid, and the fridge never comes back, also after a restart.
4. Nothing can get stuck: with parts thrown and dropped in every corner, and the fridge carried to each end of the floor, the ingot can still be made.
5. The player can't get over the barrier or out of the bay by jumping, or from the machines or the fridge.
6. A later visit shows the bay without fridge and barrier, Sol's machines folded up and off, and the floor behind the ramp free.
7. Pictures of the first view and of the machines have been looked at, and the time from signing to the ingot is reported.

**Playtest:** give it to someone new. Where did they stop and not know what to do?

### S3. Your truck arrives

**The player gets:** the ingot is ready, the gate at the far end opens, and a truck backs in, beeping. It stops, the ramp comes down, the barrier opens. They carry the ingot and the two parts aboard.

**Rules**

- The order and the safety rule of [the bay](#the-bay-at-the-start). About 15 seconds of driving (estimate) and 3 for the ramp. The view stays the player's all the time.
- It stops exactly where the depot always parks it, and everything on it works from then on as on any visit.
- The ladder, worktable and cart hang on its sides, the radio and the picture stand in the cab, and the badge hangs at the wheel.
- Task line 8. Until all three things are on the racks the fridge can still be worked on, and the seat says "Bring your things aboard first".
- The dark moment of S2 goes. Whoever skips while the truck is coming sits at its wheel at once.

**Pieces:** reused: the truck, its ramp, both racks, the gate. New: a gate that opens and closes, the driving truck with turning wheels, its motor and beeper, a clear stretch of road outside the gate.

**Stays out:** the player driving, a driver, the truck leaving through the gate at every trip.

**Done when**

1. A check lets the player run, jump and throw at the barrier during the whole arrival. Nobody is touched, and nothing ever lies in the truck's way.
2. After the arrival everything stands where the depot has it without the drive: ramp, racks, doors, seat, radio, picture, ladder, badge.
3. A check brings the three things aboard in every order. Each has one owner all the time, and the job ends once.
4. A check quits while it drives, while the ramp comes down and with one of three things aboard: each time at the wheel with one ingot and two parts.
5. A failed save keeps the gate closed, and the next try opens it.
6. Pictures of it in the gate, halfway and parked have been looked at. None shows an edge of the world through the open gate. The frame rate during the drive is reported.

**Playtest:** did it feel like being given your own truck? Was it too slow?

### S4. The first sale and off to work

**The player gets:** the lines lead on: sit down at the wheel, sell the first ingot, pick the family house. The truck leaves, and the game has begun.

**Rules**

- Task lines 9 to 11, each passed over if it is already done. With the first job begun they are over for good.
- The ingot alone brings 10 credits: Sol keeps 3, the player 7. With both parts, by the depot's first prices, 35: Sol keeps 9, the player 26. Its quarter comes off components too (settled 29 December).
- Selling or keeping the motherboard and the compressor is the player's choice. No line tells them to.
- If the kept things leave too little room for the family house, the travel page says so, as always. Whether 37 components fit beside these two was not checked.
- At the first house the ladder's line is shown once (choice 14). What the job still needs is already in the corner.

**Pieces:** reused: the seat, the sell and travel pages, the task line. New: nothing.

**Stays out:** explaining the bill, the tool shop, the cart, throwing or the radio.

**Done when**

1. A check plays from the sheet to the family house: sells only the ingot, sells everything, and sells nothing.
2. Credits, debt and racks are right after each, and after a restart at each step.
3. After the first job has begun no task line is ever shown again. The fridge isn't on the travel page, and the garage is still closed.
4. Both kept parts lie on the rack at the family house and don't count for that job.

**Playtest:** play from the sheet to the first screw of the house, and time it. When did you feel you knew the game?

## Notes for the builder

- **The truck may exist from the start,** parked out of sight beyond the gate. Racks, tool and throwing code expect it to be somewhere, and this is simpler than a game without one.
- One `ScrapLine` owns everything. At the start `town.scrapper` is Sol's, not the truck's, whose machines stay unusable at the depot (`kit` off).
- The depot has no contract running, so its tools are put away and nothing can be carried. The fridge job is the one exception, and needs its contract until the three things are aboard.
- `throwing.yard` is the whole map today. Here it is the work floor until the barrier opens.
- Move the truck as one piece. Ladder, worktable, cart, radio and picture are partly children of the town, not of the truck, and must not stay behind.
- `Scrapper`, `Smelter` and `ScrapTank` already take their place from outside. The smelter faces the inside of the truck today. At Sol's it faces the same way as the rollers.
- `SolBill.customer` is fixed data ("Contractor"). The name comes from the save, and the data stays the default.
- An open sheet must count as an open screen in `main.gd`, or losing the focus pauses behind it.

## What changed from the older rounds

| Older rounds 6 to 8 | Now |
| --- | --- |
| The ingot is handed to the booth | Sold on the screen at the wheel |
| The booth keeps the motherboard and compressor | The player carries them aboard |
| The first ingot is paid in full, the debt starts with the truck | The debt starts with the signature, and Sol takes its quarter (choice 7) |
| Only the truck's rear comes into the yard | All of it stands in the bay |
| The truck also drives in after skipping | Skipping leads straight to the wheel (choice 3) |
| "Press V" was the first task | Not a task |
| The next job is picked at the board | On the travel page |
| Three new save versions | None beyond the depot's |

Everything else in them still holds and is written above.

## Conflicts

The first three are solved in [the depot](depot.md#conflicts).

- **Opening the game.** Signing already makes a save, so the depot opens the game in the bay only once the start is over: see [the save](#what-the-save-needs).
- **Saving during a job.** The depot never writes in the middle of a job. The fridge job writes once when its ingot is ready, so that nobody has to do it twice.
- **Things in the bay.** "Nothing in the bay can be used" and "nothing can be carried" hold on every visit but this first one.
- **Truth on the sheet.** Between S1 and S2 the truck is there from the start. That is why the line about its delivery waits for S2.

## Not in these rounds

- Why the colony failed, or anything about the family in the cab's picture
- A voice, people, or a face on the badge
- Starting a new game from the menu. A new game is a game without a save, as today
- Teaching the cart, throwing, the worktable or the tool shop
- More than one ingot from the fridge, or doing the fridge again
