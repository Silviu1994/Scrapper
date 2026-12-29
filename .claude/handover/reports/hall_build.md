**Tall hall (A5): saved and stopped. The fix for the ladder is written but has not been tested.**

**Where:** `C:\OLD_D\Alone\.claude\worktrees\agent-a83a62ee8e7821511`, branch `worktree-agent-a83a62ee8e7821511`, on fed57ab. Nothing is committed. All the work is uncommitted and untracked files, so copy the whole folder to the new PC. A clone or pull will not carry it.

**Built**
- `tools/Mine hall.cmd` opens a 12 x 12 x 4.2 m mine hall: 74 sheets and door leaves come off, and the steel frame stays.
- The pieces: `data/halls/tall_hall.tres`, `scripts/salvage/hall_plan.gd` and `hall_art.gd`, the 2 m sheet, upper strip and roof sheet in `data/objects/building_modules.tres`, and the suite `tests/tall_hall.gd`, registered in `verify.ps1` and `affected.ps1`.

**The failure and the fix**
- With all sheets on, the player really could not get onto the roof. This was the game, not the check.
- The upper strips' top bolts are at 4.11 m, and their click area stuck out 9.3 cm. It stopped the climb at 3.64 of 3.70 m on all four walls (confirmed by `probe.gd`).
- **Fix:** `socket_depth` 0.066 on `wall_strip` (`building_modules.tres`). The field is passed through in `modular_building.gd` and read in `_sheet_bolt` in `scrap_component.gd`, default 0.12 as before. The bolts look the same. The edits are whole.
- The check was not changed. By the numbers the climber now clears the bolts by 1.4 cm.

**Not in the middle of any edit.** I was running `-Changed`, started 00:23 on 30 December, and stopped it before any result. No process of mine is left, and the `*.import` files are restored.

**Check results**
- Last complete `-Changed`, **older than the fix:** 13/14 in `tall_hall`, the one failure being the climb. Also passed: suite choice 68/68, import, startup, `plot_smoke` 71/71, `family_house` 188/188, `shredder_feed` 71/71, `empty_plot` 66/66, `key_bar` 53/53. Log: `OLDPC-TEMP\old\hall\changed.log`
- Nothing has run since the fix, so `tall_hall` has never passed in full. Its checks after the first climb (stripping all sheets, roof, frame) have not been seen passing in that last log as far as I read it.

**Done points**
1. Strips with ladder and hand tools, 74 loads, 3520 scrap, frame stands: **not confirmed.** Needs the run.
2. Raised truck stands inside with free room above: the check is written, using a 3.0 x 7.0 m box at 3.85 m. The last run had only the climb failing, and this check comes before it.
3. Family house unchanged: **not confirmed by comparison.** `family_house` passed 188/188 before the fix.
4. Pictures: **done.** I opened outside, inside to the door, half stripped, bare frame, from the roof and arrival. The fix changes nothing visible. They are `hall_*.png` in `OLDPC-TEMP\old\`.

**Left to do**
1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File C:\OLD_D\Alone\.claude\scripts\one_run.ps1 -Project <worktree> -Changed` once. `scrap_component.gd` is now changed too, so the shared suites may be picked up. Expect `tall_hall` to pass.
2. If the climb still fails, look at the strip bolts first.
3. Compare the houses before and after. Run `dump.gd` headless on the worktree and match these values from the untouched copy (`...\987449194370\scratchpad\hall\base`):

| What | Parts | Scrap | Hash | Layout |
| --- | --- | --- | --- | --- |
| street | 703 | 11897 | 2862918460 | 4136432904 |
| family_house | 426 | 10002 | 4121589689 | 38474299 |
| kitchen | 107 | 2488 | 3281451082 | 2882231209 |
| bathroom | 105 | 2488 | 1102280910 | 1173397351 |

4. Restore any `*.import` files the runs rewrite.

**Worth keeping from the scratchpad** (temp folders, so copy them if wanted)
- `...\987449194370\scratchpad\hall\dump.gd`: the house comparison. The table above holds the values to match.
- `...\987449194370\scratchpad\hall\probe.gd`: shows what blocks the climber at the top of the ladder.
- `...\987449194370\scratchpad\hall\preview_shot.gd`: takes the arrival picture.

**For the developer to notice**
- The upper strips' bolts have a smaller click area in depth only.
- A strip bolt left half unscrewed sticks out 3.5 cm more and could stop the climb there until it is finished. I worked this out from the code and did not try it.
- The card in the Mine hall yard reads "6 x 6 x 3 m cells", although the hall is 4.2 m high. I did not change it.

