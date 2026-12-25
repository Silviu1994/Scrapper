# Rounds

Each round is one small change the developer can try in 5 to 10 minutes. Keep this page short. When a round
is kept, move it to Done as one line.

## Done

- **Round 1: cleanup and wall shadows.** Removed the old buildings, appliance versions, backpack and refinery,
  save migration and the m12 to m30 tests. Wall sheets now cast shadows, so rooms are enclosed and darker.
- **Round 2: an empty plot.** Removed First Block, its saves, vehicles, street objects, old furniture and equipment, and
  the Small house with its bathroom. The plot starts empty. Steel frames, roads, shelves and the seven Sol
  appliances remain, all on the component library.

## Next

The developer cares most about the component library now, so ask what comes first. The neighborhood below was planned
before the plot was cleared. It counted on the Small house, its bathroom and First Block, which are gone.

**Goal: a neighborhood.** [Path and rules](requirements/neighborhood.md)

- **The empty Family house.** [Requirements](requirements/round-2-family-house.md)
- **Finish and furnish it.** [Home components](requirements/home-components.md)
- **The family photo.** [Requirements](requirements/round-3-family-photo.md)

Build only what a requirements file asks for. If its status is still waiting or draft, get a yes on its choices first.

## Later, in no fixed order

- More of the Marins: height marks, calendar, shoe, plates, Sol notice
- Comfort items to craft for the workshop, which also gives iron a purpose
- **Parked idea: wood and fabric build comfort.** Iron and components make the workshop stronger. Planks and cloth make
  it feel like home: a shelf, a curtain, a better chair, a blanket for the bunk. The player could still burn wood.
  Start small, with planks and two or three comfort items. Until the developer picks this up, wood is only burned
- Rewrite README and DEVELOPMENT.md to match the game

## Open questions for the developer

- "Wreck salvage I" costs 20 iron, a motor and a motherboard, and does nothing now that there are no wrecks. Remove it or
  give it a new job? The same goes for tool 3, the powered cutter: only its plasma mode (5) has something to cut.
- Nothing gives wood or ceramic any more. Keep the Wood burner and Rubble bin for later?
- Which part is the most fun: taking things apart, hauling, or building up the workshop?
- Should ceramic and glass ever give something back? (Wood and fabric: see the parked idea.)
- Do shadows cost too much? One house view went from 259 to 303 draw calls. Frame rate is unmeasured.
