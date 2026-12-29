2026-12-29T20:18
Build one round of Scrap Town: A4, the workbench and the tool cabinet. Work only in your own worktree. It must start from master fed57ab (`git log -1`); if your clean new worktree stands on another commit, move its own branch to master first and nothing else. The project moved to C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; run one import first.

The brief is C:\OLD_D\Alone\docs\requirements\truck-garage.md (uncommitted, read it there, read-only): the rows "Workbench" and "Tool cabinet" in "The rest" (sizes, parts, scrap, fasteners), "Where each may stand", and round "A4" with its done-when. The developer picked: "A long steel bench with drawers and a tall cabinet on wheels", both to be taken apart. The option they picked said "on wheels", so the cabinet stands on four small castor wheels: include them in its look and count them in the box, without extra loads. Follow .claude/skills/appliance/SKILL.md before designing.

Look: used mine workshop steel, worn Sol cream, dark steel and orange, wood top on the bench, a real vise, hooks on the back panel; docs/DIRECTION.md. Not in this round: loose tools and boxes, using the vise.

They are library objects like the other furniture and can be carried whole. tools/Garage furniture.cmd opens a yard with both and never touches the player's saves. Other builders are working on a vehicle lift, contract files and the truck; stay out of vehicles, main.gd, scrap_line.gd, and keep lines in tests/affected.ps1 and device_catalog.gd together so they join easily.

Pictures by .claude/skills/look/SKILL.md, named bench_*.png in OLDPC-TEMP\old\: each whole, half taken apart, drawers out, both side by side with the player's view. Open them yourself. -Changed once at the end. Don't commit. Report as in your role, with worktree path and branch.

----

2026-12-29T21:00
The coordinator sent a message while you were working:
The tester agrees with most of it. Fix these in the same worktree:
1. The bench shelf hangs in the air: ends 2.5 cm short of the end rails, no front rail there, a gap to the back rail and posts. Let it rest on rails you can see.
2. The cabinet's drawers and shelf have nothing under them (16 mm of air to the runners, no ledges for the shelf). Give drawers runners that touch and the shelf ledges or pins.
3. The bench top's screws sit in the plank ends. docs/TASTE.md: screws at the side "will screw nothing. They belong underneath". Undo the top from below, as with the dining table and desk; everything else is off by then, so it can be turned over.
4. Look: castors clearly bigger, so that it reads as a cabinet on wheels; the same rust blotch must not repeat on the three drawers and both doors; the drawer unit in the hands shows its fronts.
5. Pegboard: aiming at it from the front only says "Aim at a fastener". If the game already has a way to say the fasteners are behind or below, use it; don't invent one.
Add a check that finds a part of these two pieces with nothing under or behind it, if that is simple. From now on run the game through OLDPC-TEMP\old\run_game.ps1 (same parameters as godot_queue.ps1). Testing mode for the two pieces and the furniture suite once. New pictures under the same bench_*.png names; open them. Don't commit. Report briefly.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; finish the five fixes for the workbench and the tool cabinet. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again. Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Then report briefly.

Address this before completing your current task.
