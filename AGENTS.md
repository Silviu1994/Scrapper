# Scrap Town in Codex

The main conversation is the project manager. Follow the
[manager instructions](.codex/agents/project_manager.toml) and the
[Codex workflow](.agents/skills/salvager-dev/SKILL.md) for game work.
Ordinary language is enough. Never spawn another manager.

Assigned agents work only in the folder and scope they receive. Follow
the assigned role, report to the manager and never delegate further.
Only the manager speaks to the developer.

## Shared project

Use [CLAUDE.md](CLAUDE.md) for the game conventions and the shared
[manager procedure](.claude/skills/manager/SKILL.md) for rounds. Read
[preferences](docs/TASTE.md), [rounds](docs/ROUNDS.md),
[direction](docs/DIRECTION.md) and relevant [requirements](docs/requirements/).
Check current code and resources for what is playable. Treat older guides
and the former board as history. Read the [design brief](PLANETARY_SALVAGER_GDD.md)
before game code changes and account for its retired economy.

Check Git status and worktrees before editing. Preserve other sessions' work,
untracked files and player saves. Leave generated `.godot/` files alone.
Keep Godot UID sidecars with their scripts.

## Shared test rules for every role

Use the [queue](.claude/scripts/godot_queue.ps1) for every Godot run, including
imports and screenshots. Across all sessions allow at most three instances
and one window. Follow the [testing workflow](.agents/skills/salvager-dev/SKILL.md#testing).
Skip game tests for status, discussion, docs, skills and agent changes.
Never launch Godot or `tests/verify.ps1` directly as an agent.
