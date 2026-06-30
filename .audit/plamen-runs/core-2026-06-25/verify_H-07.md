Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage.

## Impact Premise
A more junior tranche can consume shared main-vault liquidity before losses are settled, leaving a more senior tranche with less immediately redeemable liquidity than the configured waterfall semantics imply.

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
- Output: This row is structural. The cited code proves the withdrawal path is keyed to per-tranche rate buckets and aggregate main-vault deliverability, while the seniority/coverage model is exposed only in a view and never enforced on redemption.

## Primary Artifact Trace
The queued artifact body for `EA-1, CC-09` states the same core mechanism: `trancheCoverage()` models senior-first protection, but the live withdrawal path does not consult that coverage ordering before redeeming shared liquidity.

## Code Trace
1. `trancheCoverage()` computes a waterfall-style coverage view by iterating `tranchesByPriority`, consuming `remainingBacking`, and returning each tranche's `claim` and `covered` amount in seniority order at [src/TrancheController.sol:363](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:363) through [src/TrancheController.sol:380](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:380).
2. The actual withdrawal gate in the hook does not use that coverage view. It limits withdrawals only by the tranche's rolling rate bucket and the controller's aggregate main-vault deliverability at [src/Hook.sol:183](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:183) through [src/Hook.sol:189](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:189).
3. `withdrawFromTranche()` then accrues the tranche, caps the request only to that tranche's own `baselineAssets`, debits the tranche baseline, and redeems from the shared main vault without checking tranche seniority, tranche coverage, or reserve-backed ordering at [src/TrancheController.sol:413](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:413) through [src/TrancheController.sol:436](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:436).
4. The hook comment explicitly characterizes reserve as a settlement-time backstop rather than a redemption source, which means the pre-settlement exit path is intentionally detached from the reserve-backed waterfall that `trancheCoverage()` reports.

## Assessment
The cited code supports the finding's mechanism: the protocol exposes a seniority-aware coverage model, but pre-settlement exits are processed first-come-first-served against shared main-vault liquidity. That makes faster junior exits economically capable of outrunning later senior exits during a loss window before `settle()` applies the intended waterfall.

Because this verifier shard did not build and run an executable scenario, the result remains `CONTESTED` under the phase evidence rules rather than ground-truth `CONFIRMED`.

**Preferred Tag**: [CODE-TRACE]
