# The job minimum

**Status:** agreed on 29 December ("Yes, build it"). Nothing is built. Starts as soon as the cab doors are done.

**Goal:** the player knows what a place holds, and may leave once enough of it is in the truck.

The developer's words: "yes, finish the job first then leave here we need to have a minimum required to end the task", "all the
components and half of the iron or something like this", "each job will tell you want the full yield is".

## The rule

- A job is done when **every component** of the place is on the parts rack and **half of its iron** is melted.
- Both numbers are worked out from what stands in the place when the job starts, so an edited plot and a generated job get theirs
  too. They stay the same until the job ends. The share, one half, is one number in the contract's data. Halves round down.
  Only the [fridge job](game-start.md#the-job-minimum-here) at the start asks for the whole, because half of one ingot is zero.
- The iron asked for is never more than the ingot rack holds (54 today), so a very big plot can still be finished.
- While a job runs, nothing that holds components can be removed with the plot tools.
- **Component:** any part that comes off whole, as the parts rack takes it.
- **Iron:** all metal scrap in the place, divided by one ingot's scrap, rounded down. The steel frame of a house is left out ("we will not be able to
  cut the frame of the house for now").
- A component counts "On the truck's rack" (29 December). In the hands or on the cart it doesn't count yet. Taking one off the rack takes it off the count.
- **Sol pays for each component** ("Yes, pay for each", 29 December). The prices are open.
- They are sold at the depot, on a screen: "we will have a interface for selling", "we will have a list with all our parts" (29 December).
  A part can also be kept: "Yes, keep some". So each kind sells on its own, and kept parts are back on the rack at the next job. Those are rounds
  [B2](depot.md#b2-your-parts-stay-yours) and [B3](depot.md#b3-sell-your-components) of the depot, after the minimum.
  Kept parts are for "Orders from Sol" and "drone slots": see [ROUNDS](../ROUNDS.md#later-in-no-fixed-order).
- At the minimum the player may leave or stay, as today. Finishing still happens at the workshop.

Counted on the starting street: 703 parts, 37 components, 91 iron. The minimum is 37 and 45. All 37 fit on today's parts rack.

## What the player sees

- **Before the job:** every kind of component with its number ("show every kind of component before taking the job", 29 December), the full iron, and
  what is needed: "Bring all components and 45 iron". On today's board first, in the travel menu once that exists.
  On the starting street: 12 motherboards, 6 heating elements, 4 electric motors, 3 pumps, 3 battery packs, 2 compressors, and one each of transformer,
  magnetron, gas burner, charger, drive unit, cooling fan and driving computer.
- **During it:** the corner shows "Components 12 / 37" and "Iron 8 / 45".
- **FINISH** stays dark until both are met. Pressed too early, it says what is missing, by kind: "Still to bring: 2 motherboards, 1 pump, 12 iron".
- **When both are met:** one message, once. If a component is taken off the rack, FINISH goes dark again.
- **The question at the end** shows both counts and the full yield, so the player sees what they leave behind.

## Not part of this

The selling screen and the money for components (the next round), keeping parts, the travel menu, orders for iron or steel (not settled), melting speed and storage.

## Done when

1. The numbers above appear on the board, in the corner and in the question, and match a count of the place.
2. With all components and 44 iron, or 45 iron and 36 components, FINISH is dark. With both it lights.
3. Taking a component off the rack and putting it back changes the count both ways.
4. A plot edited by the player gets its own numbers. An empty plot doesn't break the game.
5. No component can be lost, burned, shredded or thrown out of reach, so every job can be finished.
6. The payment, the sale and Sol's save work as before. The save's format doesn't change.

## Open

- **Prices** of the components. First values are ours, tuned by playing: [the list](depot.md#first-prices).
- **Kept parts and the minimum.** Suggested: only components from this place count, never ones kept from an earlier job.
- **Full rack.** Kept parts take room that the next job's components need, and all of those must fit. Suggested: say so before the job is taken.
- **Length.** One ingot takes 60 s in the small truck, one at a time, so 45 iron is at least 45 minutes. Play it, then change the share, the melting
  time or the size of the first jobs.
- **Room.** The iron rack holds 54, so the whole 91 doesn't fit in the small truck.
