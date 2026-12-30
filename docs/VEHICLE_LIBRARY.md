# Vehicle library

Cars are built from their own parts, apart from the appliance library.

| Where | What |
| --- | --- |
| `data/vehicles/parts/` | One resource per part: size, fasteners, destination, iron |
| `data/vehicles/vehicle_parts.tres` | The catalog and the fastener sizes |
| `data/vehicles/sol_hatchback.tres` | The car: parts, positions and `requires` |
| `scripts/vehicles/` | The drawings. `vehicle.gd` is the recipe script |

Each part is drawn as one mesh, plus one for its glass, and each fastener head as one more. The colours
and finishes sit on the corners (`data/materials/vehicle_paint.gdshader`), lettering included.

A second model is mostly a new list. The collected parts, wheels and seats are drawn about their own
middle and size; body panels and the frame are drawn for this car, so a new shape needs new panel art.

## Vehicle lift

`scripts/vehicles/vehicle_lift.gd`: two posts 2.6 m high and 3.6 m apart, four arms, one button on a column beside the
left post, which also carries the motor. The carriage rides all round its post, so nothing else is fixed to a post below it.
Any vehicle stands on it: its recipe gives `word` (what the messages call it), `belly` (the height of its underside)
and `lift_points` (where the arms carry it). It raises the vehicle until there are 2.05 m under the belly, in 6 s.
It moves only while the room under and around the vehicle is free, a thrown part on its way there included.
Try it with `tools/Vehicle lift.cmd`.

Where it may stand: level ground, 4.1 m of free height, 1.4 m free on both sides of the vehicle and 2 m at both ends,
and a straight way to a door at least 4 m wide.

## Sol hatchback

1.8 m wide, 4.2 m long, 1.5 m high. +Z is the front, +X the left. It stays where it is placed: only its
parts are carried. Nothing can be stacked on it. It stands on four feet built into the floor frame.

### Kept for the rack

| Part | Size, across × deep × high (m) | Fasteners | Comes off after |
| --- | --- | --- | --- |
| Battery pack, three | 1.0 × 0.4 × 0.15 | 2 bolts each | Carpet |
| Drive unit | 0.8 × 0.4 × 0.35 | 4 bolts | Charger |
| Charger | 0.5 × 0.3 × 0.1 | 2 bolts | Hood |
| Driving computer | 0.3 × 0.05 × 0.2 | 2 screws | Dashboard cover |
| Cooling fan | 0.5 × 0.1 × 0.5 | 4 screws | Front bumper |

No upgrade uses them yet.

### Recycler

| Part | Scrap | Fasteners | Comes off after |
| --- | ---: | --- | --- |
| Hood | 15 | 2 bolts | free |
| Wheel, four | 10 each | 4 bolts each | free |
| Door, two | 10 each | 2 bolts each | free |
| Front bumper | 10 | 2 screws | Hood |
| Front wing, two | 5 each | 2 screws each | Hood, front bumper |
| Tailgate | 10 | 2 bolts | Rear window |
| Rear bumper | 10 | 2 screws | Tailgate |
| Roof | 25 | 4 screws | Windshield, tailgate, both doors |
| Body side, two | 15 each | 3 bolts each | Roof, that door, that wing |
| Floor frame | 15 | none | Everything else |

185 scrap in all, one iron ingot and 85 scrap over.

Panels pay by face area, as in the panel library. The wheels have no panel area to go by and pay 10, like
a drum. The front wings are a separate load because a whole side is too long for the Recycler.

### Burner

| Part | Material | Fasteners | Comes off after |
| --- | --- | --- | --- |
| Windshield | glass | none | Hood |
| Dashboard cover | fabric | 2 screws | Both doors |
| Front seat, two | fabric | 2 bolts each | That door |
| Rear bench | fabric | none | Both front seats |
| Carpet | fabric | none | Seats and bench |
| Rear window | glass | none | Rear bench, pushed out from inside |

The dashboard cover counts as fabric: there is no material for padded plastic.
