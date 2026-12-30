2026-12-29T20:54
Build rounds B2 and B3 of Scrap Town's depot: your parts stay yours, and selling components from a list. Work only in your own worktree, starting from master fed57ab (`git log -1`; if your clean new worktree stands elsewhere, move its own branch to master first and nothing else). The project is in C:\OLD_D\Alone: never touch D:\GitHub, even if your instructions name it.

EVERY game run, also the import and -Changed, goes through OLDPC-TEMP\old\run_game.ps1 (powershell -NoProfile -ExecutionPolicy Bypass -File ...) instead of godot_queue.ps1, with the same parameters: -Project <your worktree> and one of -GodotArgs "...", -Suite "a,b", -Changed. The computer crashed under load today, so it lets two runs go at once; waiting is normal, run it in the background and keep working. Never start the game another way; prefer --headless when no picture is needed. One import first (--headless --path . --import). Save to disk early and often. Temporary files only in your own new folder in OLDPC-TEMP\old\kept_parts\, never /tmp.

You need round B1 (the job minimum) underneath. It is finished but uncommitted in C:\OLD_D\Alone\.claude\worktrees\agent-a5db74478f44d995d. Read it only: bring its changes and new files into your worktree as a patch (leave out *.import), and keep a copy of that patch in your folder, so that your own work can be told apart from it: at the end save your own difference as a second patch. A cap on the iron asked for is being added there now; ignore it.

Brief (uncommitted, read there, read-only): C:\OLD_D\Alone\docs\requirements\depot.md: Settled, Choices (1 to 3 are picked; for 4, 9, 11, 12, 13 use the suggested default), "First prices", "How it fits together" with the version 4 save and "A job that can't be finished", rounds B2 and B3 with done points, "Notes for the builder". Also "What the save needs" in game-start.md: provide its two sections (name, start) in the save now, with their defaults when missing; nothing uses them yet.
Settled by the developer: a new save version, the old one set aside; unsold ingots and components stay on the rack, also after closing the game; one row per kind, sell one, the row, or everything; Sol's quarter comes off every sale.

The selling list goes on today's booth screen, but build the page as its own piece that can be put on another screen unchanged: at the same time someone else builds a screen at the driver's seat, where it moves later. Someone also builds the contract sheet and badge (needs the name from your save: offer simple read and write functions for the name and the start state) and the loading bay map. Keep changes in scripts/main.gd small; others change it too.
Never touch the player's own files in user://; tests use temporary paths.

Pictures (look skill) as parts_*.png in the scratchpad: the list with many kinds, after selling a row, a rack with kept parts at a new job, refusing a job without room. Open them. -Changed once at the end. Don't commit. Report as in your role, with worktree path, branch and the two patch files.

----

2026-12-29T21:17
The coordinator sent a message while you were working:
The laptop switched off under load and stopped you; continue with kept parts and the selling list. Your changed files were checked and none is blanked. If your .godot cache is broken, delete only your own worktree's and import again.
Round B1 is now committed on master as 6285fbd, including the iron cap and a refusal in scripts/player/device_tool.gd that your copy may lack. First save your own difference in your scratchpad folder, then put your own work on top of 6285fbd in your worktree (move only your own branch), so that git diff shows just your round. Then one patch file at the end is enough.
Every game run goes through OLDPC-TEMP\old\run_game.ps1, which again lets only two runs go at once, as the developer asked: never start the game another way, don't repeat runs you already have, prefer --headless, and run it in the background while you work. Save often. The rest of the brief is unchanged.

Address this before completing your current task.
