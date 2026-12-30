2026-12-29T20:37
Build round B4 of Scrap Town's depot: sit down at the wheel, and the travel menu. Work only in your own worktree, starting from master fed57ab (`git log -1`; if your clean new worktree stands elsewhere, move its own branch to master first and nothing else). The project is in C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; one import first. Temporary files only in your own folder in OLDPC-TEMP\old\, never /tmp.

You need round B1 (the job minimum) underneath. It is finished but uncommitted in C:\OLD_D\Alone\.claude\worktrees\agent-a5db74478f44d995d. Read it only: bring its changes and new files into your worktree as a patch (leave out *.import), keep a copy of the patch in your scratchpad folder, and at the end save your own difference as a second patch.

Brief (uncommitted, read there, read-only): C:\OLD_D\Alone\docs\requirements\depot.md: Settled, Choices (1 is picked: FINISH stays at the back of the workshop, then the player walks to the wheel; for 5, 8, 10, 15 use the suggested default), round B4 with rules and done points, "Notes for the builder".
In the developer's words: "Yes, sit down", "that will open the meniu to go to other jobs, go to the house or the depo". E sits, E, Esc or a walking key stands up. The own house isn't shown yet.
Build the screen as a frame with pages. Travel is the first page; Sell, Buy and Bill get their place in it but stay dark ("At the depot"): the selling page is being built by someone else at the same time and is put in later, so a page must be easy to add. The brief lets B4 follow B2 (kept parts); that is being built in parallel too, so ask "is there room for this job?" through one function that says yes for now. The list of places comes from data, so that the truck garage and the depot's bay can be added as entries, with a condition that can keep an entry dark and say why.
Look: a sturdy retro Sol dashboard screen that fits the cab, one side of the view, windscreen free (docs/DIRECTION.md). The cab is 5 m, the seat stands between the two side doors; standing up must never leave the player in something.
You are the main one to change scripts/main.gd in these rounds; others keep their changes there small. The contract board goes away only as far as the brief says for B4.

Pictures (look skill) as seat_*.png in the scratchpad: sitting with the travel page during a job (dark, with what is missing), with the job finished, at 1600x900 and 1920x1080, and the view when standing up. Open them. -Changed once at the end. Don't commit. Report as in your role, with worktree path, branch and the two patch files.

----

2026-12-29T20:54
The coordinator sent a message while you were working:
The computer crashed and stopped you; continue with the seat and the travel menu. The crash blanked files in your worktree: 19 of those you had patched in from round B1 (among them scripts/main.gd, scripts/ui/hud.gd, scripts/factory/job_rule.gd) now hold only zero bytes, and so may the patch in your scratchpad folder. Check whether you had work of your own there, keep that, then put the rest of your own worktree back to fed57ab and make the patch again from C:\OLD_D\Alone\.claude\worktrees\agent-a5db74478f44d995d, which is intact (its builder is adding the iron cap at this moment in the job rule and its check). Delete only your own worktree's .godot folder and import again. NEW RULE for every game run, also -Changed: use OLDPC-TEMP\old\run_game.ps1 instead of godot_queue.ps1, with the same parameters (-Project, -GodotArgs, -Suite, -Changed). It lets two runs go at once; waiting is normal, so run it in the background and keep working. Never start the game another way, and prefer --headless when no picture is needed. Save to disk early and often. The brief is unchanged.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with the seat and the travel menu. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again.
Round B1 is now committed on master as 6285fbd, including the iron cap and a refusal in scripts/player/device_tool.gd that your copy may lack. First save your own difference in your scratchpad folder, then put your own work on top of 6285fbd in your worktree (move only your own branch), so that git diff shows just your round.
Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The rest of the brief is unchanged.

Address this before completing your current task.
