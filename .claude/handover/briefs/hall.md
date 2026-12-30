2026-12-29T20:35
Build one round of Scrap Town: A5, the tall hall of the truck garage. Work only in your own worktree. It must start from master fed57ab (`git log -1`); if your clean new worktree stands on another commit, move its own branch to master first and nothing else. The project moved to C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; one import first. Use your own folder in the scratchpad for temporary files, never /tmp.

The brief is C:\OLD_D\Alone\docs\requirements\truck-garage.md (uncommitted, read it there, read-only): round "A5. The tall hall" with its rules and done points, the row "Tall hall" in "The rest", "Where each may stand", "Facts from the code", "Files both tracks touch". The developer picked: the wall and roof sheets come off for iron, the steel frame stays standing; sheets "Big, 2 m wide", about 74 for the whole hall, "It looks like a mine building, and there's less repetition than on the house's roof".
The lift with the mining truck isn't there yet: for done point 2 check with a box of its raised size, 3.0 x 7.0 m with its top at 3.85 m, standing in one half as the brief describes, and leave the player room to walk around it.
Look: a hall of an old failed mining colony, worn corrugated steel in Sol cream with orange and dark steel, rust, dust; docs/DIRECTION.md. Must not look like the Family house. The frame can't be cut in this hall (choice 7). Every existing house stays exactly as it is.
Other builders are changing the vehicle lift, contract files, main.gd and furniture; keep out of those and keep lines in tests/affected.ps1 together. tools/Mine hall.cmd never touches the player's saves.
Look carefully at whether every fastener of the upper strips and the roof can be reached with today's ladder and hand tools, and that nobody gets stuck on the roof as its sheets disappear.
Pictures by .claude/skills/look/SKILL.md, named hall_*.png in OLDPC-TEMP\old\: outside, inside looking to the door, half stripped, bare frame, from the roof. Open them yourself. -Changed once at the end. Don't commit. Report as in your role, with worktree path and branch.

----

2026-12-29T20:54
The coordinator sent a message while you were working:
The computer crashed and stopped you; continue building the tall hall. Your worktree holds no changed files, so begin the building from what you had learned. The import was probably cut off: delete only your own worktree's .godot folder and import once more. NEW RULE for every game run, also -Changed: use OLDPC-TEMP\old\run_game.ps1 instead of godot_queue.ps1, with the same parameters (-Project, -GodotArgs, -Suite, -Changed). It lets two runs go at once; waiting is normal, so run it in the background and keep working. Never start the game another way, and prefer --headless when no picture is needed. Save to disk early and often. The brief is unchanged.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with the tall hall. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again. Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The brief is unchanged.

Address this before completing your current task.
