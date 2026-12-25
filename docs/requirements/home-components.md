# Home components

The kit for every house in the [neighborhood](neighborhood.md). Build the pieces in the round that needs them, not all at once.

**Status:** agreed list. Sizes and load counts are starting points to tune by playing.

## Rules for every piece

- **Two layers.** Something warm on top, Sol steel underneath. Steel parts keep Sol's enamel, trim and fasteners.
- **2 to 4 loads.** Screws hold wood, bolts hold steel, and fabric, ceramic and glass lift off by hand once free.
- **Few fasteners.** Two per part unless it would look wrong. Never on a face people use. See the `appliance` skill.
- Sizes follow the 10 cm grid. Pieces stand on the floor and can touch.
- Colors come from a small shared palette, so the same piece can look different in each home.
- Every piece has a dismantling route and leaves nothing floating.
- Yields use existing rates: 5 scrap per half square metre of steel panel, 10 or 15 for a frame. Ask before inventing others.

## Materials

| Material | Goes to | State |
| --- | --- | --- |
| Steel | Shredder | Exists |
| Wood | Wood burner | Exists |
| Ceramic | Rubble bin | Exists |
| Fabric | Wood burner | New |
| Glass | Rubble bin | New |

Today each waste station accepts exactly one material (`ScrapLine.WASTE_STATIONS`). It has to accept a list.

## Structure (round 2)

| Piece | Size, W × H × D m | Loads, in order |
| --- | --- | --- |
| Wall lining | 2 or 1 × 2.86 × 0.07 | Wood panel |
| Lining with window hole | 1 × 2.86 × 0.07 | Wood panel |
| Inner wall | 2 or 1 × 2.86 × 0.24 | Lining on one side, lining on the other, steel studs |
| Inner doorway | 1 × 2.86 × 0.24 | Wood door, wood surround, steel frame |

## Finish (round 3)

| Piece | Size | Loads, in order |
| --- | --- | --- |
| Floor panel | 2 × 3 m | Wood panel. Tiled version for kitchen and bathroom |
| Ceiling panel | 2 × 3 m | Wood panel, after any lamp on it |
| Window | Fits the 0.7 × 0.9 m opening | Glass pane, steel frame |
| Ceiling lamp | 0.4 × 0.3 × 0.4 | Glass shade, steel base. The light goes out when the shade comes off |

## Kitchen (round 4)

Uses the existing refrigerator, electric oven, dishwasher and microwave.

| Piece | Size | Loads, in order |
| --- | --- | --- |
| Counter | 1 × 1 × 1 | Wood top, steel box with doors |
| Sink counter | 1 × 1 × 1 | Steel tap, ceramic basin, wood top, steel box |
| Wall cupboard | 1 × 0.6 × 0.4 | Wood doors, steel box |

## Bathroom (round 4)

Uses the existing washer and dryer. Sink, toilet and pipes have to be built: see [house components](house-components.md).

| Piece | Size | Loads, in order |
| --- | --- | --- |
| Shower | 1 × 2.1 × 1 | Glass screen, ceramic tray, steel head and pipe |

The bathroom is 2 × 2 m. Check that sink, toilet and shower leave room to stand and work. If the washer and dryer don't fit,
put them in the kitchen.

## Bedrooms (round 5)

| Piece | Size | Loads, in order |
| --- | --- | --- |
| Bed | 1 or 1.6 × 0.9 × 2.1 | Fabric mattress and blanket, wood headboard, steel frame |
| Wardrobe | 1 × 2 × 0.6 | Wood doors, steel box |
| Desk | 1.2 × 0.75 × 0.6 | Wood top, steel legs |

## Living room (round 5)

Start from the unused artwork in `home_furniture_art.gd`: chair and side table.

| Piece | Size | Loads, in order |
| --- | --- | --- |
| Dining table (built) | 1.4 × 0.75 × 0.8 | Turned over: steel legs with 4 screws for 10 scrap, then the wood top |
| Chair | 0.5 × 0.9 × 0.5 | Fabric seat, wood back, steel legs |
| Low table | 1 × 0.4 × 0.6 | Wood top, steel legs |
| Sofa | 1.9 × 0.8 × 0.9 | Fabric cushions, steel frame |
| Television | 1 × 0.7 × 0.4 | Steel back, motherboard (kept whole), steel case with screen |

## Shared designs

- One **box**: counter, sink counter, wall cupboard, wardrobe.
- One **leg frame**: dining table, low table, desk. It is `leg_frame` in the component library, and the top is `wood_top`. A recipe gives each its size.
- One **bed**: single and double.
- One **wood panel** look: lining, doors, floors and tops.

## Later

Curtains, rugs, bookshelf, armchair, bedside table, mirror, towel rail, radiator, toy box, plates, kettle.
