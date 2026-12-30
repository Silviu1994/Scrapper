**A1 vehicle lift: check report**

**Verdict: not ready.** The lift's logic passed everything I ran, but the orange carriage drives straight through the lift button.

**What the player gets.** `tools/Vehicle lift.cmd` opens a yard with the Sol hatchback on a two post lift. Looking at the button on the left post shows "Vehicle lift / [E] Raise the car". E raises the car, and pressing again lowers it.

**State of the work.** The work is **uncommitted, partly untracked**, in `C:\OLD_D\Alone\.claude\worktrees\agent-ad4c6a2eb91ae2109` (branch `worktree-agent-ad4c6a2eb91ae2109`, on fed57ab). It has to be committed or copied before the PC move. I changed nothing in the project. None of my runs, waits or monitors are still active.

**Done points** (from `docs/requirements/truck-garage.md`, round A1, in the main folder)
1. **Ten times up and down, every part back with the same owner and progress: works.** The lift suite checks this with a half-undone hood bolt and a hanging door, comparing position, parent, bolts and ownership.
2. **Player under, on and beside it, ladder, worktable, cart and loose part each stop it, before the start and halfway: works** in the suite (all seven cases, nothing moved). I also saw "The wheel is in the way" in a picture. One gap found by reading is problem 3.
3. **Hanging door rides along and can be taken, whole car comes apart up and down: works** in the suite. It calls the unscrewing directly, so it does not show that a player can reach each fastener at both heights.
4. **Walks upright under it, 2.05 m free under the belly, pictures of both positions: works.** The suite walks through two ways without crouching. 2.05 is belly 0.2 plus a 1.85 rise. I looked at both positions. The arms sit lower (underside about 1.91 m, computed), still above the 1.8 m player.

**Suite results as printed**
- My run on the final files: `Suite choice 68/68 passed, 878 files mapped`, `lift 49/49 passed`, `car 37/37 passed`, `empty_plot 66/66 passed`, `Passed 152 checks.`, EXIT 0
- Testing mode `--pieces toy_box` (headless, for the `scrap_town.gd` change): `36/36 passed`, EXIT 0
- `shredder_feed 71/71 passed`: the builder's run at 23:27. I did not repeat it, as its files had not changed since.
- The builder's lift run was older than the last save of `lift_art.gd`, so the lift suite above is the one that counts.

**Problems, worst first**
1. **The carriage swallows the button (seen).** As the car goes up, the orange sleeve passes over the button, and around halfway the button sits inside an orange block (`button_55.png`, also the builder's `lift_halfway.png`). The sleeve reaches x 1.99 and z ±0.17, while the button starts at x 1.95 and height 1.25.
   - Where: `scripts/vehicles/vehicle_lift.gd` (button placement in `_build`) and `scripts/vehicles/lift_art.gd` (`SLEEVE`, `carriage`).
   - The button has to stick out past the sleeve, for example on a bracket, or stand off the post.
2. **Related overlaps (by the numbers, not clearly seen).**
   - With the lift up, the sleeve cuts about 4 cm into the black motor box.
   - The thin cable strip runs through the button's edge and inside the sleeve.
   - Both are in `lift_art.gd`, `posts`.
3. **A thrown part is invisible to the lift while in the air (reading only, not reproduced).** The body stays switched off until the flying art arrives (`scripts/player/throwing.gd`, `launch`). Throwing something under the car in the last moment of a descent could leave it inside the car.
4. **Stopped halfway, car parts still say "Wait for the lift" (reading only).** The lift counts as moving while it waits (`vehicle_lift.gd`, `holds`; `scripts/salvage/scrap_town.gd`, `_on_moving_lift`). It may wait forever, and only the button card says why. This fits the written rule but may confuse.
5. **Placement rules are missing.** The requirements say "where it may stand" is written into the library with the piece. The new "Vehicle lift" section of `docs/VEHICLE_LIBRARY.md` does not have them.
6. **Not in the testing mode.** `CLAUDE.md` asks for a new thing to be shown there. I found no testing mode name for the lift, only its own yard.
7. **For the mining truck next (reading only).**
   - Any vehicle can give its word, belly height and four lift points.
   - The arms stay at 0.1 m, so a 0.6 m belly would rest on four thin stems about 44 cm tall, which may not look like it carries 7 m of truck.
   - The posts are fixed, leaving about 11 cm between a 3 m truck and the sleeves.
   - The posts are labelled "SOL 2 t".
   - The lift is only created by the preview script, not placed from map data.
8. **For joining later (reading only).** With no contract running, E on the button does nothing (`scripts/main.gd`, `use_station`). The test yard always has a contract.
9. **Commit hygiene.** Nine `.import` files under `audio/radio` and `data/materials` show as modified with only line-ending differences. Leave them out.

**Does it match the request?** "On a lift that goes up and down with a button": yes. The car can be walked under, and the rubber pads reach the belly, so it looks carried (`pad_side.png`, `pad_front.png`). Working on the truck from below comes in a later round.

**Still to check**
1. After fixing the button, look at it at down, halfway and up.
2. See the halfway-stopped state: raise the car, stand clear, press to lower, put the ladder under it at about halfway. Then look at the button (expected: the reason) and at a car part ("Wait for the lift"). My screenshot of this failed because my script left the player under the car when it pressed, so the lift never started.
3. Throw a small part under the car just before it lands (problem 3).
4. Press the button with a part in your hands. The code says it presses, but I did not run it.
5. Listen to the motor hum, which headless runs never play.

**Only playing can judge:** whether it feels heavy and safe, whether 6 seconds is right, whether the small button is easy to find, and whether it is right that the lift carries on by itself once you step out of the way.

**Pictures**
- Mine are in `OLDPC-TEMP\new\lifttest\`: `button_down.png`, `button_55.png`, `button_100.png`, `pad_front.png`, `pad_side.png`, `waiting_part.png` (not actually a waiting state).
- The builder's are in `OLDPC-TEMP\old\`, named `lift_*.png`.

**Script worth keeping:** `OLDPC-TEMP\new\lifttest\views.gd` takes the button and pad views. Before its `lift.press()` it needs one line moving the player clear of the car. It is in a temp folder, so copy it if you want it on the new PC.

**Runs:** my first screenshot run was stopped from your side before it started (`EXIT -1`). I started it once more and it finished, with EXIT 0.
