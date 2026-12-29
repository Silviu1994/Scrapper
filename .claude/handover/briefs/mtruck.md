2026-12-29T20:37
Build the mining truck of Scrap Town's truck garage: rounds A2 and A3 together. Work only in your own worktree, starting from master fed57ab (`git log -1`; if your clean new worktree stands elsewhere, move its own branch to master first and nothing else). The project is in C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; one import first. Temporary files only in your own folder in OLDPC-TEMP\old\, never /tmp.

Brief (uncommitted, read it there, read-only): C:\OLD_D\Alone\docs\requirements\truck-garage.md: settled points, "The mining truck" tables, "Facts from the code", rounds A2 and A3 with their done points, "Files both tracks touch", "Notes for the builder". Follow .claude/skills/appliance/SKILL.md.
Look: the developer picked B from three pictures: OLDPC-TEMP\old\truckpick_B_sheet.png and truckpick_overview.png. Its throwaway model is C:\OLD_D\Alone\.claude\worktrees\agent-a3ead8d5ccfde51ed\truckpick.gd (read-only, take what is useful). Tall upright full-width cab, short high dump bed with a swept-up tail and dark ribs, faded yellow and dark steel, hazard-striped bumper, grille, round lamps, two beacons, small Sol lettering, rust spots. What the picture shows but the table lacks (shield over the cab, step ladders, beacons, bumper) becomes part of a listed part, or a part of its own if it would really be taken off; keep near 55 loads, 10 components and 1080 scrap, and report any change. Heavy parts come off in pieces by hand: wheel into tyre and rim, motor into cover and core.

The lift is being built by someone else at the same time. Don't build one. Work with the truck held at two heights by a simple test stand of your own (0 and 1.45 m up), carried under its chassis rails, never by its wheels, and list in the vehicle's data where the lift's arms carry it. Points that speak of the lift itself (going up and down at every stage) wait for the joining; say so in the report. The high-work rule (choice 4: over 2.2 m above the player's feet is too high) counts for this truck, not for the small car. With the truck down none of the underside can be reached; up, the player (1.8 m) walks upright under it. You may add rubber in scripts/factory/scrap_line.gd as the brief says; otherwise stay out of main.gd, contract, truck_layout and building files. Keep tests/affected.ps1 and verify.ps1 lines together.
tools/Mining truck.cmd opens a yard with it and never touches the player's saves.

Save working states to disk early. Pictures (look skill) as mtruck_*.png in the scratchpad: front, side, back, in the cab, below when raised, half and nearly fully dismantled. Open them and compare with the picked picture. -Changed once at the end. Don't commit. Report as in your role with worktree path and branch.

----

2026-12-29T20:54
The coordinator sent a message while you were working:
The computer crashed and stopped you; continue with the mining truck. Your worktree holds no changed files and still stands on eb32b7c: move its branch to master fed57ab first. If an import was cut off, delete only your own worktree's .godot folder and import again. NEW RULE for every game run, also -Changed: use OLDPC-TEMP\old\run_game.ps1 instead of godot_queue.ps1, with the same parameters (-Project, -GodotArgs, -Suite, -Changed). It lets two runs go at once; waiting is normal, so run it in the background and keep working. Never start the game another way, and prefer --headless when no picture is needed. Save to disk early and often. The brief is unchanged.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with the mining truck. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again. Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The brief is unchanged.

Address this before completing your current task.
