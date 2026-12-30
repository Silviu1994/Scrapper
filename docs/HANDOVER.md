# Handover, 30 December 2026

**All nine pieces are joined and in the main game.** The developer played the joined copy and said "Keep it" on 30 December. Merged into master as `8bbaa5e`
(fast-forward; branch and copy `joined` are the same commit). The move to the new PC is done (30 December), see below.

- **Checks:** every suite of the changed libraries passed on the joined code. Not run on it: audio since the last fixes, pipes, throwing.
- **A test limit:** testing mode can't set out `house:family_house` beside many other pieces in one yard ("no space for it"). Alone it passes. A big `-Changed` run may stop there.
- **Speed on the laptop:** the drive to the street takes 14.8 s, as before the joining: 9 s for the parts, 3.4 s for the grass, one frozen dark picture. Street 31 to 55 fps, bay 46 to 53,
  hall with the raised truck 40 to 44.
- **Decided on 30 December:** a job asks only for as many components as fit the rack (biggest left out first); Direct3D 12; the mining truck's cab frame is its own load;
  the tall hall's frame is dark and rusty; prices 15, 8 and 6 for compressor head, breaker bank and pump body.
- **Known, not fixed:** FINISH in a preview ends its empty job and puts the tools away until it is restarted.
  Small parts racked first can leave 2 to 4 components without a place. The mining truck and the lift are not in the Test Yard.

**Now, 30 December in the evening.** B6 (the old yard is gone) and L1 (the drive to the street, 14.8 to 8.0 s, the first one 27.8 to 17.0 s) are kept ("Keep both") and on master.
S2, the demo job, is kept ("Keep it") and on local master. What it left open is in [what is left](requirements/what-is-left.md). The new opening is in [game-start](requirements/game-start.md).
A6 from GitHub (`6e6e15f`) is joined with it on local master, all mapped suites pass. Both are on GitHub.
L5, screws that stopped turning while the button was held, is repaired and on master, pushed at the developer's word before the tester was done. Known drawback: a half-turned screw is aimed at where it sits, not at the tip of its head.
J1 is free to start on the other PC. S3 to S5 change the same files and wait for it, unless the developer says otherwise. Not run for S2: failed saves, double presses, loads on the cart or worktable.
Left of L1: the dark screen stands still while it waits, now round L4 in [what is left](requirements/what-is-left.md).

For whoever continues as manager, in another Claude account or on the new PC. Start with `/manager`, then read this,
[ROUNDS](ROUNDS.md) and [TASTE](TASTE.md). 

## Done on the new PC, 30 December

- [x] **The project is at `D:\Git\Scrapper`.** Godot 4.6.3 is found in Downloads and the project imports without script errors.
- [x] **The script paths are relative** (`b340598`), so agent runs work from any folder.
- [x] **The nine joined pieces and this PC's tool rack and furniture finish are merged** (`067afd7`) and pushed. Contracts start from the seat, and tools left on the rack stay there on the drive.
  Passed on it: tool_shop, empty_plot, contract, sol_yard, sol_booth, seat, depot, game_start, round_trip, truck, key_bar, kept_parts, furniture, mechanic_view.
- [x] **The Scrapper Manual is on master with them** (`817b26d`, merged by Codex). Its 124 checks passed, and so did the suites of `main.gd`.
- [ ] Not done: all other suites, pictures and a playtest on the merged game.
- [ ] Still to copy from the laptop: the player's plot and save, Claude's notes, and the two paused folders under Next.

## On the new PC
1. Clone the repository to any folder, or copy the old one there. The reports and briefs still name the old `C:\OLD_D\Alone`.
2. The game is on `master`, paused work is not: see Next. Import once, then put back the `*.import` files the import rewrites.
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
- `-Changed` only looks at uncommitted files. After a wip commit, name the suites with `-Suite` (`tests\affected.ps1` tells which).
- After a sudden stop, look for changed files that hold only zeros.

## In the main game
- `6285fbd` job minimum, tested.
- The plans: [depot](requirements/depot.md), [truck garage](requirements/truck-garage.md),
  [start of the game](requirements/game-start.md), [drone](requirements/drone.md).
- Left out of the commits because they are not ours: `.codex/config.toml`, four `audio/radio/*.import` files, `video-frames/`.

## Crash between the maps
Going from the Sol yard to the street crashed on the laptop's AMD chip under Vulkan. Solved with Direct3D 12 in `project.godot`; all grass also shares one mesh now.
Not known: long play, and how the new PC behaves.

## ChatGPT (Codex)
Finished, said the developer on 30 December. Its appliances, furniture, house doors and whole-appliance recycling are part of master and intact after the joining.

## Next
1. **[What is left](requirements/what-is-left.md)**: every remaining round in order, small repairs and open questions. Ask the developer about the order first.
2. **Paused work that is only on the laptop,** neither on GitHub nor on master: `.claude\worktrees\culdesac` and `.claude\worktrees\news`. Copy the whole `C:\OLD_D`, a clone doesn't bring them.
3. The `wip/...` branches on GitHub and the `worktree-agent-<id>` copies on the laptop are joined and no longer needed. Delete them only with the developer's yes.
