**Round A4 (workbench and tool cabinet) repairs, stopped to move PC. Only repair 4 of the four is done.**

Folder: `C:\OLD_D\Alone\.claude\worktrees\agent-aa1d0dcc68b5e69a8`, branch `worktree-agent-aa1d0dcc68b5e69a8`, on fed57ab. Nothing is committed, so the whole round (including untracked files under `data\objects`, `scripts\salvage` and `tools`) exists only in that folder. Copy the folder itself to the new PC, or the work is lost. No file is half edited. I restored the rewritten `*.import` files. I have no run, wait or monitor left running.

**The repairs**
1. Drawer unit held backwards: **not done**. No code changed.
2. Drawer case passing through the corner plates: **not done**.
3. End rails 2.5 mm short of the front posts: **not done, and I could not reproduce it** (see findings).
4. Cabinet back message: **done, not checked**. I added `"hint":"Four screws at the back"` to the `back` entry in `data\objects\tool_cabinet.tres`. It uses the same mechanism as the pegboard. I chose "screws", not "bolts", because the sheet is screwed on.

I was not in the middle of any edit.

**Checks**
- The only run was my headless probe, at 00:23: exit 0, 1/1 passed. It ran before the hint edit could matter to it and tests none of the repairs.
- `-Changed` has not been run on the current state. `scripts\salvage\appliance.gd` also changed since it last ran, as the brief said.
- No pictures were taken.

**Left to do**
1. **Drawer unit in the hands** (`scripts\salvage\workbench_art.gd`, `loosen()`, about line 76).
   - The probe measured the "Drawers" node's front as view-space (0, 0, +1), toward the player, with tool, hand and shell all unrotated. The brief says (0, 0, -1).
   - The tester's `held.png` still shows a dark box with the lugs on its left face. It was taken after the last edit to that file.
   - My untested guess: the meshes are batched into a MultiMesh under the shell when the part is built, so turning the "Drawers" node moves nothing drawn. Confirm this from where the drawn meshes or instances are, not from the node's direction.
   - Fix it and correct the comment. The new check in `tests\furniture.gd` (`_garage()`) should fail on the drawn drawer fronts facing away, not on the node's basis.
   - Then look at it on the ground, on the cart and on a flat top such as the bench top.
2. **Overlap.** My proposed fix, not yet applied:
   - In `data\objects\workbench.tres`, set the `drawer_unit` size to (0.56, 0.27, 0.56), center y 0.685, points `(-0.14,0.015, 0.14,0.015)`. The bolts and the holes in the frame then stay at 0.70, and the case top becomes 0.82, under the screw heads at 0.825.
   - In `_drawers()`, make the case 0.27 high, the fronts about 0.118 high at levels ±0.065, and move the lugs to y +0.015.
3. **End rails.** If they still look short, lengthen all the end rails in `_bars()` from 0.545 to 0.555 deep, so they run 5 mm into the posts.
4. **Pictures and checks.** Take one windowed run of pictures (drawer unit in the hands, on the ground, on the cart, and the bench's right end from below), open them, then run `-Changed` once. Use `C:\OLD_D\Alone\.claude\scripts\one_run.ps1 -Project <worktree>`.

Loads, fasteners, order and scrap must stay as they are (bench 60, cabinet 80). The requirements are in `C:\OLD_D\Alone\docs\requirements\truck-garage.md`, round A4.

**Findings worth keeping**
- **End rails:** the probe printed the drawn frame meshes. The end rails span ±0.2725 and the posts' inner faces are at ±0.2725, so they are flush at both front and back. Any visible notch would come from the 6 mm rounded edges.
- **Scripts** (the scratchpad may not survive the move):
  - `OLDPC-TEMP\new\benchfix\probe.gd` prints the frame meshes and the orientation of the held drawer unit.
  - `OLDPC-TEMP\new\benchtest\held.gd` is the tester's script for the held picture, with `held.png` beside it.

