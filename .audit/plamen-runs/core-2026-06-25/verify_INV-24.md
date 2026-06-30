Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Excess-share changes and tranche insertion can retroactively redirect unsettled profit.

## Impact Premise
Unsettled profit can be redirected to a new recipient set when governance changes the excess-share map or inserts a new tranche before the next settlement checkpoint.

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
- Output: This row is structural. The controller allocates all accumulated unsettled profit using the current tranche order and excess-share weights at settlement time rather than the configuration that existed when the profit accrued.

## Primary Artifact Trace
The queued artifact body for `[VS-002]` states the same conclusion: the current tranche order and `excessShareBps` map decide how all accumulated unsettled PnL is allocated when `settle()` finally runs.

## Code Trace
1. Governance can insert a new tranche with a chosen `_index` and `_excessShareBps`, immediately changing who participates in future excess distribution and in what order at [src/TrancheController.sol:181](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:181) through [src/TrancheController.sol:213](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:213).
2. Governance can also overwrite an existing tranche's `excessShareBps` without a pre-update settlement checkpoint at [src/TrancheController.sol:244](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:244) through [src/TrancheController.sol:252](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:252).
3. `settle()` computes system PnL only when called and, on profit, allocates the full current `excess` across the then-current `tranchesByPriority` list using each tranche's then-current `excessShareBps` at [src/TrancheController.sol:482](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:482) through [src/TrancheController.sol:518](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:518).
4. Nothing in that flow partitions profit by accrual epoch. Profit accrued before the governance change is therefore redirected under the new allocation map if settlement is delayed until after the change.

## Assessment
This inventory-level duplicate is supported by the same controller logic as H-02. The temporal redirection mechanism is real in code, but this verifier shard did not produce an executed PoC, so the evidence remains `CONTESTED`.

**Preferred Tag**: [CODE-TRACE]
