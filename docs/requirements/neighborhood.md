# Goal: a neighborhood

A small street of family homes that the player empties, house by house, while the workshop fills with what they kept.

Everything built from now on should make the **second and third house cheap**. If a piece only works in one house, rethink it.

**Note:** written before the plot was cleared. The Small house, its sink and toilet, and First Block were removed. Agree
on this plan again before building from it.

## What a house is made of

A house is data, not code. Changing the data gives a different home from the same kit:

- **Plan:** frame size, inner walls, doorways, windows
- **Finish:** wall, floor and ceiling look per room
- **Furniture:** which pieces, where, and in which color
- **Family:** photos and personal things

## Path

| Round | Result | Requirements |
| --- | --- | --- |
| 2 | Empty Family house to walk through | [round-2-family-house.md](round-2-family-house.md) |
| 3 | Floor, ceiling, windows, lamps | [home-components.md](home-components.md), Finish |
| 4 | Kitchen and bathroom | Same file, Kitchen and Bathroom |
| 5 | Bedrooms and living room | Same file, Bedrooms and Living room |
| 6 | The family photo | [round-3-family-photo.md](round-3-family-photo.md) |
| 7 | A second house with another plan and family, made only from data | To write |
| 8 | The street: three houses, starting tools, saved progress | To write |

Write the details of rounds 7 and 8 when round 6 has been played.

## Where the street goes (proposed)

First Block. It already has saving, starting tools, the gate goal and a 68 × 50 m yard whose old buildings are gone. My Plot
stays the place to try new pieces.

## Keep it fast

- Measure the draw calls and frame rate of one finished house every round, on the developer's PC, and write them in `docs/ROUNDS.md`.
- Hide what is inside a closed house. Vehicles already do this for engine parts, through `enclosure` and `interior`.
- Reuse meshes and materials through `Geo`. A second identical chair should cost almost nothing.
- Agree on a limit with the developer after round 3, when there is a real number to judge.

## Keep it pleasant

- A house takes one relaxed session to empty, not a week. Count loads and fasteners every round and report both.
- Every house can be entered and started from more than one place.
