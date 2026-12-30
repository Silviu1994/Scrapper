2026-12-29T19:36
The project moved from D:\GitHub\Alone to C:\OLD_D\Alone. The old folder D:\GitHub\ still exists: never read, write or run anything there. If a script, cache or link still points to D:\GitHub, report it.

FIRST, a start check in C:\OLD_D\Alone (main folder; it has unsaved files that aren't yours, leave them alone):
- note `git status --short`, run the import once through the queue: powershell -NoProfile -ExecutionPolicy Bypass -File C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 -Project C:\OLD_D\Alone -GodotArgs "--headless --path . --import", then start headless once with -GodotArgs "--headless --path . --quit-after 120". Report errors. If the import changed *.import files that were clean before, restore only those.

THEN build this round in the worktree C:\OLD_D\Alone\.claude\worktrees\agent-aceb2b9f0e1649f61 (branch worktree-agent-aceb2b9f0e1649f61, clean, starts at eb32b7c). Always give the queue script -Project with that folder, and use the queue script from C:\OLD_D\Alone. Don't commit.

ROUND: no windblown dust inside the truck.
Problem: the dust puffs drift through the truck's walls and floor, into the trailer and the cab, and where a puff cuts through a wall or floor it leaves a hard edge that looks like the ground shining through. The dust is CPUParticles3D "WindblownDust" in scripts/sites/desert.gd (dust_mesh, _dust, track_crawler already follows the truck), shader data/materials/dust.gdshader, 10 x 2.2 m billboards. Other users: look for dust_mesh, plot_yard.gd, industrial_horizon.gd, site_manager.gd.
What the player should see, and how we know it's done:
1. Standing in the trailer or the cab, no dust haze inside, with doors and ramp open or closed. No band or hard edge on floor, walls or steps.
2. Looking out through the windshield, windows, open side doors and the ramp opening, dust still blows outside over the yard.
3. From outside, dust still drifts past and around the truck, the same colour, amount and speed as now, and fades softly where it meets the truck, houses, objects and the ground instead of a hard cut line.
4. It keeps working where the truck stands elsewhere (Sol yard, Test Yard, plot) and turned another way: the space kept clear comes from the truck's own measurements in truck_layout.gd (trailer and the 5 m cab), not loose numbers.
5. No visible cost: check the renderer in project.godot first; a soft edge from the depth texture must work in that renderer. No new system or library.
Must not change: the look of the yard, soil, sky, truck; the cab and its doors.
Code details are yours. A gentle way is to work per pixel in the dust shader: fade where the visible point lies inside the truck's box, plus a depth fade; but note that a puff outside seen from inside must remain, and one between the camera and the inside must not smear over it.
Checks: add a check for the new behaviour to the suite it belongs to and map files in tests/affected.ps1 if needed. Run -Changed once at the end. For pictures follow .claude/skills/look/SKILL.md, save them in OLDPC-TEMP\old\ named dust_*.png: inside the cab looking down at the floor and forward, inside the trailer, out through an open side door, the truck from outside, each before and after from the same spot and moment. Open them yourself.
Report the start check first, then as in your role.

----

2026-12-29T21:05
The coordinator sent a message while you were working:
The tester found the inside clean, but from outside a puff in front of the truck now has sharp holes over the windshield, the open side door and the ramp opening, and a long trailer shows dark dashed lines. See OLDPC-TEMP\old\dusttest_sheet_ramp_zoom.png and dusttest_sheet_cut_cab_window.png.
Cause: in data/materials/dust.gdshader fragment(), the line with step(0.0, outside_truck(<seen point>)) removes dust whenever what lies behind it is inside the truck. Fix tried by the tester: delete that step and keep `float clear = smoothstep(0.0, SOFT_WALL, outside_truck(here));`. The inside stayed equally clean in 18 views. Correct the comment too.
Also: the check in tests/truck.gd passes with the old shader, so it doesn't test the fix. Make it test what the shader does (for example the same distance rule for points inside, in front of and beside the truck, taken from one place), or say plainly that only pictures can. Name the small margins in Layout.inside(). If the frame cost drops easily (0.4 to 0.7 ms more now), do it; otherwise leave it. Keep the ground fade.
Same worktree C:\OLD_D\Alone\.claude\worktrees\agent-aceb2b9f0e1649f61. Run through OLDPC-TEMP\old\run_game.ps1 (same parameters as godot_queue.ps1). Only the truck suite, and pictures dustfix_*.png of: the ramp opening, windshield and house door from outside with a puff in front, a 7-panel trailer, and cab floor from inside. Open them. Don't commit. Report briefly.

Address this before completing your current task.
