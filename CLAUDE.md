# Scrap Town

First-person salvage game in Godot 4.6.3, typed GDScript. The player is a lone contractor who takes apart
an abandoned colony, and carries what is left into a mobile workshop.

**The heart of it: every day the colony gets emptier while the workshop comes alive.**

## Who you work with

One developer who designs, playtests and decides. Use plain words, keep replies short, and say what they
will see in the game before you say what changed in the code. Say so when something can't be done or
wasn't checked.

This file replaces AGENTS.md, `.codex/` and `.agents/`, which belong to an earlier Codex setup. Don't
follow their roles or delegate to a team.

## Where things are

- `docs/DIRECTION.md`: mood, houses, families and story rules. Read it before anything visual or story related.
- `docs/ROUNDS.md`: what is done, what is next, and open decisions. Read it when starting work.
- `PLANETARY_SALVAGER_GDD.md`: full design brief. Its Metal and Circuits economy is history.
- `README.md`, `PROJECT.md` and `docs/DEVELOPMENT.md` still describe removed buildings, tests and save
  migration. Trust the code over them.

## Commands (PowerShell, from the project root)

- All checks: `.\tests\verify.ps1`
- Some checks: `.\tests\verify.ps1 -Suite plot_smoke,save_smoke`
- Play: `.\Play.cmd` for My Plot, `.\Play.cmd res://scenes/first_block.tscn` for First Block
- Screenshots: use the `look` skill

`verify.ps1` finds Godot through `GODOT4`, then the copy in Downloads, then PATH. Register new suites there.

## How the code works

- Geometry is built by scripts from `Geo` helpers (`scripts/systems/geometry.gd`). There are no model files.
- Objects are recipes in `data/objects/*.tres`: parts with a size, position, fasteners, yield and `requires`.
  `ModularObject.mount()` turns a recipe into catalog entries and `ScrapComponent` builds each body.
- `requires` decides the order of dismantling. Anything hung on a wall must block that wall until it is taken down.
- `ScrapLine` owns parts and materials, `GameState` balances and upgrades, `ScrapTown` the physical bodies,
  `SaveManager` First Block saves, `PlotLayout` the My Plot layout. The UI only reads state.
- `BuildingBlueprint` builds steel frames with fittings. The Small house is `PlotLayout._house_fittings()` plus
  `data/objects/house_bathroom.tres`.
- `material` on a part is `metal`, `wood` or `ceramic`. Wood goes to the burner, ceramic to the rubble bin.
- My Plot saves only the layout. Salvage there resets each session. First Block saves progress.

## Rules

- One small, playable change at a time. Never mix a cleanup with a feature.
- Run the affected suites before and after a change, and all of them before calling it done. Add a check for new behavior.
- Look at a screenshot of every visual change yourself before showing it.
- Never touch the player's own files in `user://`. Tests use their own temporary paths.
- A part must pay out exactly once and always have one owner.
- Keep part IDs stable inside a save version. If a save or layout format has to change, bump its version and set
  the old file aside. Don't write migration code.
- Delete what a change makes unused. Don't keep old versions around; Git has them.
- Ask before adding a library, a new system or a change to the economy.
- Commit only when the developer says to keep the change. Never push without being asked.
- Leave `.godot/` alone. Keep `.uid` files next to their scripts.
