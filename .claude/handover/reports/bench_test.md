**Verdict: not ready.** One of the asked-for repairs does not work: the drawer unit in the player's hands shows its blank back, not its drawers. Everything else asked for is repaired.

Folder: `C:\OLD_D\Alone\.claude\worktrees\agent-aa1d0dcc68b5e69a8`. I changed nothing in it.

**Problems, worst first**

1. **The drawer unit is held backwards.** Take the vise and pegboard off (or just the drawer unit) and hold it: you see a plain dark box with two lugs on its left side, no drawers.
   - The builder's own `bench_drawer_unit_held.png` shows this, and I reproduced it: the direction of the fronts in view space is (0, 0, -1), away from the player.
   - `loosen()` at `scripts/salvage/workbench_art.gd:76-78` does run, but `Basis.IDENTITY` points the fronts the wrong way. It needs a half turn (`Basis(Vector3.UP, PI)`) or a tilt that lays the fronts up. The comment "lies with its fronts up" is also wrong.
   - No check covers it, so the suite passes. I did not check how it sits on the ground, cart or rack.
2. **Minor, introduced by the screws-from-below repair:** on the assembled bench, the drawer unit's case passes 15 mm through the two right-hand corner plates and swallows the heads of those two screws.
   - The case top is at 0.85 m; the plates are 0.835-0.855 and the heads 0.825-0.835 (`workbench_art.gd:31-32`, `workbench.tres` drawer_unit).
   - It is hidden inside the case, and the drawer unit comes off before the legs, so the player should not see it. A slightly lower or shorter case fixes it.
3. **Very minor:**
   - The end rails stop 2.5 mm short of the front posts. They are held through the long rails and it does not show.
   - The cabinet's back panel has its screws behind, but aiming at it from inside still says "Aim at a fastener". Only the pegboard got a message. I did not take a picture of this.

**The first check's findings**

| Repair | Result | What showed it |
|---|---|---|
| Bench shelf rests on rails | Works | By the numbers its underside and the rail tops are both at 0.175 m, with rails on all four sides. `bench_bench_end.png` |
| Drawers on runners, shelf on ledges | Works | Runner tops meet the tray bottoms exactly (1 cm overlap each side); ledge tops meet the shelf at 1.3275 m. `bench_tool_cabinet_03`, `05`, `06` |
| Top screws from below | Works | Four screws go up through corner plates into the wood; the bench must be turned over. `bench_workbench_05_turned_over.png` |
| Castors bigger | Works | `bench_cabinet_castors.png`, `bench_cabinet_near.png` |
| Rust differs on drawers and doors | Works | Separate seeds, different blotches in `bench_cabinet_near.png` |
| Drawer unit shows its fronts in the hands | **Broken** | Problem 1 |
| Pegboard says where its bolts are | Works | "Four bolts at the back", `bench_pegboard_card.png` |
| Check for parts with nothing under them | Works, limited | It would catch a gap under a drawer or shelf. It only asks that some piece of a part touches, and skips parts standing on the floor, so a single floating bar or ledge would pass |

**Screws:** all of them go into something.
- Vise bolts go into the top, pegboard bolts into the back posts, drawer bolts through the end rail into the lugs, top screws into the wood, door screws into the front posts, back screws into the back posts.
- Testing mode confirms each can be reached, with nothing lying over it at the moment it can be taken.
- The pegboard and cabinet back screws face the wall, so the player has to carry the piece out first.

**Done when:** both come apart with the right scrap (60 and 80), and the suite shows the cabinet refused inside the bench and set down on open ground. Pictures were looked at. The "back against a wall, 1 m free" rule is only recorded on the recipes; the game does not enforce it, which matches "written into the library".

**Against the developer's words:** it is a long steel bench with drawers and a tall cabinet on wheels. The bench has a wooden top and a small two-drawer unit at one end.

**Results**
- Testing mode, headless, both pieces (my run): `85/85 passed`.
- My held-drawer run: `1/1 passed` (it only takes the picture and reads the direction).
- Builder's runs, not repeated: `furniture 874/874 passed` and teardown `10/10 passed`. No project file changed after those pictures.
- `-Changed` was last run before the repairs, and the repairs also touched `scripts/salvage/appliance.gd` (the pegboard message). Only furniture was rerun since.
- `git status` also lists nine `.import` files. The diff shows only line-ending warnings for them; leave them out of any commit.

**Pictures**
- Builder's: `OLDPC-TEMP\old\bench_*.png`
- Mine: `OLDPC-TEMP\new\benchtest\held.png` (script `held.gd` in the same folder)

**For a person to judge:** whether the two look worked on rather than new, whether carrying the bench away from the wall to reach the back bolts is annoying, and whether the wheels read as big enough.
