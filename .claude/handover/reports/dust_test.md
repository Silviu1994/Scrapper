**Dust round: second check (stopped early for the PC move)**

**What you would see:** the windblown dust no longer gets inside the truck or cab, and it passes unbroken in front of the windshield, the open house-side door and the ramp, on both truck lengths. I found nothing that blocks playing it. One of the three start-and-quit runs is missing.

The change is **uncommitted** in `C:\OLD_D\Alone\.claude\worktrees\agent-aceb2b9f0e1649f61` (branch `worktree-agent-aceb2b9f0e1649f61`, on eb32b7c). Git alone will not carry it to the other PC: commit it (if the developer agrees) or copy that folder. I changed nothing in the project.

**Points**
- **No dust inside, short truck: works.** The cab floor picture after the fix matches the picture with dust off. An earlier measurement (`light.txt`) shows the inside views, shut and open, are identical with and without the removed step.
- **No dust inside, 7-panel truck: works.** With a still puff placed inside, the trailer view changed by 0.00% of pixels against dust off. The cab view changed by 3.78%, all at the left and right window edges (dust outside seen through the glass).
- **Puffs unbroken over windshield, house door and ramp: works**, short and 7-panel. No holes in `dustfix_sheet.png` or in my `long_sheet.png`.
- **Soft edges where dust meets something solid: works** in the views I looked at.
- **Outside dust as it was: works to the eye, but not exactly the same.** Before and after look alike in the pictures. See problem 1.
- **Truck suite 164/164:** reported to me, not rerun or read by me.
- **Sol yard, Test Yard pictures, turned truck, after the last shader fix: not checked.** Earlier testers took pictures of them on an earlier version; I did not judge them.
- **Frame cost: not checked on the final code.**

**Start-and-quit (Test Yard, window closed the normal way): 2 seen on the final shader, both EXIT 0** (00:11 and 00:22 on 30 Dec). A third was stopped by the queue jam before it started, and my retry was stopped before any run gave a result.
- The player's `custom_plot.json` and `sol_save.json` did not exist before or after the first set.
- Six earlier quits with `--quit-after` and two truck picture runs also ended with EXIT 0, but on the shader before the last fix.
- My picture script, which swaps no shaders, exited 0 once.

**Is the -1073741819 crash the game or the script?** Not proven. No normal quit has crashed, and the crashes reported were in scripts that swap shaders while running, which the game does not do. The builder's picture script without the swap (`noswap.gd`) has no recorded result.

**Diff:** nothing unasked. It has the shader, `desert.gd` passing the truck's inside boxes, `TruckLayout.inside()`, three named size constants replacing numbers, the `tests/affected.ps1` mapping and new checks in `tests/truck.gd`.

**Problems, worst first**
1. **Outside dust is slightly thinner near the ground and truck.** `data/materials/dust.gdshader` line 101 fades it below 0.5 m (`SOFT_GROUND`), and line 100 fades it within 0.4 m of the truck walls (`SOFT_WALL`). An earlier tester's ground views showed the dust effect mostly a few percent weaker than eb32b7c, up to about 14% in one. Only a person can say whether this is noticeable.
2. **The new check would not catch a broken shader.** `tests/truck.gd` lines 258-260 only check that the uniform names appear in the shader code. From reading it, removing `* clear` at shader line 102 would still pass while dust blew inside. Only pictures show that.

**Still to check**
1. One more normal start and quit of the Test Yard: `-GodotArgs "--path . -- --test-yard=clean"`, then close the window.
2. Play: stand in the cab and trailer while dust drifts, doors open and shut.
3. Watch the windshield, house door and ramp from outside over a few gusts.
4. Look at the ground haze at eye height and say whether it is too thin.
5. Glance at the Sol yard and a moved or turned truck.

**Scripts worth keeping** (both scratchpads are temporary, so copy them before the move)
- `OLDPC-TEMP\new\dusttest\long.gd`: 7-panel pictures with and without dust, no shader swap.
- `OLDPC-TEMP\new\dusttest\quits.ps1`: start and close the window. It is now set to runs 2 and 3.
- `OLDPC-TEMP\old\dustfix_shots.gd`: before and after pictures. It needs `dust_old.gdshader` beside it, which is the eb32b7c shader.

**Pictures**
- `OLDPC-TEMP\new\dusttest\long_sheet.png` (dust, no dust, difference; the separate `long_*.png` files are beside it)
- `OLDPC-TEMP\old\dustfix_sheet.png`
- `OLDPC-TEMP\old\dustfix_sheet_long.png`

My background runs are finished or stopped, and I saw no game or script of mine still running.
