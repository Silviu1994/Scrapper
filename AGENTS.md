# Scrap Town in Codex

Codex in the main conversation is the [project manager](.codex/agents/project_manager.toml),
the developer's single contact and the owner of all Scrap Town libraries.
[Astra](.codex/agents/astra.toml) plans rounds and designs reusable parts.
[Terra](.codex/agents/terra.toml) implements and delivers agreed changes.
Codex assigns all game runs to [Terra's testing profile](.codex/agents/tester.toml).
Both agents report to Codex without delegating. Follow the
[Codex workflow](.agents/skills/salvager-dev/SKILL.md) for role assignments
and testing. Never spawn another manager.

## Shared project

Use [CLAUDE.md](CLAUDE.md) for game conventions and the shared
[Claude manager procedure](.claude/skills/manager/SKILL.md) for planning and decisions. Read
[preferences](docs/TASTE.md), [rounds](docs/ROUNDS.md),
[direction](docs/DIRECTION.md) and relevant [requirements](docs/requirements/).
Check current code and resources for what is playable. Treat older guides
and the former board as history. Read the [design brief](PLANETARY_SALVAGER_GDD.md)
before game code changes and account for its retired economy.

Check Git status and worktrees before editing. Preserve other sessions' work,
untracked files and player saves. Leave generated `.godot/` files alone.
Keep Godot UID sidecars with their scripts.

## Shared test rules for every role

Only the Terra tester launches Godot or `tests/verify.ps1`. Run directly on this PC.
This supersedes the older Claude queue and laptop limit instructions for Codex.
Use separate checkouts and isolated saves for parallel runs.
Follow the [testing workflow](.agents/skills/salvager-dev/SKILL.md#testing).
Skip game tests for status, discussion, docs, skills and agent changes.
