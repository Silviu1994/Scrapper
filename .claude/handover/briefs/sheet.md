2026-12-29T20:37
Build round S1 of Scrap Town's game start: the contract sheet the player signs, and the ID badge. Work only in your own worktree, starting from master fed57ab (`git log -1`; if your clean new worktree stands elsewhere, move its own branch to master first and nothing else). The project is in C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it. Queue script: C:\OLD_D\Alone\.claude\scripts\godot_queue.ps1 with -Project <your worktree>; one import first. Temporary files only in your own folder in OLDPC-TEMP\old\, never /tmp.

Brief (uncommitted, read there, read-only): C:\OLD_D\Alone\docs\requirements\game-start.md: Agreed, "The contract sheet", "The name", choices 1 (picked: exactly that text), 9 and 10, round S1 with rules and done points, "Notes for the builder". The text's order and words are the developer's pick; the numbers come from data/sol_bill.tres.
The new save (version 4) is being built by someone else at this moment. Don't change the save format. Get and set the name through one small interface of your own that keeps it in memory, and that is put on the real save at the joining; done points 1 and 5 about restarting then wait for that, say so in the report. tools/Game start.cmd opens a new game on the sheet and never touches the player's saves.
The sheet: cream paper like today's bill, the Sol logo on top, clear at 1600x900 and 1920x1080, a signature line where the typed name appears in a handwriting-like way only if an available font can do that with all letters; otherwise the screen's font. Check the letters ș ț ă â î Ș Ț Ă Â Î ş ţ in the screen fonts and in the badge's font. If one is missing, stop and report; don't add a font.
The badge: a library piece, a Sol ID card on a clip or cord beside the wheel, with logo, name, "Trainee". It must be readable from the seat position and standing, and hide neither wheel, dials nor the way to the seat. No photo on it.
Others are changing scripts/main.gd (the seat's screen), the booth's pages, and scripts/factory/cabin.gd may be touched for the seat: keep changes in both small.

Pictures (look skill) as sign_*.png in the scratchpad: the sheet empty, signed with the longest name, the badge from the seat and from the aisle, the bill with the name. Open them. -Changed once at the end. Don't commit. Report as in your role with worktree path and branch.

----

2026-12-29T20:54
The coordinator sent a message while you were working:
The computer crashed and stopped you; continue with the contract sheet and the badge. Your worktree holds no changed files. If an import was cut off, delete only your own worktree's .godot folder and import again. NEW RULE for every game run, also -Changed: use OLDPC-TEMP\old\run_game.ps1 instead of godot_queue.ps1, with the same parameters (-Project, -GodotArgs, -Suite, -Changed). It lets two runs go at once; waiting is normal, so run it in the background and keep working. Never start the game another way, and prefer --headless when no picture is needed. Save to disk early and often. The brief is unchanged.

Address this before completing your current task.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with the contract sheet and the badge from where your last checks were. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again. Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The brief is unchanged.

Address this before completing your current task.
