Depot round B4 (sit at the wheel and the travel menu) is finished. `-Changed` passed 1100/1100. Nothing is committed.

**Where:** `C:\OLD_D\Alone\.claude\worktrees\agent-a565e014cf8a0a0ef`, branch `worktree-agent-a565e014cf8a0a0ef`, on 6285fbd.
**Patch of the whole round, new files included:** `OLDPC-TEMP\new\seat\seat.patch`

**What the player sees:** E at the driver's seat settles the view over the wheel. A Sol "road computer" screen sits down the right side, with a Travel page and dark Sell, Buy and Bill tabs ("At the depot"). Travel lists One house and Sol yard. During a job both are dark, with what is still missing. A short dark moment plays on leaving. E, Esc, W, A, S, D or the button stands up beside the seat. The contract board is gone.

**Done points** (`tests/seat.gd`, 68/68)
1. Done. Sit and stand on the street and in the yard with E, Esc and each walking key, never inside something, including with something in the way beside the seat.
2. Done. FINISH, seat, yard, sell, seat and back to the job; an unfinished job can't be left.
3. Done. The page shows the job's own numbers, and again after the car is removed from the saved layout. The check edits the layout in code, not through the editor screen.
4. Done. The radio plays on and an ingot goes on melting while sitting.
5. Done, by picture. The wheel and windscreen are free and the screen is readable. The view through the glass is the yard, not a road. The screen covers part of the dash's "PARKED / place name" panel.

**This session**
- `tests/affected_check.ps1`: added `seat` to the contracts expectation. The affected.ps1 choice was right, since the truck screen builds its controls with `ContractScreen` and the places come from `data/contracts.tres`.
- Same file: removed the deleted `contract_board.gd` from the next line, and added a case for the new seat files.
- `scripts/factory/contract_terms.gd`: one stale comment about "the board".
- Restored the `*.import` files the import rewrote.

**Files**
- **New:** `scripts/factory/{travel,travel_place,wheel_seat}.gd`, `scripts/player/sitting.gd`, `scripts/ui/{road_shade,travel_page,truck_screen}.gd`, `tests/seat.gd`, and their `.uid` files.
- **Removed:** `scripts/factory/contract_board.gd` and its `.uid`.
- **Changed:** `data/contracts.tres`, `data/maps/sol_yard.tres`, `scripts/factory/{cabin,contract_list,contract_terms,job_rule,mobile_factory}.gd`, `scripts/main.gd`, `scripts/player/salvage_tool.gd`, `scripts/salvage/map_plan.gd`, `scripts/ui/{hud,key_bar}.gd`, and the test scripts and test lists.

**Checks**
- `-Changed`: "Passed 1100 checks. EXIT 0". Import and Startup passed, suite choice 68/68.
  - contract 46, sol_yard 67, sol_booth 83, seat 68, truck 152, empty_plot 66, shredder_feed 71
  - ramp 47, tool_shop 38, key_bar 53, cart 283, radio 90, testing toy_box 36
  - One expected warning: "Removed and never mapped: scripts/factory/contract_board.gd".
- `tests/render.gd` is changed and loaded by no suite. A load probe printed "PARSE render.gd OK". An earlier `--check-only` run exited 255 with no output because the coordinator stopped it; it is not a failed check.

**Pictures**, all in `OLDPC-TEMP\old\`. None was missing, so I took none again. They date from 23:09, before the work was moved onto 6285fbd at 23:18; the only edit I made to game code since is the comment.
- `seat_job_900.png`, `seat_job_1080.png`
- `seat_finished_900.png`, `seat_finished_1080.png`
- `seat_stood_up_900.png`, `seat_stood_seat_900.png`
- `seat_yard_900.png`, `seat_yard_1080.png`, `seat_yard_arrival_900.png`
- `seat_aim_900.png`

**Choices the brief didn't spell out, which the player will notice**
- FINISH now closes the job where the truck stands. Tools are put away, the radio and other workshop gear go back to the truck, and a held ingot goes on the rack or a tray.
- With the job closed nothing new is picked up, but a load still in hand can be set down, and the ramp buttons still work.
- The screen's header reads "SOL / SUNFINCH / ROAD COMPUTER".
- A job card also shows "Sol keeps X for your debt" and what is found there, as the board's texts did.
- The seated view is turned 20 degrees off straight ahead so the road stays clear of the screen.
- The dash panel names the current place.
- With unsold iron, the job is dark and says to sell at the booth first, as the board did.

**Not checked**
- No hands-on play: the real mouse, how the 0.45 s settle and the dark moment feel, and resolutions other than 1600x900 and 1920x1080.
- I didn't run the picture script's yard shots.

**Noticed, not changed:** `docs/ROUNDS.md` still says "The contract board starts the house again". The docs are being edited in the main folder. Codex is also changing `scripts/ui/hud.gd` there, so expect that file to need care when joining.


---

**Saved and stopped. Depot round B4 (sit at the wheel and the travel menu) is complete, with no edit half done.** Nothing is committed, and no run, wait or monitor of mine is still going.

**The work**
- Worktree: `C:\OLD_D\Alone\.claude\worktrees\agent-a565e014cf8a0a0ef`, branch `worktree-agent-a565e014cf8a0a0ef`, on commit 6285fbd.
- It has 43 uncommitted entries, new and removed files included, and no rewritten `*.import` files. **A push or clone will not carry them**: copy the folder, or take the patch.
- Patch of the whole round: `OLDPC-TEMP\new\seat\seat.patch`. It applies on 6285fbd. It sits in Temp, so copy it off this PC.

**What it does:** E at the driver's seat opens a Sol road computer with a Travel page (One house, Sol yard) and dark Sell, Buy and Bill tabs. E, Esc or a walking key stands up. FINISH now closes the job where the truck stands, and the seat does the driving. The contract board is removed.

**Checks on the current state**
- `-Changed`: passed 1100/1100 (00:10, seat 68/68).
- One edit came while or after it ran: a comment in `scripts/factory/contract_terms.gd`. No behaviour changed.
- `tests/render.gd`, which no suite loads, parses (probe at 00:21, "PARSE render.gd OK").
- The `--check-only` run that exited 255 was one you stopped; it is not a failure.

**Pictures:** `seat_*.png` in `OLDPC-TEMP\old\`. They were taken at 23:09, before the work moved onto 6285fbd. Copy them too if wanted.

**Left to do**
1. Test the round (independent tester), then play it on the new PC.
2. Join it with the other rounds. Codex was changing `scripts/ui/hud.gd` in the main folder, so merge that file with care.
3. `docs/ROUNDS.md` still says the contract board starts the house again; update it when joining.
4. Commit only when the developer says to keep it.

**Worth knowing:** the game-run scripts and briefs are under this PC's Temp and `.claude\scripts`; `parse.gd` next to the patch is throwaway. On the new PC, check the Godot path (`GODOT4`, Downloads or PATH) that `tests\verify.ps1` looks for.

**Not checked:** hands-on play with a real mouse, the feel of the sit-down and the dark moment, and resolutions other than 1600x900 and 1920x1080.

