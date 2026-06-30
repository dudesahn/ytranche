# Composition Coverage

Fallback mode was used because `chain_candidate_pairs.md` and `variable_finding_map.md` were absent. Evaluation was therefore limited to the highest-signal pairs surfaced by the Agent 1 hypotheses, compound paths, and direct shared-state / shared-control review.

| Finding A | Finding B | Explored? | Result | Notes |
|---|---|---|---|---|
| H-01: stale pending-excess pricing | H-02: mutable unsettled-profit allocation | Yes | COMPOSED (CH-01) | Shared-state lifecycle pair. Governance rewrites tranche order / `excessShareBps`, `settle()` materializes the rewritten map into `pendingExcess`, and deposit pricing still reads stale `liveAssets()` until `report()`. |
| H-07: pre-settlement withdrawals outrun seniority | H-05: reserve deliverability mismatch | Yes | COMPOSED (CH-02) | Branch precondition + terminal effect. Optimistic reserve accounting keeps the under-covered branch looking solvent while withdrawals still pay only from deliverable main-vault liquidity. |
| H-07: pre-settlement withdrawals outrun seniority | H-06: `settleAndReport()` rollback risk | Yes | REJECTED | Helper rollback removes a safer atomic path, but H-07 already exists under ordinary keeper lag; B does not create a distinct missing precondition or higher-impact terminal state. |
| H-01: stale pending-excess pricing | H-06: `settleAndReport()` rollback risk | Yes | REJECTED | `settleAndReport()` reverts before `settle()` persists anything, so it does not itself create the stale `pendingExcess` window required by H-01. |
| H-09: ingress headroom keyed to whole-vault `totalAssets` | H-03: stale hook authority after governance handoff | Yes | REJECTED | Shared term is only nominal. H-09 is caused by `_vaultDepositLimit(address(VAULT))` reading Yearn `totalAssets()`, not by who controls `setHook()`. A malicious hook would be a different bug, not this composition. |
| H-07: pre-settlement withdrawals outrun seniority | H-03: stale hook authority after governance handoff | Yes | REJECTED | Ordering is not semantically valid. H-07's loss-allocation bypass occurs in controller withdrawal accounting after hook gating; stale hook authority does not supply the missing waterfall precondition. |
| H-15: nominal solvency/executable-liquidity view drift | H-05: reserve deliverability mismatch | Yes | REJECTED | Write/read meaning-drift pair was explored and rejected because H-15 is an explanatory read-surface symptom of H-05, not an ordered second-stage exploit with greater impact. |

## Semantic Pattern Coverage

| Pattern | Coverage Result | Notes |
|---|---|---|
| Branch precondition + arithmetic / terminal effect | COMPOSED | CH-02 |
| Shared-state lifecycle pair | COMPOSED | CH-01 |
| Write/read meaning drift | REJECTED | H-15 + H-05 was evaluated and judged duplicative rather than compositional |

## Summary

- Evaluated pairs: 7
- Composed chains: 2
- Rejected pairs: 5
- Deferred pairs: 0
- Unexplored high-signal pairs remaining: 0
