# Shared requirements for Codex and Claude

Use [Rounds](../ROUNDS.md) for priorities and completed rounds. Keep the acceptance criteria and
implementation status in the existing requirement file. [What is left](what-is-left.md) links the
garage, depot and game opening rounds. A developer's yes approves a design. It does not mean someone
has started or finished it.

## Before starting work

1. Read the relevant requirement and check the current game, Git history, working changes and
   `git worktree list`. Check the live list below, including similar task descriptions under other IDs.
   If the feature already works, verify it and correct the record instead of rebuilding it.
2. Reuse the round ID from the requirement, such as `B6`. For a feature without an ID, use its existing
   filename stem, such as `mechanic-manual`. Give independently assignable tasks distinct IDs in the
   requirement first. Never claim a parent and its children in parallel.
3. Before assigning a builder or editing game files, the manager claims the ID for the named agent.
   A solo agent claims for itself. If the claim fails, stop that task. Check the existing owner's
   work and pick another independent item or coordinate a handoff. A different branch or name
   does not make overlapping work independent.

Run these commands in PowerShell from the checkout root. The example uses a sample ID.

```powershell
& ./tools/requirement.ps1 List
$claim = & ./tools/requirement.ps1 Claim -Id EXAMPLE -Owner 'Codex/Terra' -Task 'Describe one player-visible change'
& ./tools/requirement.ps1 Update -Id $claim.Id -Token $claim.Token -State Implemented -Note 'Changed files and remaining checks'
& ./tools/requirement.ps1 Update -Id $claim.Id -Token $claim.Token -State Testing -Note 'Tester and suite'
& ./tools/requirement.ps1 Update -Id $claim.Id -Token $claim.Token -State Verified -Note 'Actual result and evidence'
```

## While working and at handoff

The claim starts at **Working**. Keep the token with the owning session, out of Git. The assigned
builder reports **Implemented** when the change exists. The tester reports **Testing** and then
**Verified** with evidence. The claim holder records those transitions. Use **Blocked** with a reason
and next action when stuck, or **Working** again for corrections. Keep the claim during review.

Update the matching line in the requirement when status changes. Use one line per ID, for example
`EXAMPLE | Implemented | Claude / builder | branch | change made | next check`.
For partial work, mark only the criteria actually met. Record the test result and commit or branch
on handoff. Only developer acceptance and integration move a round to Done in Rounds.

Release after recording the outcome in the shared checkout. For a handoff, record what remains,
agree who takes over, then release so the next owner can claim the same ID before editing.

```powershell
& ./tools/requirement.ps1 Release -Id $claim.Id -Token $claim.Token
```

The live list is shared immediately by linked worktrees in this Git checkout. Separate clones and
other PCs cannot see it. Use the same checkout for simultaneous assignments or confirm ownership
in a shared, published requirement before starting elsewhere. Claims never expire automatically.
If an owner is unavailable, check their changes and confirm the handoff before clearing a claim.
