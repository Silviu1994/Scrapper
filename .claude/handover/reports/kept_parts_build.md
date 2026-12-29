**Kept parts and selling list (depot rounds B2 and B3): stopped for the move. The code is written, every file is whole, but it is NOT ready to commit.** One suite had a failure I never fixed, and `-Changed` has never run.

**Where the work is**
- Worktree: `C:\OLD_D\Alone\.claude\worktrees\agent-ad67871028bb01d79`, branch `worktree-agent-ad67871028bb01d79`, on `6285fbd` (master).
- 36 files, uncommitted. A commit or push made from another checkout will not include them.
- Patch of the whole round, including the new files: `OLDPC-TEMP\new\kept\kept_parts_round.patch` (2264 lines, no `*.import`). It applies on `6285fbd`.
- That patch is in a temp folder, so copy it (or the worktree) to the new PC.
- Brief and requirements: `...\scratchpad\briefs\kept.md`, `C:\OLD_D\Alone\docs\requirements\depot.md` (rounds B2 and B3, uncommitted) and "What the save needs" in `game-start.md`.

**What the player would see**
- Ingots and rack components stay with them: after FINISH, at the next job and after closing the game.
- The booth has a selling list: one row per kind, with sell one, sell the row, or sell everything (asks once). Sol keeps a quarter.
- The contract board refuses a job when there is no room, and says why.
- Save version 4. An old save is set aside.

**What I was in the middle of:** no code edit. I was waiting for the last picture run, the contract board refusing a job. The coordinator stopped it before it started. I stopped my two waits; I have no game running.

**Check results**

All of these ran before I moved the work onto `6285fbd` (about 23:18) and before the last edit to `scripts/ui/sell_page.gd` (23:19). None is current.

| Suite | Result |
| --- | --- |
| `kept_parts` | 46/46 |
| `sol_booth` | 92/92 |
| `sol_yard` | 61/61 |
| `contract` | 33/34. I then updated the old question text in the check, not rerun |
| `tool_shop` | **37/38. "With the iron still unsold, both are bought" failed and is not fixed** |

- `empty_plot`, `render` and the other suites: not run.
- `-Changed`: never run.

**Pictures**, all opened, nothing needing a fix
- In `OLDPC-TEMP\old\`:
  - `parts_list.png`, `parts_after_row.png`, `parts_sell_all_question.png`
  - `parts_rack_yard.png`, `parts_rack_yard_both.png`
- In `OLDPC-TEMP\new\kept\`:
  - `parts_rack_new_job.png`, `parts_rack_new_job_both.png`, `parts_job_player.png`, `parts_finish_question.png`
- The new-job pictures load the job directly with 27 ingots, which the board would refuse in real play. The finish question shows 0 / 0 because the script sets an empty job.
- **Missing:** the board refusing for iron and for components.

**Left to do**
1. In `tests/tool_shop.gd`, function `_failed_write`, look at the last check. My guess, not verified: it still expects `not game.board.open`, the old "dark while iron is unsold" rule. The new rule darkens the board only when the job's iron doesn't fit beside the 20 unsold ingots. Find which part of the check fails before changing it.
2. Take the board pictures. Script: `...\001776897090\scratchpad\kept\pic.gd`, run with `-- board`. Change its `OUT` path on the new PC. Game args: `--max-fps 30 --resolution 1600x900 --path . --script <pic.gd> -- board`. Use the queue (`C:\OLD_D\Alone\.claude\scripts\one_run.ps1`).
3. Import once if the new PC has no `.godot` cache, then restore `*.import`.
4. Run `-Changed` once and fix what fails.
5. Read the diff against the done points (B2 1 to 6, B3 1 to 4), then hand over. I compared them only partly.

**The graphics buffer crash** (`shots2.log` in `...\987449194370\scratchpad\kept_parts\a225510\`)
- Error -10 is Vulkan's "too many objects". The crash was signal 11 after 8211 failed buffer creations, on the AMD integrated graphics.
- The first failures were while building the grass on the first street load, before any part, kept ones included, was drawn.
- The script did not wait long enough for the new map, then hit script errors and hung until the crash. Those errors are its own fault, but they don't explain the buffer failures.
- The same street with 30 kept parts loaded and drew without errors in a run of its own.
- One street load keeps about 7,900 separate meshes for the life of the game: 5853 drums, 1176 boxes, 855 rounded boxes. Most are probably grass blades, each a slightly different size (`scripts/sites/grass.gd` with the caches in `scripts/systems/geometry.gd`). That code predates this round.
- **Can the game cause it?** Not ruled out. The script's path, yard to street, is the normal one. My best guess is that graphics resources were short, with other games running then. A windowed yard-to-street run would settle it.

**Choices the brief didn't settle, for the developer to hear**
- The board's "Minimum payment" still counts iron only, though components now sell.
- The component refusal reads "No room on the rack for this job's N components. Sell first."
- At FINISH, a component in the hands with a full rack stays behind, and the question says so.
- The "Sell your iron at the Sol booth" arrival message is gone.
- The booth window still says "WE BUY IRON".
- A heating element or motor kept from a washer or dryer is drawn as the plain library part.
- Components can't be picked up in the Sol yard.
- A sold-out row stays, greyed, so a double click can't hit another kind.
- No traction motor price yet.

The selling list is its own piece, `scripts/ui/sell_page.gd`, so it can move to the driver's seat screen. The save offers `player_name()`, `set_player_name()`, `start_state()` and `set_start_state()` in `scripts/systems/sol_save.gd`.
