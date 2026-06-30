Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit.

## Impact Premise
Profit earned before a governance retune can be redistributed under a later excess-share map or later tranche ordering, so value that was economically generated under one configuration is assigned under another.

### PoC Attempt
- PoC Required: NO
- PoC Class: structural
- Attempted: NO
- PoC Not Attempted Because: STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION
- Test File: N/A
- Command: N/A

### Execution Result
- Compiled: NO (attempts: 0)
- Result: NOT_EXECUTED
- Output: This row is structural. The cited controller code shows that excess allocation is decided only when `settle()` runs, while governance can change `excessShareBps` and priority ordering beforehand without any settlement checkpoint.

## Primary Artifact Trace
The queued artifact body for `TA-2, CC-16` states the same mechanism: `setTrancheExcessShareBps()` and `registerTrancheAt()` mutate the future excess-allocation map without first checkpointing profit already accrued since the last settlement.

## Code Trace
1. `registerTrancheAt()` immediately inserts a new tranche into `tranchesByPriority`, sets its `excessShareBps`, and emits only the registration event; it does not force any settlement of already accrued profit first at [src/TrancheController.sol:181](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:181) through [src/TrancheController.sol:213](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:213).
2. `setTrancheTargetBps()` explicitly accrues before mutating the target rate, but `setTrancheExcessShareBps()` performs no analogous checkpoint and simply overwrites the tranche's excess share at [src/TrancheController.sol:232](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:232) through [src/TrancheController.sol:252](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:252).
3. `settle()` measures all accumulated PnL in one shot as `vaultAssets() - totalClaim` and, on profit, allocates that entire `excess` over the tranche list and `excessShareBps` values that exist at settlement time via the loop over `tranchesByPriority` at [src/TrancheController.sol:482](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:482) through [src/TrancheController.sol:518](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:518).
4. Because the controller does not snapshot "pre-change" excess rights before those governance mutations, unsettled profit earned before the change is still distributed under the post-change configuration.

## Assessment
The code supports the queued mechanism and the fairness harm: excess-share changes and mid-waterfall tranche insertion are temporally non-neutral whenever profit accrues between settlements. Because this shard did not produce an executed PoC, the finding remains `CONTESTED` under the phase evidence rules.

**Preferred Tag**: [CODE-TRACE]
