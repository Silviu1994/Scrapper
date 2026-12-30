# The Sol base: selling and buying between contracts

> **Changed on 29 December:** the demo now ends when the player reaches a certain rank and gets a free piece of land. Paying off the debt (step 17) belongs to the full game and doesn't end it: the game ends when the player's house is done. See Part 4 in [ROUNDS](../ROUNDS.md#next).

> **Also changed on 29 December:** the yard becomes a depot the player only sees from the truck: "a depo but we dont explore it at all, everything is done from the truck via a interface".
> The player goes there "only to sell and buy", and "we can do contract one after another" without a visit, so iron no longer has to be sold before the next contract.
> Still being thought about, not agreed: a contract becomes an order: "the contract will be for iron, steel and compoents, its up to the player from were it takes them".
> See Contracts are orders in [ROUNDS](../ROUNDS.md#later-in-no-fixed-order).
> The walk-in yard, board and booth below are what is built today. **[The depot](depot.md) replaces them:** a loading bay the player can walk in on every visit, no further, with selling, buying, bill
> and travel only on the screen at the driver's seat. Where a later round below says yard, booth or board, read the bay, that screen and its travel page.
> The game still starts at Sol's, with the fridge in that bay. Rounds 6, 7 and 8 are now in [the start of the game](game-start.md). Round 10 is now rounds B2 and B3 of the depot.

**Status:** rounds 1 to 4 are built and kept (28 December). Round 5 is replaced by the [truck workshop](truck-workshop.md).
The other rounds are drafts and wait.

**Goal:** after a contract the player walks up to a Sol booth, turns what they hauled into credits and better tools,
pays off the workshop, rises in rank and picks the next place to work.

This replaces step E of [the neighborhood](neighborhood.md#e-buying-between-contracts). The order of all demo work is in
[ROUNDS](../ROUNDS.md#next).

## Settled (27 December)

The developer's words: "between contract we go to the corporation base, there we can buy  tools and upgraders", "like a
booth", "we can see the whole base in the background but we interact with the booth and also a contract board", "lets add
some kind of rank, the rank decides what type of contract can you take", "we will develop smaller houses or even a
contract with just a car / this matters becasue you may need a specific part that can be found in a specific contract:
car battery", "the first contract will be in the sol yard, a fridge", "this will be some kind of tutorial", "after the
tutorial you would get your workshop and leader" (the ladder), "we start with the two tools", "and also debt, nothing
is free" and "also, i want to have a a card with the name of the scrapper and the title in the workshop".

**The ID badge**

- The player types their name once, at a new game.
- The card is an "ID badge near the steering whell" in the workshop, with the Sol logo, the name and the job title.
- The workshop had no steering wheel, so the developer chose "Add a wheel": the dashboard gets one, and the badge hangs
  beside it.
- The title is the rank, so it changes with each promotion.
- The typed name is also on Sol's bill ("yes, put my name on the bill too").

**The tutorial**

- A new game opens in the Sol yard with the fridge job already running: the fridge stands in front of the player.
- The player has only the slow screwdriver and the slow wrench. No workshop, no ladder.
- Sol's own machines stand in the yard: a Recycler of the same kind as the player's.
- One short task at a time on the screen. It moves on when the player has done it.
- The player carries the ingot to the booth, and that finishes the job. It has no FINISH button.
- Then the gate opens and the workshop drives into the yard and lowers its ramp, with the ladder on it.
- It can be skipped, and skipping gives the workshop and ladder too. Done or skipped, it is gone from the board and
  cannot be repeated. That is saved.
- The board, and selling and buying at the booth, come after the job.

**The debt**

- The workshop is not a gift: the player owes Sol for it.
- At every sale in the booth Sol takes a share for the debt by itself (the example picked was a quarter). The player can
  always pay more. The bill shows what was sold, the share taken and what is left.
- The debt only goes down: no interest, no fees, no game over.
- Paying it off is the end of the demo: the workshop is really the player's, there is a short closing screen, and they
  may keep playing.
- The first bill lists the workshop, the ladder, the radio, the screwdriver and the wrench ("yes, put the tools and
  radio on the bill too"). The player has each from the moment they receive it and never buys it separately; only the
  debt includes them.
- The manager's reading, not confirmed: upgrades are bought with credits, never on credit.

**The base**

- After a contract the player is in a small fenced Sol yard they can walk in. The workshop is parked there and the booth
  is a few steps from the ramp.
- The whole Sol base is visible behind the fence. It is scenery only: big, never entered.
- The yard has two things to use: the **booth** and the **contract board**.

**Money and parts**

- The money is **credits**. Every ingot is paid. A contract states its minimum iron and minimum payment.
- At the booth the player sells iron and parts, and buys tools and upgrades. Upgrades cost credits only, no parts.
- **The booth sells no parts.** Every part the player needs comes from a contract.
- Nothing is bought during a contract.
- Credits, the debt, upgrades, kept parts and rank survive closing the game, in their own small save file, never in the
  map layout. A half-emptied house does not.

**Contracts and ranks**

- A contract is a **place** with its own contents. The board shows what can be found there, such as a car battery.
- Rank rises with all the iron ever sold to Sol. It never falls.
- Ranks are Sol job titles in dry company language, such as Trainee, Salvager, Senior Salvager, Foreman.
- Ranks open different places: smaller houses, a car contract, the family house, and the cul-de-sac last.
- The board shows the rank, how much iron is missing to the next, and the locked contracts with the rank they need.

**Tools**

- After the tutorial: the slow screwdriver, the slow wrench, the ladder and the radio in the workshop.
- For sale: electric screwdriver, electric wrench (the ratchet wrench disappears), the cutter for the steel frame,
  workshop upgrades, and later the drone frame.
- The Workbench goes (28 December). Workshop upgrades are the three sizes of the [truck workshop](truck-workshop.md);
  [the drone](drone.md) is built in the bay of the medium one.
- Prices, speeds, the debt, the share, rank thresholds and payments: first values are ours, tuned by playing.

## Places

| Place | Known | Open |
| --- | --- | --- |
| The depot's bay: the fridge job | The tutorial, once. One refrigerator, minimum 1 iron and its 2 components (our suggestion), two slow tools, Sol's Recycler. Before any rank | See [the start of the game](game-start.md#choices) |
| Small house | Smaller than the family house, built from the same libraries | Its rooms, contents, minimum iron, rank, and how many there are |
| Car contract | Only a car, or cars. The car battery is found there. Today's car gives about 2 ingots; "we will update the car or have more cars, dont worry about that" | Its rank. The minimum waits for the cars |
| Family house | Today's street. Minimum 20 ingots | Its rank, and whether its car stays (open choice 4) |
| Cul-de-sac | Four houses, the top rank, built last. [Map](neighborhood.md#map-2-the-cul-de-sac) | Its minimum |

**55 ingots is the most any contract can melt** (checked in `scripts/factory/scrap_line.gd`): the rack holds 54, one more
can be in the tray or the hands, and the furnace then stays dark. No place may ask for more.

## First values for the debt

Ours, not questions: 10 credits an ingot, Sol's share a quarter, a debt of **750 credits**. With these the share alone
pays it off in about 15 contracts of 20 ingots, or 8 contracts of 40. Paying everything extra, about 4 contracts of 20,
if nothing else is bought. This number sets how long the demo is, so it is tuned again when new places arrive.

## Open choices

In order of how much they change the building. The defaults are suggestions.

| # | Choice | Suggested default |
| --- | --- | --- |
| 1 | The fridge's motherboard and compressor, with no rack to put them on | Settled 29 December: the player carries them aboard, to sell or keep. [The start](game-start.md) |
| 2 | Which small contract comes first | A small house. Today's car alone gives too little iron |
| 3 | Which place belongs to which rank | The first is small: Trainee small house, Salvager car contract, Senior Salvager family house, Foreman cul-de-sac |
| 4 | The family house has a car today, so car batteries are found there too | The car leaves the family house once the car contract exists |
| 5 | Loose whole parts and loose scrap when FINISH is pressed | Kept: parts on the component rack and the one in hand. Everything else stays behind. The FINISH question says how many parts stay |
| 6 | Where kept parts are during the next contract | On the component rack, placed there by the game |
| 7 | Do sold parts pay Sol's share too | Settled 29 December: yes, on everything |
| 8 | When the debt starts, once the tutorial exists | Replaced: with the signature, and Sol takes its quarter of the first sale. [The start](game-start.md#choices), choice 7 |
| 9 | When the drone frame goes on sale | Settled 29 December: with the medium truck, in the full game. [The drone](drone.md) |
| 14 | The wording of the tutorial's tasks | Replaced: [the task lines](game-start.md#the-task-lines) |
| 15 | The wording of the bill and the closing screen | Short, dry company language. Written when built |
| 16 | How the tutorial is skipped | Replaced: "Skip the start" in the Esc menu. [The start](game-start.md#quitting-and-skipping) |
| 17 | Where the player learns the ladder | One line the first time something is out of reach, at the family house. Now in [the start](game-start.md#choices), choice 14 |
| 18 | Trying later rounds without emptying a house first | `tools/Sol base.cmd` brings made-up ingots and parts, and never touches your save |
| 19 | Can an earlier place still be taken | Yes, every unlocked one. Never the tutorial |
| 20 | Who is in the booth | A machine: a lit window with a Sol screen, nobody there |
| 22 | "Wreck salvage I", which does nothing | Settled 28 December: it goes with the Workbench |
| 23 | The radio in the parked workshop | It plays and can be switched there too |
| 24 | How the name is changed later | Press E on the badge and sign again, at the depot only. Now in [the start](game-start.md#choices), choice 10 |
| 25 | The name when nothing is typed, and when it is asked | "Contractor". Signed on the contract sheet that opens a new game. Now in [the start](game-start.md#the-name) |

## Needs a yes

Round 1 has its yes, including the second place in the game and the closing screen going away. Still to ask:

- **New systems:** tutorial tasks on the screen (round 6), places as data with their own layout files (round 11) and
  ranks (round 12).
- **Save file:** new, for credits, the debt, upgrades, kept parts, unsold ingots, iron sold and the tutorial. The map
  layout version does not change.
- **Economy:** credits, prices, payments, the debt and Sol's share, upgrades without iron or parts.
- **Library pieces:** booth, two electric tools, a Recycler that stands on its own, a yard gate, a steering wheel, the ID badge and its name
  form, the first small place.

## Rounds

The numbers match the plan in [ROUNDS](../ROUNDS.md#next). Each round works on its own and can be kept if the later
ones are dropped. Each new piece is shown once in the testing mode and gets its line in `tests/affected.ps1`.

### 1. The Sol yard and the contract board

**Built and kept** (27 December).

**The player gets:** press FINISH, confirm, and stand in a Sol yard in front of the workshop, with the base behind the
fence. The workshop is backed into the open gate: rear and ramp inside, body outside. The Recycler, Burner, service
bench and ladder are not in the yard. The contract board starts the house again.

**Rules**

- The FINISH question stays, with "End contract" and "Keep going". The closing screen goes; Quit is in the Esc menu.
- The board shows "one house, 20 iron". Contracts are a list in data; one entry now.
- The yard is a map made of data: where the workshop, fence, booth spot, board and scenery stand. No one-off scene.
- Nothing is carried into the yard: hands are empty. Plot editor, fitting and dismantling are off there.
- Starting a contract gives a fresh street from the saved layout, which is only read.
- Nothing is saved yet. Ingots are not kept, as today.
- `tools/Sol base.cmd` opens straight in the yard, like the other previews in `tools/`, without touching the save.

**Pieces**

- Reused: the workshop (`mobile_factory`), the ground, sky and dust, the board fence, the scenery shapes of
  `scripts/sites/industrial_horizon.gd` (towers, conveyors, stacks, tanks).
- New: contract board, Sol base scenery placed from those shapes, base map data, contract list (today
  `data/contract.tres` holds one minimum).
- Scenery is cheap: merged meshes, shared materials, no shadows, no collision. The laptop runs on its weaker card.
- The yard fence is listed span by span in `plot_yard.gd` today; its size has to come from data. Round 7 needs a gate
  in it.

**Done when**

1. FINISH leads to the yard, and the board leads back to a fresh street.
2. The player cannot leave the yard or walk to the scenery.
3. The workshop in the yard is the same one, not a copy made for this place.
4. `tools/Sol base.cmd` opens in the yard.
5. Draw calls and frame rate of the yard are measured and reported, and screenshots have been looked at.

**Playtest:** does it feel like coming back to a company base?

### 2. The booth buys your iron

**Built and kept** (28 December). The booth stands by the north fence, near the ramp. Until the Workbench goes (truck round 1), ingots spent at the
Workbench are not sold, so a contract can pay less than the board's minimum.

**The player gets:** a Sol booth in the yard. It shows how many ingots you brought and what they are worth. One button
sells them, and your credits are still there tomorrow.

**Rules**

- FINISH counts every ingot: on the rack, in the tray and in the hands. An ingot still melting counts too.
- Scrap in the furnace short of 100, loads in the Recycler, loose scrap and carried loads are not paid and stay behind.
- One ingot, one price, set in the contract's data. The board shows the minimum payment: the minimum times that price.
- The booth also shows the last result: iron melted and iron above the contract.
- A contract is finished only when its iron is sold at the booth. Until then the board stays dark, says so and gives no
  new contract ("you cannot take another contract untill you finish the current one", 27 Dec).
- With a save, the game opens in the Sol yard. With none, it opens at the house, until the tutorial exists.
- Save file, written in one piece (a temporary file, then renamed): at FINISH, and after each sale or purchase.
- FINISH saves before the yard loads. If saving fails, the contract stays open and says so.
- A sale removes the ingots and adds the credits in the same write, so nothing is paid twice or lost.
- Quitting or crashing during a contract saves nothing: that contract's ingots are lost and earlier credits stay.
  Quitting at the base loses nothing.
- An unreadable save is left alone and reported; an older version is set aside. No migration.
- Tests use their own temporary file.

**Pieces**

- Reused: ingot art, the safe write of `plot_layout.gd`, the screen style of the upgrade panel.
- New: booth, booth screen, the save.

**Done when**

1. A check shows each ingot paid exactly once, from rack, tray, hands and a melt in progress.
2. A check closes and reopens at each step: credits and unsold ingots match.
3. Pressing sell twice, or FINISH twice, pays once.
4. The next contract starts with an empty iron rack.
5. The map layout file is unchanged.

**Playtest:** was it worth melting more than 20?

### 3. The bill

**Built and kept** (28 December). The bill is a second page of the booth's screen; prices and share are in
`data/sol_bill.tres`.

**The player gets:** a bill from Sol. Each sale shows what was sold, Sol's share and what is still owed for the
workshop. The player can pay more.

**Rules**

- The debt starts with a new save. The tutorial (round 6) later decides the exact moment (open choice 8).
- The bill is made out to a name. Until the player can type one (round 8), it shows the same dry default as an empty
  name (open choice 25).
- The bill lists the workshop (600), the ladder (50), the radio (40), the screwdriver (30) and the wrench (30), 750 in all. All are already the player's to
  use: nothing on it is bought again or locked until paid.
- Sale, share, payment and debt change in the same write.
- The share is in whole credits, rounded up, and never more than is still owed.
- Paying extra: minus and plus set the amount in steps of 10, up to what the player has and owes, then Pay.
- The debt only goes down. No interest, no fees, no game over.
- Iron counted for rank is all the iron sold, not what is left after the share.
- The board shows "Minimum payment 200 credits" and under it "Sol keeps 50 for your debt". With the debt paid, the second
  line goes.
- Nothing is bought on credit.
- At zero the bill says paid and Sol takes nothing more. The closing screen is round 17.
- Needs a new save version: a save from round 2 is set aside.

**Pieces:** reused: booth screen, save. New: the bill.

**Done when**

1. A check covers a sale with the share, extra payment and the last payment, which takes only what is owed.
2. After a restart, credits and debt match, at every step.
3. The debt never rises and never goes below zero.

**Playtest:** did the share feel fair? Did you pay extra?

### 4. Slow hand tools and the tool shop

**Built and kept** (28 December). Prices and times are in `data/upgrades` and `data/line.tres`.

**The player gets:** a screwdriver and a wrench that are slower, and a booth that sells the electric screwdriver, the
electric wrench and the cutter.

**Rules**

- A first start has screwdriver, wrench, ladder and radio. Nothing else. (Round 6 moves ladder and radio to the end of
  the tutorial.)
- First values per fastener: hand screwdriver and hand wrench 1.5 s, electric 0.5 s. The cutter stays 1.0 s.
- The ratchet wrench is removed. Each electric tool takes its hand tool's place, on the same key. No charging.
- First prices: electric screwdriver 250, electric wrench 250, cutter 400.
- Look: chunky cordless tools in Sol cream, dark steel and orange, battery under the grip. The screwdriver has a thin bit,
  the wrench a big round socket.
- A steel joint without the cutter refuses and says it is sold at the Sol booth.
- The Workbench stops offering the ratchet and the cutter. It keeps selling Shredder I and Smelter I until it goes
  (truck round 1).
- Each tool is bought once, saved at once, and is in the workshop on the next contract.

**Pieces**

- Reused: booth screen, upgrade data (`data/upgrades`), the hand tool models.
- New: electric screwdriver and electric wrench models.
- Note: today one number (`seconds_per_bolt`) times screws, bolts and cuts. Each tool needs its own. Because the
  ratchet is free and Auto picks it, bolts take 0.5 s today, so they become three times slower.

**Done when**

1. A check covers each tool's time, owned and not owned.
2. A steel joint refuses without the cutter and can be cut after buying it.
3. Too few credits: the button is dark and says how many are missing.
4. Nothing about the ratchet is left in game or code.
5. Screenshots of both electric tools in hand have been looked at.

**Playtest:** are the hand tools slow enough to want the electric ones, without being a chore?

### 5. Recycler upgrades at the booth

**Replaced** on 28 December by the [truck workshop](truck-workshop.md): do not build this round. Shredder I, Smelter I and
"Wreck salvage I" go with the Workbench.

**The player gets:** Shredder I and Smelter I for credits at the booth. The Workbench shows what you own.

**Rules**

- No upgrade takes iron or parts. The code that takes parts and shows them installed in the workshop goes.
- The Workbench sells nothing. During a contract and at the base it gives no purchase.
- "Wreck salvage I" goes (open choice 22).

**Pieces:** reused: booth screen, the two upgrades, the Workbench. New: none.

**Done when**

1. A check buys each, and the next contract shreds or smelts twice as fast.
2. No purchase changes the parts or ingots.
3. The Workbench lists exactly what is owned.

**Playtest:** which did you buy first, a tool or a machine, and why?

### 6. The fridge job (tutorial)

**Replaced** on 29 December by [the start of the game](game-start.md#s2-the-demo-job): do not build this round.

**The player gets:** a new game starts in the Sol yard in front of a fridge. One task at a time teaches them to take it
apart, melt it and hand the ingot to the booth. Then the workshop is theirs, on a bill.

**Why the fridge works** (from `data/objects/refrigerator.tres`): screws and bolts, parts that block others, 115 scrap,
which is exactly one ingot, and a motherboard and a compressor that stay whole. It is all metal, so there is no waste
and no Burner. It needs no ladder, since appliances are always in reach.

**Tasks** (a proposal; the wording is open). The one shown is the first that is not done yet.

| Task on screen | Done when |
| --- | --- |
| "Press V to see what your tool can undo." | The view is switched on |
| "Unscrew a panel with the screwdriver." | One panel is free |
| "Unbolt a door with the wrench." | One door is free |
| "Take off the back to reach the compressor." | The back panel is off |
| "Pick up a loose part and carry it." | Something is picked up |
| "Feed the metal to the Recycler." | A load is shredded |
| "Take the motherboard out whole." | The board is off the fridge |
| "Press CAST when it lights." | The ingot is cast. Needs 100 scrap |
| "Take the ingot." | It is in hand |
| "Carry it to the booth." | The booth has it |
| "Pick your next job at the board." (after the workshop arrives) | A contract is started |

**Rules**

- A task already done when its turn comes is passed over, so any order works. It is judged by what has happened, not by
  when.
- Handing over the ingot finishes the job, even with tasks left. The rest of the fridge is cleared away.
- Nothing needed can be destroyed. The Recycler refuses the motherboard and compressor. Metal loads only go into it,
  where they count, and nothing can be put outside the fence. Only 15 scrap is spare, so no load may vanish.
- Melting nothing: the job waits. The only other way out is to skip.
- The ingot can be in the hands or back in the tray. There is nowhere else to store it. With it in hand, no tool works,
  as today.
- Quitting halfway saves nothing: the job starts again from the first task with a whole fridge.
- One write holds the payment, the iron sold, "job done", "workshop received" and the debt. It is paid once.
- Skipping asks once, then writes "skipped", "workshop received" and the debt in one write. Nothing is paid.
- A skipped or finished job is never offered again.
- The first house contract says one line when FINISH lights, because the tutorial has no FINISH.
- The board stays dark and the booth only takes the ingot until the job is over.

**Pieces**

- Reused: the yard, the booth, the refrigerator, the two slow tools, mechanic view, the Recycler and its button.
- New: the task list on screen; a Recycler that stands without the workshop. Today the workshop carries the racks,
  Burner, bench and ladder, and the code that sets up salvage expects it to be there.
- Without the workshop there is no rack, Burner or radio.
- Until round 7, the workshop simply stands there after a short dark moment, with the ladder.
- Needs a new save version: an older save is set aside.
- Task wording names no number keys, because Auto and the tool slots change in round 13.

**Done when**

1. A check does the job in the listed order and in a different one, and reaches the workshop both times.
2. A check quits before and after handing in: before, the job starts again; after, it never appears.
3. Skipping gives the workshop and ladder and pays nothing.
4. The ingot is paid once.
5. With only the two tools, every part of the fridge comes off.

**Playtest:** give it to someone new. Where did they stop and not know what to do?

### 7. The workshop drives in

**Dropped** on 30 December, the truck is there from [the start of the game](game-start.md#the-course): do not build this round.

**The player gets:** the gate opens, the workshop backs into it and lowers its ramp. Only its rear comes into the yard, as
in round 1. The ladder is on it, and is not set up in the yard. It is the [truck](truck-workshop.md) in its small size.

**Rules**

- It ends exactly where round 6 puts it. Quitting while it drives loses nothing: it is already saved.
- It never drives into the player. It plays after finishing and after skipping.

**Pieces:** reused: the workshop, the ladder. New: the gate, a driving workshop, a ramp that lowers.

**Done when**

1. A check finds the workshop, ramp and ladder usable after the drive, in the same place as without it.
2. The player cannot get under it or through the gate.
3. Screenshots and the frame rate have been looked at.

**Playtest:** did it feel like being given your workshop?

### 8. The ID badge

**Replaced** on 29 December by [the start of the game](game-start.md#s1-sign-here): do not build this round.

**The player gets:** they sign their name at a new game. The workshop's dashboard has a steering wheel, and beside it
hangs a Sol ID badge with the logo, that name and their job title. Sol's bill now carries the name too.

**The wheel and the badge**

Since 28 December the dashboard is in the [truck's](truck-workshop.md) cabin, and the wheel is built with the truck
(its round 1). This round then adds only the badge and the name. Where the wheel and badge fit is checked again in the
new cabin.

- The wheel is a new library piece on the dashboard (`scripts/factory/cabin.gd`). It is scenery: it cannot be steered or
  taken.
- It covers neither the screen, the dials nor the levers. By the code, the room for it is under the front edge of the
  dashboard, in the middle, between the two sets of floor plates. It may hide part of the Sol logo there. Not yet looked
  at in the game.
- The badge hangs beside the wheel and can be read from where the player stands.
- The car's wheel is drawn inside the car's art (`scripts/vehicles/car_inside_art.gd`). The library piece takes its
  shape from there, so there are not two different wheels.
- It is in this round and not in round 7: the workshop's arrival does not need the player to see the cabin, and the wheel
  is there for the badge.

**Rules**

- The name replaces the default on the bill as well as on the badge.
- The name is asked before the first task of the fridge job (open choice 25), and saved when signed. A game that already
  has a save without a name is asked once at the next start.
- At most 20 characters: letters, including accented ones, spaces, hyphens and apostrophes. Spaces at the ends are cut.
- Nothing typed gives the default name (open choice 25).
- While the form is open, typed letters do nothing in the game: V, E and the rest only type.
- The title is **Trainee** until ranks are built. Round 12 only has to change it.
- The name and title are on the badge, not in the map layout. Needs a new save version.
- Quitting halfway through the fridge job still starts the job again, but the name is kept.

**Letters such as ș, ț, ă, â, î.** The project ships no font files. The screens use the Windows fonts Bahnschrift, then
Arial. Text on objects, as the badge would be, uses Godot's built-in font. Whether each has these letters was **not
checked**: it is part of "done when". A letter a font lacks means shipping a font that has it, which needs a yes.

**Pieces:** reused: the Sol logo (`Sol.badge` in `washer_casing.gd`), the text labels, the save. New: the steering wheel
and the ID badge as library pieces, and the name form.

**Done when**

1. A screenshot shows the wheel with the screen, dials and levers fully visible.
2. A check signs a name with ș, ț, ă, â and î, restarts, and reads it back, on the badge and the bill.
3. A check shows every one of those letters, capitals too, exists in the badge's font and the screen font.
4. Empty, too long and disallowed input behave as above.
5. A screenshot shows the badge readable, with the longest name, from where the player stands.

**Playtest:** did you notice your badge, and did it feel like yours?

**Stop here:** the developer plays the loop and the tutorial, and prices, speeds, debt and share are tuned.

### 9. Components storage

Its own file: [Components storage](components-storage.md). It comes before parts are kept, because they lie on that rack.

### 10. Keep your parts, and sell them

**Replaced** on 29 December by rounds [B2](depot.md#b2-your-parts-stay-yours) and [B3](depot.md#b3-sell-your-components) of the depot: do not build this round.

**The player gets:** the motors, boards and other whole parts you racked are still there after closing the game, and the
booth buys them.

**Rules**

- At FINISH the saved parts become what is on the component rack plus a whole part in hand (open choice 5). Mounted
  parts, loose parts and whole objects stay behind.
- The save holds how many of each kind, not where they lay. They are put back on the rack at the next contract.
- A sold part is gone from the rack and the save in the same write.
- The save changes only at FINISH and at the booth, so quitting mid-contract brings back the parts you started with,
  once.
- A part left lying around on the next contract and not racked at FINISH is lost.
- A sold part pays Sol's share (open choice 7). It does not count towards rank.
- The fridge's motherboard and compressor follow open choice 1.
- The kinds, from the libraries: compressor, gas burner, pump, water pump, heat pump, heating element, magnetron,
  motherboard, electric motor, transformer, battery pack, charger, cooling fan, drive unit, driving computer.

**Pieces**

- Reused: component and vehicle part libraries and their art, `workshop_slots.gd`, booth screen.
- New: a loose part made straight from a library entry, with no appliance or car around it. Today a part only exists
  as part of a placed object, so this is the main work.

**Done when**

1. A check keeps parts over two contracts and a restart: same kinds and numbers, each with one owner.
2. A sold part never comes back.
3. Every kind can be kept, shown on the rack and picked up.

**Playtest:** did you start saving parts, or sell them all?

### 11. The first small contract

**The player gets:** another contract on the board, a small house or a car (open choice 2). The board shows what can be
found at each place.

**Rules**

- A place is data: its plot, where the workshop stands, what stands there, its minimum iron, its price and its own
  saved layout. Today the street is built in code.
- "Can be found" is read from what stands at the place, so it cannot be wrong.
- The minimum follows the [job minimum](job-minimum.md), which replaces the 20. No minimum above 55.
- The place as data is first built for [the truck garage](truck-garage.md#a6-the-garage-as-a-place). This round then adds only the small place.

**Pieces:** reused: room, object and vehicle libraries, contract board, contract list. New: the place as data, and the
small place itself.

**Done when**

1. A check starts each place from the board and saves one layout without touching the other.
2. Each lights FINISH at its own minimum and pays its own price.
3. The list on the board matches the parts actually there.

**Playtest:** did you pick the place for what you could find in it?

### 12. Ranks open places

**The player gets:** a Sol job title that rises as they sell iron, on the board and the ID badge, and places that open
with it. It needs round 11: with one place there is nothing to open.

**Rules**

- Only selling an ingot raises rank, once per ingot, in the same write as the sale. Unsold ingots do not count yet.
- Selling parts, and buying anything, leaves rank alone.
- The board shows the rank, the iron missing to the next, and every contract: open ones can be started, locked ones
  show the rank they need.
- Ranks, their thresholds and the place each opens are lists in data.

**Pieces:** reused: contract board, booth, save. New: the rank list.

**Done when**

1. A check shows rank rising exactly at each threshold, once per ingot sold, and unchanged by parts.
2. Rank and iron sold are the same after a restart.
3. A locked contract cannot be started.

**Playtest:** did you want the next title?

**Stop here:** play, and tune.

### 17. The debt is paid: end of the demo

**The player gets:** the last payment, a short closing screen that says the workshop is theirs, and the game goes on.

**Rules**

- It happens at the booth, whether the share or an extra payment clears the debt.
- It is shown once, and that is saved. Afterwards nothing is taken from sales.
- The debt is tuned again first, with all places and the drone in the game.

**Pieces:** reused: the bill, the screen style. New: the closing screen.

**Done when**

1. A check pays off both ways and sees the screen once, also after a restart.
2. Contracts, board and booth still work afterwards.

**Playtest:** did it feel like an ending? Did you want to go on?

## Later

- A further small house or car contract, once the first one is played
- The drone frame for sale, and building it in the [truck's](truck-workshop.md) drone bay: [the drone](drone.md)

## Not in these rounds

- Selling parts to the player
- Interest, fees, loans for upgrades or any way to lose
- The cul-de-sac
- The drone
- People, dialogue or story at the base
- Teaching the ladder, beyond open choice 17
- Removing Auto mode ([mechanic view](mechanic-view.md), round 3)
- Saving a half-emptied house

## Where this meets earlier documents

- [Mechanic view](mechanic-view.md), choice F, has the ratchet replacing the wrench: it is now the electric wrench.
  Its line "Upgrades, their prices and what they unlock stay the same" no longer holds after rounds 4 and 5.
- [Components storage](components-storage.md), "Done when" 6 ("Upgrades still find their parts on the rack"), no longer
  applies: after round 5 upgrades take no parts.
- The neighborhood's step A offers two maps at the start. The contract board replaces that choice.
- The neighborhood's drone steps ended the demo. [The drone](drone.md) belongs to the full game now (29 December).
