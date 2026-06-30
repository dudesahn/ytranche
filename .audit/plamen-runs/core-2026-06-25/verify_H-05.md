Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce.

## Impact Premise
The controller can report reserve-backed coverage that cannot actually be realized during settlement, causing tranche coverage to appear stronger than the reserve bridge can deliver.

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
- Output: This row is structural. The code prices reserve shares as asset backing up front, but enforcement at reserve-vault onboarding checks only same-asset compatibility, not full synchronous redeemability.

## Primary Artifact Trace
The queued artifact body for `EX-2, RT-1, TF-2, CC-12` treats the reserve as a semi-trusted ERC4626 boundary: reserve value is counted in solvency views immediately, while the actual loss path can only realize whatever `maxRedeem` and `previewWithdraw` make available.

## Code Trace
1. `setReserveVault()` admits any nonzero ERC4626 reserve vault whose `asset()` matches the system asset and whose predecessor is empty; it does not validate liquidity, synchronous redemption, or loss-free exits at [src/TrancheController.sol:216](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:216) through [src/TrancheController.sol:229](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:229).
2. Reserve-facing accounting then values controller-held reserve shares as `convertToAssets(balanceOf(controller))` in `reserveAssets()` and feeds that directly into `backingAssets()` and `trancheCoverage()` at [src/TrancheController.sol:338](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:338) through [src/TrancheController.sol:380](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:380).
3. On the actual loss path, `settle()` first assumes the reserve can cover `fromReserve = min(loss, reserveAssets())`, then `_drawReserveToMain()` can redeem only `min(maxRedeem(controller), previewWithdraw(amount))` shares and credits only the measured `received` assets at [src/TrancheController.sol:523](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:523) through [src/TrancheController.sol:529](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:529) and [src/TrancheController.sol:574](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:574) through [src/TrancheController.sol:585](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:585).
4. The result is an explicit accounting-to-execution gap: reserve views consume nominal ERC4626 asset conversions, while settlement consumes only live redeemability plus downstream main-vault deposit liveness.

## Assessment
The evidence supports the queued finding. Governance can wire a same-asset reserve vault that satisfies the setter yet fails the controller's stronger economic assumption of synchronously realizable first-loss backing. Without an executed PoC, the evidence remains `CONTESTED`.

**Preferred Tag**: [CODE-TRACE]
