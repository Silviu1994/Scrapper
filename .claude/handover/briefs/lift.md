2026-12-29T20:18
Build one round of Scrap Town: A1, the vehicle lift. Work only in your own worktree. It must start from master fed57ab (`git log -1`); if your clean new worktree stands on another commit, move its own branch to master first and nothing else. The project moved to C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; run one import first.

The brief is C:\OLD_D\Alone\docs\requirements\truck-garage.md (uncommitted, so read it there, read-only): "The lift: rules for every round", "Facts from the code", "Files both tracks touch", "Notes for the builder", and round "A1. The lift" with its done-when points 1 to 4. The developer agreed to: "a button raises and lowers the truck. Up, you walk under it", and to the lift not moving while something is in its way and saying why. Lift size from the table "The rest": two posts 2.6 high, 0.3 wide, 3.6 apart, four arms, raises 1.45 m, about 6 s each way.

The lift goes in the vehicle library so any vehicle can stand on it; here with the existing Sol hatchback, in the yard opened by tools/Vehicle lift.cmd, which never touches the player's saves. Look: a sturdy old mine workshop lift in the game's flat style, worn Sol cream, dark steel and orange, following docs/DIRECTION.md. Not in this round: the too-high rule, parts that need the lift, the hall, the mining truck.

Other builders are changing scripts/main.gd, contract files, scrap_line.gd, truck_layout.gd, mobile_factory.gd and furniture; keep out of those, and keep lines in tests/affected.ps1 and verify.ps1 together so they join easily.

Pictures by .claude/skills/look/SKILL.md, named lift_*.png in OLDPC-TEMP\old\: down, halfway, up from outside, standing under the car looking up, and a refusal message. Open them yourself. -Changed once at the end. Don't commit. Report as in your role, with worktree path and branch.

----

2026-12-29T20:32
The coordinator sent a message while you were working:
Good stop. Build A1 with all your suggestions:
1. Each vehicle has its own raised height, set so that 2.05 m is free under the belly: 1.85 for the car, 1.45 for the later mining truck. The player walks upright. Nothing of the car (wheels, feet) may be lower than the player's head on the way through; look at it from the player's view.
2. Drop the loose ingot; a player holding one counts as the player.
3. The lowered arms are walked over without bumping.
4. One button on the left post at chest height, facing away from the car. Pressing it while moving turns it around.
5. Your messages, using the vehicle's own word ("car", later "truck").
Your reading of "comes apart up and down" is right. After the refusal message, the lift must always be able to go on once the way is free. Only scrap_town.gd outside the lift and vehicle library, as you planned. The rest of the brief stands.

Address this before completing your current task.

----

2026-12-29T20:54
The coordinator sent a message while you were working:
The computer crashed and stopped you; continue building the lift from what is in your worktree. Your saved files were checked and none is blanked, but look over the last ones you wrote. If the game reports broken imports, delete only your own worktree's .godot folder and import again. NEW RULE for every game run, also -Changed: use OLDPC-TEMP\old\run_game.ps1 instead of godot_queue.ps1, with the same parameters (-Project, -GodotArgs, -Suite, -Changed). It lets two runs go at once; waiting is normal, so run it in the background and keep working. Never start the game another way, and prefer --headless when no picture is needed. Save often. The brief is unchanged.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with the lift. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again. Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The brief is unchanged.

Address this before completing your current task.
