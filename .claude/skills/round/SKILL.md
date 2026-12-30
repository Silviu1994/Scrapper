---
name: round
description: Run one development round of Scrap Town, from agreeing on a small change to testing it and handing it over to play. Use when the developer asks to build, add, change or fix something in the game.
argument-hint: "[what to build, or empty for the next round]"
---

Round: $ARGUMENTS

If that is empty, use the first item under Next in `docs/ROUNDS.md`.

1. **Agree.** Read `docs/ROUNDS.md`, and `docs/DIRECTION.md` for anything visual or story related. Say in one or
   two sentences what the player will notice when it's done. If the item is marked Proposed or a real choice
   is open, ask before building. Otherwise go ahead.
2. **Start clean.** Run `git status`. If there are uncommitted changes, ask whether to commit them first.
3. **Build.** Read how the nearest similar feature works and follow it. Keep to this one change. If you notice
   something else, mention it at the end instead of fixing it.
4. **Check.** The `tester` agent, on Sonnet, decides on every run below and judges it; the `runner`, on Haiku, does the simple ones. Add or update a check for the new behavior. Show a new or changed thing in the testing mode, only that thing,
   once (the command is under Commands in `CLAUDE.md`); seen working, stop. A new thing also gets its mapping in
   `tests/affected.ps1`. For visual changes, use the `look` skill and fix what looks wrong.
5. **Hand over.** Reply with what changed in the game, where to go and what to try, and what you could not check.
   Then ask: keep, change or drop?
6. **Close.** On keep, update `docs/ROUNDS.md`, have the `tester` run `-Changed` once, and commit with a short message. On drop, list the files that would
   be reverted and confirm before undoing them.
