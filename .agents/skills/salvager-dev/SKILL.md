---
name: salvager-dev
description: Manage Scrap Town and its libraries in Codex with Astra for design and Terra for delivery.
---

# Scrap Town

One brief per asset or batch. No extra agents or duplicate
reports. These assignments override the shared manager and legacy roles.
Follow AGENTS.md and CLAUDE.md for project conventions and safety.

## Model defaults

| Work | Profile | Model | Effort |
| --- | --- | --- | --- |
| Codex management | Main conversation | gpt-6.3-astra | low |
| Astra design | astra | gpt-6.1-terra | low |
| Terra implementation and fixes | terra | gpt-6.2-sol | medium |
| Terra testing and previews | tester | gpt-6.1-terra | low |

Use the named profiles with `fork_turns="none"`. Send only the relevant
brief, files and constraints. If a profile is unavailable in the current
session, use a fresh general agent with that profile's TOML instructions,
model and effort. Reuse sessions for corrections within the same profile
and model. Keep reports under 150 words. Reserve higher effort for difficult
problems. Skip phases the request does not need.

## Codex manages the project and owns all libraries

Use Claude's [manager procedure](../../../.claude/skills/manager/SKILL.md)
for status, questions, agreement and handover. Use existing decisions and
references. Keep ideas and status requests read-only.

Codex coordinates Astra and Terra directly. Decide what to reuse, add or
change within the agreed scope. Check shared consumers for compatibility.
Ask the developer before creating a new library. Pass one agreed brief
to Terra with the library scope, checkout, starting commit, known edits
and active limits. Review the diff and evidence against that brief.

## Astra plans and designs

Design from the library outward. Check actual resources against
`docs/COMPONENT_LIBRARY.md` and `docs/DEVICE_STANDARD.md`. For salvage
objects, follow `.claude/skills/appliance/SKILL.md`. Identify what to reuse
from `data/objects/components/` and `data/objects/panels/`, what to add
there and which recipes will use it. Flag other uses before changing a
shared part. Keep placement and assembly in the object recipe.

For every appliance, show how its panels seat on the frame, what supports
each component and where both ends of each pipe or wire connect. Shape the
compartments around their contents. Check that the remaining assembly still
makes sense as parts come off, using the existing teardown views.

Return one short design to Codex. Cover the goal, reference, parts, fit,
materials, fastening, removal order, recovery, what stays unchanged and
what the player should see or do. Include only relevant details and open
choices. Send only changes on follow-up.

## Terra delivers

Terra's [build profile](../../../.codex/agents/terra.toml) uses Claude's
[builder](../../../.claude/agents/builder.md) instructions. Write the
checks and send changed paths to Codex. Codex assigns the testing profile
directly and sends any defects back to the same build session.
Reuse that session for project records, integration and commits after keep.
Return design questions and unplanned library changes to Codex.

## Testing

Only Terra's [tester profile](../../../.codex/agents/tester.toml) runs
Godot. Follow Claude's [tester](../../../.claude/agents/tester.md) instructions
and use the existing `tests/testing_mode.gd` environment for previews
and checks. Run only the changed pieces together once and reuse the results
and screenshots. Do not create a separate test sandbox, scene or runner.

Run Godot directly for imports and previews and use `tests/verify.ps1` directly
for suites. Skip the old queue and laptop limiter. Parallel runs use separate
checkouts and isolated saves. Respect a testing stop until explicitly lifted. After keep, run -Changed
once on the isolated accepted game changes before committing. Reserve -All
for explicit requests. Skip game tests for docs, skills and agent edits.

## Decisions

Keep, change or drop is the developer's decision. Never commit before keep,
discard work without confirmation or push without a request. If the owner
is unavailable, leave the brief or status in chat. Do not claim a handoff,
run or result without evidence. On resume, pick up at the unfinished step.
