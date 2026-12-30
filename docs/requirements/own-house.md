# A house of your own

**Status:** draft, 29 December. Waits for the developer's choices. Nothing is built.

**Goal:** the player takes old houses apart for money, buys new parts from Sol with it, and puts them together by hand into one room of
their own. Getting the land ends the demo; the building is in the full game.

Round 3 is Part 4 of the [plan](../ROUNDS.md#next), the end of the demo. The other rounds come after it. It builds on [the Sol base](sol-base.md) (bill, board, booth, save).

## Decided by the developer (29 December)

- Every part of the house is bought new from Sol: "everything, we will dismantle old stuff". Walls, insulation, wood panels, door, windows,
  roof, appliances and furniture. Nothing from the old houses goes into it. (This replaces the first idea of building from kept parts.)
- "yes, add each piece by hand": every piece, walls included. The reverse of taking apart.
- It stands "On its own land", a map of its own, not at the Sol yard.
- "lets make the land free then": the player owes nothing for it.
- "player gets to a rank then will get the land and the demo ends". (This replaces land after the first house, and a demo that ends with the finished room.)
- "A bare steel frame" stands there from the start.
- It starts as "One room", "One room for living": sleeping, cooking and eating in the same room. The frame is that size.
- The appliances in the old houses are rusted.
- The end of the game: "the game ends when the house is done, a short outro with the player in the house and we hear a knock".
- "add minimum req for each room": a room is done when its minimum is met, and the house when all four are.
  The rooms and their minimums below: "Yes, all four".
- Full game only: building the room, the welding torch for more steel, the drone, the cul-de-sac and the paid-off debt.

## Choices

Suggestions, not agreed. Here and in the rounds, where it says booth or board, read the screen at the driver's seat: the yard becomes [the depot](depot.md) (29 December). The first five shape the work most.

| # | Choice | Suggested default | By round |
| --- | --- | --- | --- |
| 1 | How the parts are sold | In packs at the booth, such as one wall or one roof strip, so that nobody buys 59 pieces one by one. Each piece is still put in by hand | 4 |
| 2 | How bought things arrive | They wait on your land, stacked beside the frame. Nothing is hauled in the truck | 4 |
| 3 | How the player gets the free land | Sol gives a plot to everyone who reaches the rank, to bring settlers here. They sign for it at the booth. The debt may be any size | 3 |
| 16 | Which rank gives the land | The rank after the family house is emptied, so that the player has seen a whole home come down first | 3 |
| 5 | How the outro starts | The player brings the radio and the family picture in and switches the lamp on. It turns evening. Then the knock, and black before the door opens: the game never shows who it is | 7 |
| 6 | Size of the frame | 6 x 6 m, 3 m high: one bay of today's steel frame, the size of a bedroom in the family house | 1 |
| 7 | Layers of a wall, from outside in | Steel sheet with 4 bolts, insulation, wood panel with 4 screws | 1 |
| 8 | Wood siding outside | Not needed to finish. Without it the outside is a steel box, and [DIRECTION](../DIRECTION.md) wants homes, not iron-sheet warehouses. The new colony should not look like the old one, so the manager suggests siding in a colour the player picks. Decide on a picture after round 2 | After 2 |
| 9 | The roof | Flat steel plates, which bring the ceiling. The family house's red roof is made for a 12 m deep house and does not fit | 2 |
| 10 | Panels that are a few centimetres too long at a corner | They are trimmed by themselves. Only the kind counts: 1 m, 2 m or with a window | 1 |
| 11 | Screws and bolts | Always there, never counted | 1 |
| 12 | "Home" on the board | A second destination with no job and no minimum, always open once the land is yours | 3 |
| 13 | Selling bought things back | No. A bought piece can only be moved or built in again | 4 |
| 14 | What it all costs, and how it is paid | Credits, not on the bill. Prices are set when money is tuned, so that each contract buys a part of the room you can see | 4, 6 |
| 15 | How far the rust goes | The outside is rusted. Motors, boards and other whole parts inside still work and pay as now | 6 |

**Needs a yes as something new:** putting parts in (1), a second place on the board and a third map (3), building parts and furniture for sale, and a new save version (4, 6), evening light (7).

## Minimum for each room

Agreed on 29 December. Everything on it is already in the library, and the player picks which one and where it goes. More is always welcome.

**Every room:** all outer walls with their three layers, the roof closed, a floor, a door and at least one window.

| Room | Needs at least | When |
| --- | --- | --- |
| **Living room** (the first room) | Something to cook on, a fridge, a counter with a sink, a table, a chair, a lamp. A bed, until there is a bedroom | First |
| **Bathroom** | Toilet, sink, shower | With the torch |
| **Parents' bedroom** | A double bed or two beds, a wardrobe or chest of drawers, a lamp | With the torch |
| **Children's room** | Two beds, a wardrobe or chest of drawers, a toy box, a lamp | With the torch |

**The house is done** when all four rooms are, and four chairs stand at the table, one for each of the family.

- A list by the frame shows what each room still misses. Nothing says who the rooms are for: the list only says "bedroom" and counts beds.
- Taking something out again puts the room back on the list. The ending comes once and is never taken back.
- The three later rooms get their own rounds with the welding torch. They need inner walls and doors, and a frame that can grow.

## Facts from the code

**What today stops this**

- F already shows previews and places sheets, doors, windows, shelves and devices, but they are free, and it refuses to
  start with something in the hands. It saves into the street's layout.
- Wood panels, insulation, siding and the red roof are one switch for a whole house. They can't be put in one by one, and
  F says "Lined walls can't be changed".
- With no contract running, tools and machines do nothing. On your land the tools must work and the machines must not.

**Pieces for one 6 x 6 m room** with one door and one window, counted from the building rules.

| Piece | Size in metres | Room needs |
| --- | --- | --- |
| Steel sheet, one with a window | 1 x 3 | 22 |
| Outer door | 2 wide | 1 |
| Insulation | 1 or 2 x 2.8 | 12 |
| Wood panel | 10 of 2 x 2.84, 1 of 1 m, 1 with a window | 12 |
| Roof plate | 1 x 3 | 12 |
| Bed, cooker, fridge, sink counter, table, chair, lamp | whole | 7 |
| **Total** | | **66** |

Siding would add 8.

- **Work:** 59 pieces and about 160 fasteners: 4 minutes of turning with hand tools, under 1.5 with electric ones. Carrying and
  the ladder come on top. The room may take 20 to 40 minutes (estimate, to be timed).
- **Ladder:** the top bolts and top screws are out of reach from the floor. One ladder spot covers about 3 m of wall. A roof
  plate can't be carried up a ladder, so it is put in from the ground and bolted from above.
- **Money:** a contract of 20 ingots pays 200 credits and Sol keeps 50, so 150 are left for the house and tools. The bill is 750. The land costs nothing.

## Rules for every round

**Putting a piece in**

1. Carry it to the frame. A free place that fits shows a green preview. Press E: the piece hangs there, loose.
2. Hold the right tool on each screw or bolt, for as long as undoing it takes. With the last one it is fixed.
   Insulation has none and is fixed at once.
3. Order: outside in, the exact reverse of taking apart. A piece needs what lies behind it. The insulation waits for its
   steel, the wood panel for its insulation.
4. Wrong place, order or size: the preview is red, one line says why, and the piece stays in the hands.
5. The player picks the metre for the door and each window. A 2 m panel needs two plain sheets behind it, a window panel a window.

**Taking it out**

- A loose piece comes off with E. A fixed one is undone like in any house, outer layer last, and is whole again.
- A tool turns one way until the piece is fully in or fully out. Changing direction takes a new press.
- It never pays. The Recycler, Smelter and Burner stand still on your land, and bought pieces never go to a contract, so nothing can be sold.
- The steel frame can't be cut.

**One owner**

- A bought piece is in the pile on your land or fixed in the room, never both.
- A piece in the hands, on the ground or hanging loose still belongs to the pile. Quitting puts it back there.

**Never stuck**

- Everything the room needs can always be bought, and there is always a contract open to earn it with.
- The offer shows what the room still misses, so credits are not spent on the wrong pack by accident.

**The save**

- The land, the pile (how many of each kind) and the room (each fixed piece and its place; each piece of furniture, its place and
  turn) are in the Sol save, with the credits. One file, so a piece moves from pile to wall in one write.
- Written when something is bought, and on your land each time a piece is fixed, taken out or furniture is set down.
- Quitting halfway through the room loses no piece.
- Each change of format raises the version and sets the old save aside. No migration. The street's layout doesn't change.

## Rounds

| Round | Needs first |
| --- | --- |
| 1, 2 | Nothing. They can be tried before steps 9 and 10 |
| 3 | [The depot](depot.md) with its travel page, and ranks (steps 11 and 12) |
| 4 | Round 3 and the booth |
| 5, 6 | Round 4 |
| 7 | Rounds 1 to 6, the radio that can be carried and the family picture |

### 1. One wall by hand

The cheapest test of whether building is fun. No new map in the game, no saving.

**The player gets:** `tools/Own wall.cmd` opens a yard with a bare 6 x 6 m frame and the 14 pieces of one wall on the ground:
6 sheets, one with a window, 4 insulation and 4 wood panels. They build the wall and can take it out again.

**Pieces:** reused: steel frame, sheets, insulation, wood panels, tools, ladder, the preview colours of F. New: putting a part in,
as one rule for any part of a building.

**For the builder**

- Give each metre its own layers. The single "lining" switch can't stay the only way.
- The order is already in `requires`: a piece can go in once every part that waits for it is in place.
- The wall can start taken apart. A loose part made straight from the library is needed in round 4, and step 10 can use it too.
- Previews own every tool. Start this one with the hand tools, so that the slow case is judged.

**Done when**

1. A check builds the wall and takes it down twice: same 14 pieces, each with one owner, nothing paid.
2. Wrong order, place and size are refused with a reason, and the piece stays in the hands.
3. Any plain sheet fits any plain place.
4. Every fastener is in reach, the top ones from the ladder.
5. Screenshots of each layer, inside and outside, have been looked at. Taking the family house apart works as before.

**Playtest:** did you want to build the second wall? What dragged: carrying, screwing or the ladder?

**Stop:** if it isn't fun, change this round before going on.

### 2. A closed room

**The player gets:** `tools/Own room.cmd`: the same frame with three walls up. They hang the door, build the rest and lay the roof, then
stand inside with the door shut.

**Rules:** the frame stands on a stone base with a wood floor from the start, and both come with the land. No porch
appears by itself. A roof plate is aimed at from below and bolted from above. Nobody can be closed in on the roof.

**Pieces:** reused: round 1, door, roof plates with ceiling, base, floor. New: none. Today the base, ceiling and porch follow from
the "lining" switch.

**Done when**

1. A check closes the room with door and window on different metres, and opens it again.
2. The door swings, and the player can walk in and out and get off the roof.
3. No gaps at corners, ceiling, door or window in screenshots. One from outside helps with choice 8.

**Playtest:** did it feel like a room when the last plate was on? How long did it take?

### 3. Your land

**The player gets:** with the promotion to a certain rank, the booth offers a free plot of land. They sign, it is theirs, and the board gets
"Home". There stand the truck and a bare steel frame. In the demo a closing screen follows, showing what the full game has.

**Rules**

- A notice on the depot's screen shows the land before it can be had. The offer comes with the promotion.
- Signing is one save write: the land is yours. Credits, bill and Sol's share don't change.
- Home has no job, minimum or FINISH. The travel page at the driver's seat leads there and away. The game still opens at the depot.
- Unsold iron stays in the truck, also at Home. The next contract doesn't wait for a sale.

**Pieces:** reused: map data, frame, truck, the depot's screen and its travel page. New: the land as map data, the notice.

**Done when**

1. A check signs once, restarts, and finds the land, with credits and debt unchanged. A second signature is impossible.
2. With all old debt paid, or none, it works the same.
3. The way there and back works, and nothing can be shredded, sold or cut on the land.

**Playtest:** standing at the empty frame, did you want to keep playing?

### 4. Buy it from Sol

**The player gets:** the booth sells what the room is made of: walls, insulation, wood panels, a door, windows and roof plates, new and clean.
What they buy waits on their land, stacked beside the frame.

**Rules**

- Sold once the land is yours, for credits, in the packs of choice 1.
- Buying is one save write: the credits go and the pieces are in the pile, once. Too few credits: the booth says how many are missing.
- The pile gives a loose piece into the hands with E, and takes it back.

**Pieces:** reused: the booth, part art, the save. New: the packs as a list in the library, a loose part made straight from the library, the pile.

**Done when**

1. A check buys each pack, restarts, and counts exactly the pieces and credits.
2. Quitting right before and right after buying never loses or doubles anything.
3. The packs together build the whole room, with no piece missing or left over.
4. A full pile stays tidy and in reach.

**Playtest:** did you take another contract to buy the next wall?

### 5. The room stays built

**The player gets:** they build on their land from their own pile, close the game, and find the room as they left it.

**Rules:** as in "One owner" and "The save". A short list by the frame says what is still missing.

**Pieces:** reused: rounds 1 to 4. New: the room in the save.

**Done when**

1. A check quits after each kind of step, half-screwed too: pile plus room is always the same number.
2. A failed save leaves the piece where it was and says so.

**Playtest:** did you go back to work for a missing piece, and did that feel good?

### 6. Move in

**The player gets:** the Sol booth sells new, clean appliances and furniture. They buy what the living room needs, find it
waiting on their land, and set it down in the room where they like.

**Rules**

- Any bed, any oven (countertop one included), any table or desk, any lamp, and the rest of the living room's minimum. More is welcome and not needed.
- They are carried, turned and set down as now. Bought things are not taken apart and not sold back.
- Buying is one save write: the credits go and the thing is in the pile on the land, once.

**Pieces:** reused: the furniture and appliance libraries, carrying, the booth. New: furniture and appliances for sale; the rusted look
for every appliance in the houses, as one shared finish in the library, with today's clean look kept for the new ones; a lamp that can
be carried whole. Today its shade and stand are separate, it goes dark when lifted, and it can't be set up again.

**Done when:** a check buys, places, moves and reloads one of each, and credits go down once; nothing overlaps a wall or door; the lamp
lights again.

**Playtest:** did you choose where the bed goes, or just drop it? Was the next thing to buy worth another contract?

### 7. The knock

The end of the game. Waits for the playtests of 1 to 6 and choice 5, and for the three later rooms.

**The player gets:** the house is done. Evening, the lamp on, the radio playing low. The player is in their house, and somebody knocks at the door.

**Rules:** short, and without words. Shown once, and that is saved. Afterwards the player may go on working and building.

**New:** evening light (the game has one time of day), the knock, and the outro.

**Done when:** a check reaches it with different doors, windows and furniture, and never without one of the needed things.

**Playtest:** did you know who was at the door?

## Not in these rounds

- Welding, more steel or a second room, the drone, the cul-de-sac, paying off the debt
- Keeping parts or furniture of the old houses for your own, or selling them whole at the booth
- The other new houses beside the plot. They come later, so the land's map leaves room for them. See Neighbours in [ROUNDS](../ROUNDS.md#later-in-no-fixed-order)
- Water, power, plaster, paint, inner walls, a porch, the red roof
- A house that builds itself, or a button that finishes a wall

## Where this meets other documents

- [Sol base](sol-base.md) "Settled" still has the paid debt as the end of the demo. The note at its top corrects that.
