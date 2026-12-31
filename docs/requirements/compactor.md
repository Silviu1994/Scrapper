# The compactor

**Status:** agreed on 30 December ("lets go with the compactor, blocks drop in a bin"). C1 is built and kept (30 December), C2 kept (31 December).

**Goal:** one machine takes everything that isn't metal and presses it into blocks. It replaces the Burner.

The developer's words, 30 December: "the design must fit the workshop", "the open fire dosent make sense", "it dosent
have to be a burnner", "there is no limit to the bin". The Burner drawer tried that day was "soo small" and has been taken out again.

## Settled

- A **compactor** takes wood, fabric, ceramic, glass and rubber. Metal still goes to the Recycler.
- A ram presses each load, and a block drops into a **bin**.
- The bin **has no limit**. It never refuses a load and never has to be emptied by hand. Sol empties it when the player leaves.
- Blocks pay nothing and are not carried. No change to the economy.
- It looks like part of the workshop, and takes big loads.

## Choices

The defaults are suggestions, not yet picked.

| # | Choice | Suggested default |
| --- | --- | --- |
| 1 | Where it goes | Where the Burner stands now, by the ramp |
| 2 | How it is fed | A wide hatch: put a load in with E, or throw it in |
| 3 | How big the mouth is | As wide as the spot allows, towards 2 m for a wall panel. Not measured yet |
| 4 | Does it need a button | No. It is always ready, and nothing has to be stowed before leaving |
| 5 | What the block shows | Colours of what went in |

## C1. The compactor

C1 | Verified | Claude | master, uncommitted | compactor 30/30, throwing 243/243, ramp 47/47, empty_plot 65/65 | Kept by the developer

**The player gets:** a heavy press in the workshop's paint in place of the Burner box by the ramp. A load goes in, the ram comes down
with a crunch, and a block drops into the bin.

**Pieces:** reused: the Burner's waste and throwing rules, the truck's finish. New: the compactor, its ram, the bin and
block, the sound. The old Burner box (`waste_station.gd`) is deleted.

**Rules**

- A part is taken exactly once and pays nothing.
- A component can't be compacted.
- A load put in while the ram is moving waits and goes with the next stroke. None is ever refused.
- The machine never presses the player.

**Done when**

1. A check feeds it each of the five materials, by hand and by throwing, and each part is gone once.
2. A check refuses metal and components, and they stay with the player.
3. A check feeds it a hundred loads in a row and none is refused for room.
4. The largest load it has to take looks right going in.
5. Pictures whole, pressing and with a block in the bin have been looked at.

**Playtest:** is feeding it satisfying, and does it look like part of the truck?

## C2. Wheels, on the truck's side

C2 | Verified | Claude | master, aee2d27 | compactor 38/38, demo_job 283/283, throwing, ramp, depot, lift, empty_plot pass | Kept by the developer

The developer's words, 30 December: "the burner should be on the side of the workshop and hav wheels", "compactor not burner".
Picked: pushed like the cart, parked on the side away from the house.

- The compactor parks beside the far side of the truck, its handle towards the ramp. It no longer stands by the ramp.
- **E** with empty hands takes hold or lets go. It rolls like the cart, only on flat ground outside.
- Let go near its place and it latches on. Ending a job brings it back by itself.
