# Scrap Town

First-person salvage game in Godot 4.6.3, typed GDScript. The player is a lone contractor who takes apart
an abandoned colony, and carries what is left into a mobile workshop.

**The heart of it: every day the colony gets emptier while the workshop comes alive.**

## Who you work with

One developer who designs, playtests and decides. Use plain words, keep replies short, and say what they
will see in the game before you say what changed in the code. Say so when something can't be done or
wasn't checked.

Claude uses the roles in `.claude/agents/`. Codex starts at [AGENTS.md](AGENTS.md).
Both teams check [shared requirement ownership](docs/requirements/README.md) before assigning or starting work.
Run `./tools/requirement.ps1 List` and claim the existing ID once across linked worktrees.
Both managers share the [manager procedure](.claude/skills/manager/SKILL.md), project files and test queue.

`/manager` is the developer's single contact for the game: it works out what they want, then runs the `requirements`,
`builder` and `tester` agents in `.claude/agents/`.

## Where things are

- `docs/DIRECTION.md`: mood, houses, families and story rules. Read it before anything visual or story related.
- `docs/TASTE.md`: what the developer said they like, dislike and decided. Read it before proposing or designing anything.
- `docs/ROUNDS.md`: what is done, what is next, and open decisions. Read it when starting work.
- `PLANETARY_SALVAGER_GDD.md`: full design brief. Its Metal and Circuits economy is history.
- `README.md`, `PROJECT.md` and `docs/DEVELOPMENT.md` still describe removed buildings, tests and save
  migration. Trust the code over them.

## Commands (PowerShell, from the project root)

- Testing mode, for agents, through the queue:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\scripts\godot_queue.ps1 -Project . -GodotArgs "--path . --script res://tests/testing_mode.gd -- --pieces <thing>"`
  (`-- --changed` picks the things from the changed files). Only those pieces stand in the yard; each is taken apart with reach, order and payout checked. With a window it also saves
  pictures (see the `look` skill); `--headless` only checks. Names: catalog keys, decor, `radiator`, `cupboard`, kitchen
  things, `road`, `room:<name>` or `walls:<name>` from `data/rooms`, `house:<name>`, `hall:<name>` from `data/halls`,
  `vehicle_lift` (the car on it) and `mining_truck` (the truck on the lift)
- Checks for what you changed: `.\tests\verify.ps1 -Changed`. `tests/affected.ps1` maps every file to its own
  library's suites and stops on a file it doesn't know
- All checks, only when the developer asks: `.\tests\verify.ps1`
- Some checks: `.\tests\verify.ps1 -Suite plot_smoke,appliance_smoke`
- Play: `.\Play.cmd`. It opens the title screen. Play leads to My Plot, or to the Sol depot once the save has a finished job
- Manual test yard: open `Test Yard.cmd` and press **C** for clean or **W** for weathered.
  Walk the rows of appliances, furniture, kitchenware and wall fixtures with all tools available.
  Use **E** to interact, click each fastener once with the matching tool, and press **Esc** for controls.
  The workshop and ladder are ready by the ramp. Reopen the launcher to reset the yard. Your plot and Sol saves are untouched.
- Screenshots: use the `look` skill
- Anything the player takes apart: use the `appliance` skill before designing or changing it

Several Godot runs may go side by side, in different folders. Agents run imports, suites and screenshots through
`.claude/scripts/godot_queue.ps1`, which lets only runs in the same folder wait for each other.

`verify.ps1` finds Godot through `GODOT4`, then the copy in Downloads, then PATH. Register new suites there.

## How the code works

- Geometry is built by scripts from `Geo` helpers (`scripts/systems/geometry.gd`). There are no model files.
- Objects are recipes in `data/objects/*.tres`: parts with a size, position, fasteners, yield and `requires`.
  `ModularObject.mount()` turns a recipe into catalog entries and `ScrapComponent` builds each body.
- `requires` decides the order of dismantling. Anything hung on a wall must block that wall until it is taken down.
- The component library is the base for new objects: `data/objects/components/`, `data/objects/panels/` and
  `docs/COMPONENT_LIBRARY.md`. The seven appliances and the furniture are built from it and listed in `device_catalog.gd`.
- `ScrapLine` owns parts and materials, `GameState` balances and upgrades, `ScrapTown` the physical bodies,
  `PlotLayout` the My Plot layout and what can be placed. The UI only reads state.
- The workshop is a truck (`mobile_factory.gd`, `docs/requirements/truck-workshop.md`): `truck_layout.gd` lists what stands at each wall
  panel of the trailer, the cab is fixed, `WorkshopSize` in `data/line.tres` sets the tank and the smelter's slots.
- `Geo.box` and `Geo.drum` share their meshes: scale the node, never resize a returned mesh.
- The ladder, the worktable and the radio are `Gear` (`scripts/gear/`): the workshop's own things, not salvage. Each has its place on the truck,
  is carried and set down anywhere flat. The cart (`scripts/cart/`) is pushed, `ScrapLine` owns what is on it. `throwing.gd` throws a loose part:
  it is set down in the line at once and only its art flies. The ramp and the rollers fold through `Folding` (`folding.gd`). The Recycler (`scrapper.gd`) folds down out of the same wall, the `Smelter` is behind it. Any flat object top can hold a load too (`support_surface.gd`). Nothing comes off an object while something rests on it.
  Furniture can be turned over while carried (`undone_from_below`).
- `BuildingBlueprint` builds steel frames with fittings. A `HallPlan` (`data/halls/`, `tall_hall.tres`) is one of them:
  a tall steel frame that stays, with wall sheets, a door, windows and a flat roof that come down.
- Vehicles have their own library: `data/vehicles/` (parts, catalog and the car's list), art in `scripts/vehicles/`,
  `docs/VEHICLE_LIBRARY.md`. The mining truck (`mining_truck.tres`, 56 loads) stands only on the vehicle lift
  (`vehicle_lift.gd`), which takes any vehicle of the library. A vehicle stays where it is placed and only its parts are carried.
- Rooms are a library in `data/rooms/*.tres` (floor size and finish, door, windows, wall cupboards, furniture). A `HousePlan`
  such as `data/houses/family_house.tres` only lists rooms and where they go; its walls and roof follow from that.
  `data/houses/kitchen.tres` and `bathroom.tres` are single ready-made rooms for the plot editor.
- `material` on a part is `metal`, `wood`, `fabric`, `ceramic`, `glass` or `rubber` (tyres). All but metal go to the Compactor (`compactor.gd`: a ram presses each load and a block drops into a bin with no limit; it is on wheels, parks beside the far side of the truck and is pushed as the cart is, both being `Pushable`); metal to the Recycler, which shreds it for the Smelter. The furniture is a dining table, a chair, a bed, a double bed, a low table, a sofa, an armchair, a toilet, a sink, a shower, a wardrobe, a dressing, a chest of drawers, two kitchen counters, a bookshelf, a shoe rack, a toy box, a TV cabinet, a desk, a bedside table, a workbench, a tool cabinet and four fitted kitchen units (base, drawers, sink, tall cupboard); wall cupboards are part of the house frame (`hung_cupboards.gd`). The toilet, basins
  and shower tray are ceramic.
- The game opens on `scenes/title.tscn` (`title_screen.gd`). `settings.gd` keeps resolution, full screen, each graphics
  effect (Low and High set them together), the frame limit and counter, and sound in `user://settings.json`; `settings_page.gd` shows them there and behind Esc.
- A new game opens on Sol's contract sheet (`agreement_sheet.gd`). The signed name (`PlayerName`) is in the save and on
  the ID badge (`id_badge.gd`) beside the wheel. Then the demo job in the depot's bay: a porch bench and a fridge,
  taken apart with the truck's own machines, then handed in at Sol's kiosk (`sol_kiosk.gd`), where the player sells and takes the house before driving from the
  wheel to the street: a furnished Family house and a road. What stands on a place from the start is listed in its map (`buildings`, `ground`, `lifts` in
  `data/maps`). It is data (`start` in `data/contracts.tres`, with the things that stand there, mounted by
  `place_things.gd`), opens only until it is finished or skipped from the Esc menu (`first_day.gd`) and doesn't count
  as a finished job. The player arrives just inside the cab door (`arrival` there). Their picture, bear, toy car and plant wait in a
  bag on the bunk (`scripts/belongings/`): E takes one out, E on its outline sets it down. `placed` in the save's "start"
  lists those in place; without it, all are.
- The driver's seat (`wheel_seat.gd`, `sitting.gd`) holds the truck's screen (`truck_screen.gd`), which only drives: the
  depot and the job taken, from the places in `data/contracts.tres`. There is no FINISH: once a job's minimum is met the
  wheel leads back to the depot. In the loading bay (`data/maps/depot.tres`, `kiosk`) Sol's kiosk (`kiosk_screen.gd`)
  takes the job in, sells, buys, takes payments and gives the next job, and once the demo job or a house is over the
  game opens there.
- The Sol save (`sol_save.gd`) holds credits, debt, tools, the name and what is kept in the truck (`kept_stock.gd`): ingots
  and components stay on the racks until sold, and a job asks only for as many components as still fit. The layout is saved
  apart. What stands in a place resets each session.

## Rules

- Everything is modular: parts, objects, rooms, houses, then the town. Reuse a library piece, or add the missing one to its
  library and place it from there. Never build something for one spot only.
- One small, playable change at a time. Never mix a cleanup with a feature.
- When a new thing is added, or an existing one is changed, show it in the testing mode: load only that thing, once. Once
  it has been seen working, stop: no repeat runs and no extra pieces. A new thing also gets its library mapping in
  `tests/affected.ps1` in the same round.
- The main session never runs tests itself. The `tester` agent on Sonnet decides what to run, judges the result and takes special
  screenshots and measurements. The `runner` agent on Haiku runs the suites and the testing mode for it. A builder on Sonnet still checks its own work.
- While working, use only the testing mode. Run `-Changed` once, before a commit: the changed library's suites and no
  others. Skip tests when only documents, agents or skills changed. Add a check for new behavior.
- Look at a screenshot of every visual change yourself before showing it.
- Never touch the player's own files in `user://`. Tests use their own temporary paths.
- A part must pay out exactly once and always have one owner.
- Keep part IDs stable inside a save version. If a save or layout format has to change, bump its version and set
  the old file aside. Don't write migration code.
- Delete what a change makes unused. Don't keep old versions around; Git has them.
- Ask before adding a library, a new system or a change to the economy.
- Commit only when the developer says to keep the change. Never push without being asked.
- Leave `.godot/` alone. Keep `.uid` files next to their scripts.
