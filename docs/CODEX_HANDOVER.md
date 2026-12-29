# Scrap Town • Codex handover

## Paste this into a new Codex chat

> Continue Scrap Town as Codex, the project manager and library owner. Read AGENTS.md and docs/CODEX_HANDOVER.md first. Check the current branch, worktrees, remote master, project agent profiles and Godot installation. Report what is already integrated, what belongs to Claude and any setup gaps. Keep this first pass read-only. Leave the car and pickup paused. Wait for my next task.

## Where we stopped

The PC transfer is the handoff point. **All seven approved Codex changes and the documentation are on master. No Codex build or test is pending.** Start from the latest master. The old chat and old development folders are optional.

This snapshot was checked against `1ab1569`. Check Git history for newer decisions before acting. The earlier [103-item inventory](IMPLEMENTED_REQUIREMENTS.md) describes the seven-feature build. Its 20-ingot target was superseded by the job minimum now on master. The [contract checks](../tests/contract.gd) expect all 37 components on the rack and 45 of 91 possible ingots melted on the default street. Edited plots calculate their own targets.

| Delivered | What to preserve |
| --- | --- |
| Universal recycling | Once intact components, waste and loads on top are removed, the remaining recyclable metal can go in together. Pay its remaining value once. A loosened component still on its mount blocks recycling. The wall AC must be unbolted. |
| Air compressor | Recover the piston head and motor. Keep the motor fasteners reachable on the worktable. |
| Distribution cabinet | Recover the breaker bank. Keep side and rear screw rows aligned. |
| Centrifugal water pump | Preserve the skid, fitted mounts and intact pump recovery. |
| Appliance interiors | Keep the dryer ducts and heater supported and the microwave tray and turntable motor mounted. |
| Furniture construction | Keep the sofa and armchair cushion supports and the bookshelf battens and fasteners aligned. |
| House and doors | The slate-blue front entrance has two independently removable leaves and frosted panes. Ivory interior doors have two recessed panels, three visible hinges and two removable fasteners. Remove leaves before jambs and jambs before supporting partitions. |

Relevant history includes `e2e35a8` for recycling, `912414c` for integration and `e5d47e6` for the merge with job-minimum work. Terra recorded 3,605 passing gameplay and preview checks across the combined verification and targeted retries. It fixed cabinet screw alignment and motor access before resuming the affected suites. This evidence predates the final merge with the job minimum.

The [short story](STORY.md) is creative material. Consult [Direction](DIRECTION.md) for current game decisions and [Rounds](ROUNDS.md) for plans. The paused electric car redesign and pickup prototype are separate from the playable hatchback. The SUV is a concept only.

## First check on the new PC

Use the Windows folder `C:\OLD_D\Alone` where possible. The shared run limiter references that path. If the repository is already cloned, inspect it before updating it. From the project root, these commands only report state.

```powershell
git status --short --branch
git worktree list
git log -5 --oneline
git ls-remote --heads origin
Get-Content .codex/config.toml
Get-ChildItem .codex/agents
$env:GODOT4
Get-Command godot -ErrorAction SilentlyContinue
```

- Use Godot 4.6.3 standard Windows with its console companion. Check `GODOT4`, the default Downloads location in [Play.cmd](../Play.cmd), then PATH. A blank environment variable alone does not mean Godot is missing.
- The developer can open `Play.cmd` or `Test Yard.cmd`. Test Yard offers clean and weathered salvage, fast tools and a small dismantlable house. It starts fresh without using normal saves.
- Player files live in `%APPDATA%\Godot\app_userdata\Scrap Town - The First Block`. Preserve `custom_plot.json` and `sol_save.json`. Git does not carry them.
- [Codex transfer backup](https://github.com/Silviu1994/Scrapper/tree/codex/pc-transfer/Codex-transfer) at `130fc43` contains 16 historical snapshots, the extra contract check, concept art and the review gallery. The contract check is already included in the merge. Leave the backup branch separate. Its base predates current master.
- The six-thread preference is in the backup branch's `.codex/config.toml`. Compare it with the current file using `git diff HEAD origin/codex/pc-transfer -- .codex/config.toml`. Preserve local settings. If missing, the preference is `max_concurrent_threads_per_session = 6` under `[agents]`. This controls agents, independently of concurrent game runs.

## Working agreement

1. Follow [AGENTS.md](../AGENTS.md), the [Codex workflow](../.agents/skills/salvager-dev/SKILL.md) and [shared manager procedure](../.claude/skills/manager/SKILL.md). Read [Taste](TASTE.md), the relevant [requirements](requirements/), [CLAUDE.md](../CLAUDE.md) and the [design brief](../PLANETARY_SALVAGER_GDD.md) before game changes. The original economy is retired.
2. Codex is the sole manager. [Astra](../.codex/agents/astra.toml) plans and designs reusable parts. [Terra](../.codex/agents/terra.toml) builds. Codex assigns all game runs directly to [Terra's tester](../.codex/agents/tester.toml). Use the project profiles. Keep reports short.
3. Present new designs for individual approval. Use separate worktrees for parallel prototypes. Reuse an existing worktree for revisions. Keep the visual language consistent with [the device standard](DEVICE_STANDARD.md) and [component library](COMPONENT_LIBRARY.md). Support parts physically, connect both ends of cables and pipes, show panel undersides and avoid floating hardware. Salvage uses subtle weathering around 5%, with a clean option. The workshop stays clean.
4. Use the existing [testing mode](../tests/testing_mode.gd). Group changed pieces into one session, show actual in-game screenshots and reuse passing evidence. For game runs, including imports and screenshots, the [shared limiter](../.claude/scripts/one_run.ps1) calls the [Godot queue](../.claude/scripts/godot_queue.ps1). The old laptop limit was three concurrent runs across both teams. Confirm new hardware capacity before increasing concurrency. Never launch Godot or the verification script directly as an agent.
5. After the developer says keep, use queued `-Changed` on isolated game changes before committing. Reserve `-All` for explicit requests. Skip game runs for status and documentation. Commit only approved work and push only when requested. Check unpublished ancestors and the staged file list before pushing. Keep generated imports, personal files and unrelated changes out of commits.

## Boundary with Claude

Read [Claude's handover](HANDOVER.md) for the nine separate `wip/*` branches covering dust, garage equipment, mining truck, garage hall, depot, travel, loading bay and contract sheet. These belong to Claude unless the developer explicitly reassigns them. The mining truck is a separate project from the paused Codex pickup. Leave those branches, their reports and uncommitted changes intact. Check shared files carefully if a future task overlaps the Recycler, catalog, HUD or contract tests.
