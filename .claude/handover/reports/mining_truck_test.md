**Mining truck (rounds A2 and A3): tester's report, stopped early for the PC move**

**Verdict: not ready.** Its checks pass and it looks like the picked truck, but many bolts hold nothing.

Folder: `C:\OLD_D\Alone\.claude\worktrees\agent-aa1186fd2859a76ea`. The work is uncommitted on fed57ab. I changed nothing in the project. Requirements: `C:\OLD_D\Alone\docs\requirements\truck-garage.md` (uncommitted, in the main folder).

**Problems, worst first**

The bolt and support problems come from reading the positions in the data and drawing code. I have not seen them in the game. `parts\` below means `data\vehicles\parts\`, and +Z is the truck's front.

1. **Bolts screwed into nothing**
   - **Axles** (`parts\mine_axle.tres`): the 4 bolts sit at x ±0.3, on inner saddles that touch nothing (motor beam 0.23 m above). The outer saddles at x ±0.59, which do touch the rails, have no bolts. Drawing: `scripts\vehicles\mining_truck_art.gd`, `_axle`.
   - **Belly plates** (`parts\mine_belly_front.tres`, `mine_belly_rear.tres`): bolts at x ±0.35, but the rail tabs they should go into are at x ±0.5.
   - **Battery tray** (`parts\mine_tray.tres`): bolts at x ±0.35 go into the tray's own end bars, with 6 cm of air up to the cross members. The tray's sides do touch the rails, at x ±0.56, with no bolts there.
   - **Tailgate** (`parts\mine_tailgate.tres`): bolts at x ±1.1, with empty bed behind them. The bed sides are at ±1.32.
   - **Headboard** (`parts\mine_headboard.tres`): 4 bolts with nothing behind them once the bed sides are off.
   - **Cab back wall and both cab sides** (`parts\mine_back.tres`, `mine_side_left.tres`, `mine_side_right.tres`): the cab has no posts, so their bolts go into air.
   - **Bed floor plates** (`parts\mine_floor.tres`, `mine_floor_rear.tres`): bolted through the outer edge of the plate at x ±1.32, joining it to nothing.
2. **Rear wheel guards float.** Their nearest legs are 32 cm outboard of the rails. With the bed off they hang on nothing, and with the wheels off too they are plainly in mid-air. The guards are "free", so taking the wheels first shows it. The testing mode's floating check misses this: it takes guards before tyres, and the tyres count as support. `mining_truck.tres` `guard_rl`, `guard_rr`.
3. **Seat bolts are on the front face of the seat cushion**, at y 1.40, not on the floor plate. The floor plate's bolt heads were switched off. `parts\mine_seat.tres`; `scripts\vehicles\driver_seat_art.gd`, `draw(seat, false)`.
4. **Smaller fastening faults**
   - The dashboard cover's 2 screws go into its own hood, 13 cm short of the wall.
   - Each cross member's bolts go through its own end flange, not into the rail.
   - The upper bolt of each door has nothing behind it.
   - The two lower nose bolts (x ±0.8) face an open compartment.
   - The motor bolts miss the motor beam by about 7 cm.
   - The cab roof screws sit just above the side walls.
5. **Seen in the pictures:** rust patches are drawn over the "Sol" lettering on the doors and over bolt heads, and look like stickers (`mtruck_cab.png`).
6. **Seen in the pictures:** late in the teardown the two yellow door posts stand alone on the front rails like sticks (`mtruck_half.png`, `mtruck_nearly_done.png`). `mining_truck_art.gd`, `_rail_front`.
7. **Not asked for:** the dashboard cover also needs both doors off first, which the requirement's table does not say.

**Done points**

A2:

| Point | Result | What showed it |
| --- | --- | --- |
| 1. Every part off in two orders, reached standing or from the ladder, scrap matches | Works | `suite.log` 28/28 (top first and belly first, 1080). Per-part values in the test match the requirement's table |
| 2. Tyre burns and pays nothing; components can't be burned or shredded | Works | `suite.log`, `show.log` |
| 3. Raised, the cab roof says "Too high"; ladder or lowering solves it | Works | `suite.log` |
| 4. Pictures outside, in the cab, half apart; draw calls reported | Partly | Outside and half apart seen. The "cab" picture is taken from outside through a window. The suite prints 246 drawn objects, which is not a draw-call count |

A3:

| Point | Result | What showed it |
| --- | --- | --- |
| 1. 55 loads, 10 components, 1080 scrap, each once | Works | `suite.log`; `show.log` 332/332 |
| 2. Lowered, no underside part in reach, crouching included | Works | `suite.log` |
| 3. All ten components on an empty rack and takeable again | Works | `suite.log` |
| 4. Lift goes up and down at every stage | Not checked | The lift is built elsewhere; only the test stand exists |
| 5. Pictures under the raised truck looked at | Partly | `mtruck_below.png` shows the closed belly and front motor cover. Nothing shows packs, motors or axles from below |

**Match with the request**
- **Look:** it reads as a yellow electric mining dump truck and is close to picked picture B: tall full-width cab, high bed with swept tail and dark ribs, striped bumper, chest-high wheels.
- **"Taken apart from below":** matches the letter (order, pay, reach), but the axle, belly and tray bolts would not convince anyone who looks at what they hold.
- **One person carrying each piece:** not checked. The bed sides are 4.6 m long, far bigger than the car's pieces, and no carried view exists.
- **Pay:** matches the table, paid once.

**How it expects to stand on the lift**
- `data\vehicles\mining_truck.tres` gives `lift_height` 1.45 and four `lift_arms` points under the rails: (±0.59, 0.72, 1.3) and (±0.59, 0.72, -1.1).
- The lift must move every part still on it, as `tests\mining_stand.gd` `set_height` does with `relocate`. The four rail halves are marked `carried`.
- The stand's posts are at x ±1.8, z 0.1.
- The catalog lists the truck in `LIFTED`, so it is not offered for bare ground.

**Existing car**
`sol_hatchback.tres` and the car's part files are unchanged. Shared code did change (`car_art.gd` mesh merging, `driver_seat_art.gd`, `vehicle.gd`, `vehicle_parts.tres`). I did not run the car suite or look at the car, so "unchanged in the game" is not checked.

**Suite results**
- `suite.log` (23:18): "28/28 passed, EXIT 0".
- `show.log` (23:26): "332/332 passed, EXIT 0".
- Both are in `OLDPC-TEMP\old\mtruck\`.
- **`-Changed` has never run on the final state.** None of my queued runs got a turn (empty logs). My own background tasks are stopped.

**Still to check**
1. Run `-Changed` once in the truck folder through `C:\OLD_D\Alone\.claude\scripts\one_run.ps1`, or the queue on the new PC. It should include `mining_truck` and `car`.
2. Fix the bolts and rear guards, then confirm with close pictures: axles with motors off, belly, tray, seat, tailgate from inside the bed, wheels off with guards left on.
3. Open `tools\Mining truck.cmd` (L raises and lowers). I saw no evidence it has ever been launched. By reading, it does not write the player's layout.
4. Look at a carried tyre, nose panel, bed side and rim.
5. Read the Burner card with rubber added; the material list in `scripts\ui\hud.gd:545` may now be too long for it.
6. Take a picture from inside the cab.
7. The `git status` entries for `.import` files showed no content in `git diff --stat`; keep them out of a commit.

**Worth keeping**
`OLDPC-TEMP\new\mtrucktest\probe.gd`, if copied over. It prints what each fastener goes into and which parts touch, checks car meshes, and saves the missing pictures. It has never run, so expect to fix small errors. Run it with `-GodotArgs "--path . --script <its full path>"`. Its output path is hard-coded at the top (`OUT`).

**Pictures**
All in `%USERPROFILE%\AppData\Roaming\Godot\app_userdata\Scrap Town - The First Block\testing_mode\`, which stays on this PC:
- `mining_truck_00_front.png`, `mining_truck_00_back.png`
- `mtruck_front.png`, `mtruck_side.png`, `mtruck_back.png`, `mtruck_cab.png`
- `mtruck_below.png`, `mtruck_raised.png`, `mtruck_half.png`, `mtruck_nearly_done.png`

The picked picture is `OLDPC-TEMP\old\truckpick_B_sheet.png`.

**Only a person playing can judge:** whether it feels like a machine that worked in a mine, whether taking the wheel off is satisfying, whether working from below is fun or a stiff neck, and whether carrying the long pieces is believable.

