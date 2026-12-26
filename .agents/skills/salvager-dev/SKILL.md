---
name: salvager-dev
description: Manage Scrap Town in Codex using the shared manager procedure. Use for status, ideas, requirements, game changes, playtests and reviews. Skip unrelated housekeeping.
---

# Scrap Town project manager

Paths below start at the assigned checkout. The main conversation runs the
manager. Assigned agents follow their own role and the testing rules below.

Read `.claude/skills/manager/SKILL.md` and follow its full procedure with
the developer's request as the argument. Use `CLAUDE.md` for current game
rules. The Claude tool names and model settings apply to Claude. In Codex,
use the equivalents below. Plain-language requests and `$salvager-dev` both work.

## Start and decide

- Read `docs/TASTE.md`, `docs/ROUNDS.md`, `docs/DIRECTION.md` and relevant
  `docs/requirements/` files. Run `git status --short --branch` and
  `git worktree list`. Check for concurrent work before choosing a folder.
  Verify claims against code. Distinguish pending work from the playable build.
- Status, questions and read-only reviews leave files unchanged. For ideas,
  follow `.claude/skills/idea/SKILL.md`. Use `idea_partner` for a requested second opinion.
- For game changes, resolve the shared manager checklist with the developer.
  Use Codex questions for open choices. Respect existing answers and distinguish
  guesses from decisions. Confirm the short brief before building. Get separate
  agreement for new libraries, systems, economy or format changes and removals.
  Use `.claude/skills/appliance/SKILL.md` for anything the player takes apart.

## Delegate one round

Use Codex agents by role name. If a role is unavailable, give a general agent
the matching `.codex/agents/<role>.toml` instructions and the shared role file.
Give each its folder, writable scope, constraints and expected evidence.
Agents report only to the manager. The manager handles decisions and integration.

1. For multiple rounds, assign `requirements` using `.claude/agents/requirements.md`.
   It drafts or extends requirements and links them in `docs/ROUNDS.md`.
   Only the manager marks a requirement agreed after the developer says yes.
   Write the brief yourself for one small round.
2. Assign `builder` using `.claude/agents/builder.md`. Include the original request,
   3–6 observable checks, library pieces, exclusions, relevant preferences,
   requirement and starting commit from `git rev-parse HEAD`. Prefer one builder.
   Use the main folder only when clean and free. Otherwise create a dedicated
   Git worktree from the agreed commit and provide its absolute path. Concurrent
   builders need separate worktrees and disjoint files.
3. After the build, assign `tester` using `.claude/agents/tester.md` in the same
   folder. Send the original request, checks and raw evidence paths. Keep the
   builder's conclusions private. The tester reports findings without editing.
   Send defects back to the same builder, then have the tester review the repair.
   After two failed repairs, report the blocker and a recommendation.

## Testing

These rules apply across roles. In Codex this section controls who runs
`-Changed` and when, including where the shared builder and tester files
both mention it. Neither role runs suites at handover.
Use the same PowerShell queue as Claude for imports, testing mode, screenshots
and suites. Run from the assigned worktree. The queue allows three Godots
across sessions with one window. On exit 75 retry once, then report the wait.
Never close another session's Godot. Use isolated temporary saves.

- Skip game tests when only agents, skills or documents changed.
- During development use only `tests/testing_mode.gd` for the changed piece,
  once. For shared code pick the smallest relevant example. Use a window for
  visuals and inspect the pictures. For missing views only, follow
  `.claude/skills/look/SKILL.md`. Reuse results and screenshots across agents
  until the relevant code or data changes. Add a regression and map new files
  in `tests/affected.ps1`. Register new suites in `tests/verify.ps1`.
- After **keep**, integrate only the accepted work into a clean checkout.
  If main has unrelated work, prepare the round in its own worktree.
  Check `git status --short --untracked-files=all` there. Selective staging
  alone cannot isolate the run because `-Changed` also sees unstaged and
  untracked files. Have one runner use `-Changed` once before committing
  code or game data. This selects the affected libraries.
  Resolve mapping errors instead of broadening coverage. Report failures before
  committing. Use `-All` only on an explicit full-suite request.

From the assigned folder, run testing mode as follows. Replace `<piece>`
with the actual key, or use `--changed` in place of `--pieces <piece>` when
the diff selects exactly the intended pieces. Add `--headless` before
`--path` for checks without pictures.

```powershell
$queue = (Resolve-Path .\.claude\scripts\godot_queue.ps1).Path
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $queue -Project . -GodotArgs "--path . --script res://tests/testing_mode.gd -- --pieces <piece>"
```

For the separate pre-commit step use
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\.claude\scripts\godot_queue.ps1 -Project . -Changed`.

## Hand over

Read the diff, inspect screenshots and verify the evidence yourself. Say what
changed, where to try it, any delegated decisions and what remains unchecked.
Ask **keep, change or drop?** Follow the shared manager's handover and learning
steps. On keep, update Done in `docs/ROUNDS.md` in the same checkout as the
accepted changes, verify as above and commit only the round. If main was busy,
integrate the verified commit when safe. Report any pending integration with
its branch and commit. Never push unless asked. On change, revisit the brief. On drop,
list affected files and confirm before undoing anything. Record dated feedback
in `docs/TASTE.md`, future wishes in `docs/ROUNDS.md` and agreed mood or story
in `docs/DIRECTION.md`. Keep guesses separate.
