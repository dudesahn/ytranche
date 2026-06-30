Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Controller solvency views expose main-vault NAV as if it were current executable liquidity.

## Impact Premise
Integrators can mistake controller valuation views for cash-exitable liquidity even though actual redemptions are bounded by main-vault deliverability and realized redeem proceeds.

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
- Output: This row is structural. The controller uses one set of reads for NAV/coverage and a different, stricter set of reads for executable withdrawal capacity.

## Primary Artifact Trace
The queued artifact body for `RT-2, CC-14` identifies the same split: `vaultAssets()` and downstream solvency views are based on nominal Yearn share valuation, while withdrawal gates and actual withdrawals are bounded by `maxRedeem` and measured proceeds.

## Code Trace
1. `vaultAssets()` values the controller's main-vault position as `convertToAssets(balanceOf(controller))`, and `backingAssets()` plus `trancheCoverage()` consume that valuation view at [src/TrancheController.sol:328](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:328) through [src/TrancheController.sol:380](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:380).
2. The separate liquidity surface `vaultMaxWithdraw()` uses `convertToAssets(maxRedeem(controller))`, which is explicitly narrower than nominal share valuation whenever redeemability is constrained at [src/TrancheController.sol:333](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:333) through [src/TrancheController.sol:336](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:336).
3. The hook exposes tranche withdrawal capacity in terms of that narrower controller deliverability, not `vaultAssets()`, at [src/Hook.sol:183](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:183) through [src/Hook.sol:190](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:183).
4. The live withdrawal path is stricter still: `withdrawFromTranche()` redeems only `min(maxRedeem, previewWithdraw(amount))` shares and transfers only the measured `received` assets back to the tranche at [src/TrancheController.sol:413](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:413) through [src/TrancheController.sol:436](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:436).

## Assessment
The queued semantic mismatch is supported by the cited code. The controller's solvency and coverage surfaces are valuation-oriented, while executable user exits depend on stricter deliverability checks. Because the shard did not run a constrained-liquidity harness, the result remains `CONTESTED`.

**Preferred Tag**: [CODE-TRACE]
