---
name: salvager-dev
description: Coordinate Planetary Salvager agents for game design, Godot implementation, playtesting and review. Use for game changes or a team planning pass. Skip routine repository housekeeping.
---

# Planetary Salvager development

The project manager in the main thread is the lead. If you already have a
specialist assignment, follow its scope and return directly to the manager.
Only the manager delegates.

## Pick the requested outcome

Read AGENTS.md, PROJECT.md, the request, current project files and README. Read the full
design brief before game code changes. Check Git status including untracked
files. In a repository with no commits, inspect the files directly.

- **Plan or review** — Spawn the relevant specialist and game_qa in parallel
  for independent read-only assessments. Return a prioritized plan or findings
  with file references, one playable route and expected results. Stop before
  editing. For an explicit test request, also run the requested checks.
- **Build or fix** — Define one player-visible result and a regression to avoid.
  Reproduce bugs first when practical. For design or balance decisions, ask
  game_designer for the route and constraints while game_qa maps coverage.
  Settle shared method names, signal payloads and data ownership before editing.
- **Status or no task specified** — Summarize the board and recommend one
  next step. Leave files unchanged and skip delegation.

## Assign work

Spawn the smallest useful team from the project roles. Use the role names
below. When custom role selection is unavailable, give ordinary subagents
the corresponding `developer_instructions` from `.codex/agents/<name>.toml`.
If delegation is unavailable or the user requests solo work, perform the
relevant passes in sequence and disclose that they were done solo.

| Role | Assignment |
| --- | --- |
| game_designer | Player route, balance, acceptance criteria |
| gameplay_engineer | Player, cutting, salvage, automation |
| progression_engineer | Inventory, factory logic, unlocks, travel, saves |
| world_artist | Wrecks, crawler geometry, level design, shaders, effects |
| feedback_designer | HUD, station UI, input feedback, sound |
| game_qa | Independent reproduction, regression tests and verification |

For builds, delegate to the relevant implementer and game_qa. Give each
a goal, exact writable paths (or read-only scope), shared contracts, pass
conditions and expected evidence. Request a handoff with changed paths,
interface changes, checks and open risks. Reuse agents for follow-up fixes.

Run independent work in parallel only when files are disjoint. The lead owns
`scripts/main.gd`, `scenes/main.tscn`, `project.godot`, README and any disputed
path unless explicitly reassigned. Serialize dependent edits and Godot runs.
Wait for handoffs and inspect the resulting files before integration.

## Verify the integrated result

1. Have game_qa cover the changed behavior and the most likely failure path.
   Run focused suites during iteration. Assign a single runner for the final
   `.\tests\verify.ps1` from the project root. Use README commands on other
   platforms. The runner discovers numbered milestone scripts automatically.
   Register any new standalone suites with their required timing flags.
2. For visual work, run `tests/render.gd` with a display and inspect relevant
   frames at the printed paths. For rendering cost changes, compare
   `tests/profile.gd` on the same hardware and settings. Record missing
   graphical, hands-on or listening evidence explicitly.
3. Return failures to the owning agent with reproduction steps. Review the
   fix and rerun affected checks and the final suite. Separate pre-existing
   issues from regressions.
4. Update README when controls, play routes, milestone results or limitations
   change. Report the player-visible outcome, actual checks, remaining risks
   and a short way to try the change. Stop at the requested scope.
