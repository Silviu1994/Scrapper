# Planetary Salvager

## Default interface

The main conversation **is the project manager**. Read and follow
`developer_instructions` in [project_manager.toml](.codex/agents/project_manager.toml)
and consult [PROJECT.md](PROJECT.md) for current work. Accept plain-language
requests. Keep the conversation with the player and bring all assignments and
results back here. Do not spawn a second manager.

For game changes and team reviews, the manager uses the
[salvager-dev workflow](.agents/skills/salvager-dev/SKILL.md) and delegates to
the relevant specialists. Assigned specialists follow their assignment and
return directly to the manager. They do not take over project management,
edit PROJECT.md or spawn more agents.

## Project conventions

- Read [the design brief](PLANETARY_SALVAGER_GDD.md) before writing game code.
  The playable game extends the brief through M8 with procedural field vehicles
  and driving within each region. Check current files and [README](README.md)
  before choosing a change. Future stages are ideas until requested.
- Use typed GDScript and signals in Godot 4.6. Runtime geometry is built by
  scripts. Inspect those alongside the scenes. Keep tuning in Resource files.
- GameState owns balances and progression. SalvageManager coordinates claims.
  SiteManager owns site changes. Keep part IDs stable and saves compatible.
  Preserve the ability to reach the powered cutter and travel without a drone.
- Check the working tree first. Preserve existing edits and untracked files.
  Leave generated `.godot/` files alone. Keep new Godot UID sidecars with their scripts.
- Use `.\tests\verify.ps1` from PowerShell for headless checks. For a focused run,
  use e.g. `.\tests\verify.ps1 -Suite plot_smoke,save_smoke`. See README for individual Godot
  commands, graphical checks and manual routes. Use noninteractive fixtures
  and isolated temporary saves for tests. Never overwrite the player's slot.
