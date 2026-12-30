**Tester report: round B5 of Scrap Town's depot, the loading bay without its screen**

**Where it is (for the PC move)**
- The work is **uncommitted** in `C:\OLD_D\Alone\.claude\worktrees\agent-ac2a3b41e36a891ae`, on fed57ab. It has 13 changed files and 10 untracked ones, among them `data\maps\depot.tres`, `scripts\sites\concrete_floor.gd`, `scripts\sites\crane.gd`, `tests\depot.gd` and `tools\Sol depot.cmd`. A clone or a push would not carry it.
- The requirements, `C:\OLD_D\Alone\docs\requirements\depot.md`, are uncommitted too.
- All pictures and my script are under `AppData\Local\Temp`, so they will not move unless copied.
- I changed nothing in the project. My one game run finished with exit 0, and I have no run, wait or monitor still going.

**Verdict**
The place is ready to play. I found no way out of the bay and no edge of the world. B5 as a whole is not finished, because points 1 and 6 wait for the seat's screen. The first thing I would fix is the dashboard still saying "MY PLOT".

**Done points**

| Point | Result | What showed it |
|---|---|---|
| 1. Street, depot, street with selling, buying and debt | Not checked | Waits for the joining |
| 2. Down the ramp, out of both cab doors, round the truck, back in each way | Works | `depot` suite, which walks each route; my pictures out of both doors |
| 3. Sprinting and jumping never leads out | Works | `depot` suite (ray sweep of fence and gate; sprint and jump at fences, gate, corners, steps, ramp and both roofs) |
| 4. Free floor behind the ramp; medium and big truck fit | Works | `depot` suite checks the floor area and the three lengths |
| 5. Gate does not hide the seat view; no edge of the world | Works | Builder's 13 pictures and mine, all opened. The dust in problem 3 shows in some |
| 6. Pages readable; frame rate reported | Pages not checked; frame rate only roughly | See below |

The suite's checks would fail if the fence, gate, doors or routes broke.

**Suite results**
I did not rerun them. The builder's `-Changed` run (23:04 to 23:10 on 29 December) is on the final files, since nothing was modified after it started. As printed:
- `Suite choice 69/69 passed, 875 files mapped`
- `testing road 3/3`, `cart 283/283`, `depot 33/33`, `ladder 66/66`, `bench 256/256`, `radio 88/88`, `empty_plot 66/66`, `contract 30/30`, `sol_yard 60/60`, `sol_booth 82/82`
- `Passed 967 checks.` `EXIT 0`
- Log: `OLDPC-TEMP\old\bay\changed.log`

**Old Sol yard and street**
- The old yard still works: its suites passed, the booth and contract board are there, the open gate looks right in my two pictures, and both cab doors report "Locked in the Sol yard".
- The street's doors stay unlocked (by reading `scripts\main.gd:162-166`, and `empty_plot` passed). I took no street picture.
- The depot's doors are shut, unlocked and open with E.

**Problems, worst first**
1. **The dashboard says "PARKED / MY PLOT" in the depot.** Sit or look at the wheel. It is at `scripts\factory\cabin.gd:120`, and the requirements' builder notes say it should name the place. Seen in `bay_seat.png`.
2. **Frame rate is low.** The builder measured 23-24 fps at 1920x1080 with other games running. My numbers are below and are not reliable.
3. **Dust drifts across the bay as see-through sheets with straight edges**, plain on flat concrete and against the fences and hall bases. See `baytest\corner_sw.png` and `bay_from_roof.png`. It comes from `scripts\sites\desert.gd`, `_dust()`. The old yard has the same effect (`yard_gate_outside.png`).
4. **The green-lensed FINISH button is still on the truck's rear wall.** Aiming at it gives no card, and by reading E does nothing (`scripts\main.gd`, where `ContractButton` is added and `use_station` returns with no contract). The old yard behaves the same by the same code. The requirements say nothing in the bay can be used.
5. **The bay is clean and bare rather than worn.** There are no goods, pallets, containers or parked things, and only faint tyre marks. The crane is the one thing that moves (an 80 s swing). The builder's brief asked for clean paint and a depot still in use, so this is for the developer to judge.
6. **The floor is made for this one spot** (by reading):
   - `scripts\sites\concrete_floor.gd` assumes the truck faces east with the gate on the east, and uses fixed road, apron and lane sizes. It ignores `workshop_turn`.
   - `data\materials\concrete.gdshader` hard-codes the small truck's footprint for the shading under it (`vec2(3.43, 5.57)`, copied from `dirt.gdshader:62`). It will not fit a medium or big truck.
   - The crane, lamp and shut gate can be placed again as they are.
7. Minor: from the seat, the crate on the crane's hook hangs in front of the "SOL CORPORATION" sign.

**Stuck spots**
I swept the ground on a 0.2 m grid, standing and crouched, with doors open and shut. Nothing is reachable under the truck, and there is no enclosed area larger than one cell. There are some single cells along the ramp foot and sides, and one beside the open steps on the house side (truck coordinates -3.7, 10.3). The sweep only tried flat moves, so I can't say whether a player can wedge in that one. I doubt it, but walk there to be sure.

**Frame rate, one run, with a 30 fps cap and 2 to 3 games running at once**

| View | fps | Draw calls |
|---|---|---|
| Depot on arrival (two readings) | 16.5 and 13.9 | 1165 |
| Depot at the wheel | 16.1 | 770 |
| Depot without the halls and works | 17.7 | 1150 |
| Depot without sun shadows | 18.2 | 551 |
| Depot without the truck | 20.0 | 65 |
| Old Sol yard on arrival | 21.9 | 1140 |

- The number of other games changed during the run, and two readings of the same view differ by 15%. Do not quote these as the game's frame rate.
- The bay draws about as much as the old yard (about 370,000 against 355,000 primitives).
- Most draw calls are the truck's, and sun shadows roughly double them. The halls add only about 15.
- By reading, what is left is screen-wide cost: the concrete shader over a large floor, big hall faces, and the scene's SSAO, SSIL and MSAA (`scenes\plot.tscn`), which all maps share. I did not measure those separately.

**Still to check**
1. Measure the frame rate of the depot and the old yard with no other game running and no cap.
2. Walk the house-side steps at the one spot above.
3. After the joining: done points 1 and 6, arriving from the travel page, and what the dashboard says.
4. Run `tools\Sol depot.cmd` itself. I did not. By reading, it uses `user://sol_preview.json`, not the player's save.

**Only a person playing can judge** whether it feels like a depot, whether it is worth getting out, and whether it is too bare or too clean.

**Pictures and script**
- Builder's pictures: `OLDPC-TEMP\old\bay_*.png`
- My pictures: `OLDPC-TEMP\new\baytest\` (out of each door, from the ramp, along each fence and corner, aim cards, old yard gate)
- Worth keeping: `OLDPC-TEMP\new\baytest\views.gd`. It takes those pictures, does the stuck-spot sweep and prints frame rates with draw calls. Its log is `views.log` beside it.

