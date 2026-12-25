# Rounds

Each round is one small change the developer can try in 5 to 10 minutes. Keep this page short. When a round
is kept, move it to Done as one line.

## Done

- **Round 1: cleanup and wall shadows.** Removed the old buildings, appliance versions, backpack and refinery,
  save migration and the m12 to m30 tests. Wall sheets now cast shadows, so rooms are enclosed and darker.
  Not yet played or committed when this was written.

## Next

**Goal: a neighborhood.** [Path and rules](requirements/neighborhood.md)

- **Round 2: the empty Family house.** [Requirements](requirements/round-2-family-house.md)
- **Rounds 3 to 5: finish and furnish it.** [Home components](requirements/home-components.md)
- **Round 6: the family photo.** [Requirements](requirements/round-3-family-photo.md)

Build only what a requirements file asks for. If its status is still waiting or draft, get a yes on its choices first.

## Later, in no fixed order

- More of the Marins: height marks, calendar, shoe, plates, Sol notice
- Comfort items to craft for the workshop, which also gives iron a purpose
- **Parked idea: wood and fabric build comfort.** Iron and components make the workshop stronger. Planks and cloth make
  it feel like home: a shelf, a curtain, a better chair, a blanket for the bunk. The player could still burn wood.
  Start small, with planks and two or three comfort items. Until the developer picks this up, wood is only burned
- Rewrite README and DEVELOPMENT.md to match the game

## Open questions for the developer

- Which part is the most fun: taking things apart, hauling, or building up the workshop?
- Should ceramic and glass ever give something back? (Wood and fabric: see the parked idea.)
- Do shadows cost too much? One house view went from 259 to 303 draw calls. Frame rate is unmeasured.
