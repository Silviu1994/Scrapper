# Handover, 29 December 2026

Last updated: 30 December 2026, 00:25. **The developer is moving to another PC.** All agents saved their work and stopped.

For whoever continues as manager, in another Claude account or on the new PC. Start with `/manager`, then read this,
[ROUNDS](ROUNDS.md) and [TASTE](TASTE.md). Delete this file when everything below is joined or restarted.

## On the new PC
1. Clone the repository to any folder, or copy the old one there. The reports and briefs still name the old `C:\OLD_D\Alone`.
2. Each unfinished piece is a branch, `wip/...`, listed below. To go on with one: `git fetch`, then
   `git worktree add .claude\worktrees\<name> wip/<name>`. Import once, then put back the `*.import` files the import rewrites.
3. Godot 4.6.3: `tests\verify.ps1` finds it through `GODOT4`, then `Downloads`, then PATH.
4. Not on GitHub: `%USERPROFILE%\.claude` (Claude's notes and general rules) and the player's own plot and save in
   `%APPDATA%\Godot\app_userdata`. Copy both by hand.
5. The full reports of the agents are in [.claude/handover/reports](../.claude/handover/reports), the original briefs and useful picture scripts beside
   them. `OLDPC-TEMP` in them is a temporary folder of the old PC: the pictures named there were not moved.
6. The limit on game runs is for the old laptop. Ask the developer what the new PC may run; the number is `$most` in `.claude\scripts\one_run.ps1`.

## Rules said by the developer
- At most three game runs at once on the laptop, ChatGPT's included (raised from two on 30 December: "you can run up to 3"). It switches off under load. Agents use `.claude\scripts\one_run.ps1`, with the same
  parameters as `godot_queue.ps1`, which keeps to that limit.
- After each implementation, write here what was done, so that the other account knows where it was left off.
- Sonnet agents do all building, joining, fixing and testing. The main session is only the manager.
- Commit only when the developer says keep. Push only when asked.
- After a sudden stop, look for changed files that hold only zeros.

## In the main game
- `6285fbd` job minimum, tested.
- The plans: [depot](requirements/depot.md), [truck garage](requirements/truck-garage.md),
  [start of the game](requirements/game-start.md), [drone](requirements/drone.md).
- Left out of the commits because they are not ours: `.codex/config.toml`, four `audio/radio/*.import` files, `video-frames/`.

## The nine pieces
None is joined. All are committed as unfinished work on their own branch, not on master.

| Piece | Branch | State | Next |
| --- | --- | --- | --- |
| Dust stays out of the truck | `wip/dust` | **Passed its second test.** Truck suite 164/164 | One more normal quit of the Test Yard; the developer judges whether the ground haze is too thin |
| Garage: workbench and tool cabinet (A4) | `wip/workbench` | Tested, **not ready**. furniture 874/874 before the last edit. Only one of four repairs is done: the message "Four screws at the back" | Drawer unit in the hands and its overlap (15 mm, two corner plates), with a check and pictures: steps in the report `bench_repair.md`. Look at the end rails. Then `-Changed` and a last look |
| Garage: vehicle lift (A1) | `wip/vehicle-lift` | Tested, **not ready**. lift 49/49, car 37/37, empty_plot 66/66, shredder_feed 71/71 | The rising carriage passes through the button and the motor box; add where it may stand to the library page; add it to the testing mode; look at a part thrown under a landing car |
| Garage: yellow mining truck (A2, A3) | `wip/mining-truck` | Tested, **not ready**. Own suite 28/28, testing mode 332/332 | Many bolts hold nothing (axles, belly, tray, tailgate, headboard, cab walls, bed floor, seat) and the rear wheel guards float: see the report. Then `-Changed`, which never ran |
| Garage: tall hall (A5) | `wip/tall-hall` | **Fix written, untested.** The top bolts of the upper strips stopped the climb onto the roof; their click area is now shallower. Older run: tall_hall 13/14 | `-Changed` once (tall_hall has never passed in full); compare the houses with the values in the report; then a tester |
| Depot: kept parts, save, selling list (B2, B3) | `wip/kept-parts` | **Not finished.** Code whole; kept_parts 46/46 and sol_booth 92/92 are older than the last edits | tool_shop 37/38, `_failed_write` in `tests/tool_shop.gd`: find out whether game or check is wrong. Pictures of the board refusing a job. `-Changed`, never run. Then a tester |
| Depot: seat at the wheel, travel menu (B4) | `wip/seat-travel` | **Finished building.** `-Changed` 1100/1100 | A tester |
| Depot: loading bay (B5, the place only) | `wip/loading-bay` | **Tested, the place is ready to play.** `-Changed` 967/967 | The dashboard says "MY PLOT" there (`cabin.gd`); measure the frame rate with nothing else running; the floor shading fits only the small truck |
| Start: contract sheet and badge (S1) | `wip/contract-sheet` | Tested, **not ready**. `-Changed` 636 checks passed, game_start 40/40 | The name is lost when the game closes: connect it to the save in `wip/kept-parts` when joining. The E card covers the badge (`hud.gd`, `_badge_card`); pasted names can lose letters; add the badge to the testing mode; five pictures missing |

## ChatGPT (Codex) works here too
Its appliances, furniture, house doors and whole-appliance recycling are on master since `e5d47e6`. The wip branches start from older commits
(`eb32b7c`, `fed57ab`, `6285fbd`), so joining also means bringing in that work: `scrap_line.gd`, `appliance.gd`, `hud.gd` and
`tests/contract.gd` overlap. Look at what it is doing now before touching the main folder.

## After that
1. Finish the "Next" column for each piece, fixes going back to a tester.
2. The developer said on 30 December: "join the pieces once all nine pass". So no new question before joining, but not before all nine pass,
   and committing still waits for their "keep". Join in a separate copy, in this order: dust, bench, lift with mining truck, hall; then kept parts, seat, loading bay, contract sheet.
   `scripts/main.gd` is where they overlap most.
3. Then: garage as a place to work (A6), old Sol yard removed (B6), garage on the travel menu, fridge job (S2), the truck backs in (S3),
   first sale (S4). A6 must not be open at the same time as B5 or B6.
4. Small: the "Double door" button in the F menu is cut off to "Double doo".
