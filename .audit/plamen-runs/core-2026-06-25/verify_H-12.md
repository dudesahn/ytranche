Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Automatic reserve consumption during loss settlement is not emitted.

## Impact Premise
Observers cannot reconstruct how much of a loss was absorbed by the reserve versus charged to tranches from controller events alone during settlement.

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
- Output: This row is structural. The cited code shows reserve redemption and redeposit happen inside settlement, while the controller emits only generic settlement and other unrelated reserve lifecycle events, not a dedicated reserve-draw event.

## Primary Artifact Trace
The queued artifact body for `EV-3, CC-03` identifies the same gap: `_drawReserveToMain()` redeems reserve-vault shares and redeposits assets into the main vault, but there is no controller event describing requested reserve support, redeemed shares, or received assets.

## Code Trace
1. On the loss path, `settle()` computes `fromReserve = _min(loss, reserveAssets())` and, when positive, calls `_drawReserveToMain(fromReserve)` before allocating remaining loss to tranches at [src/TrancheController.sol:523](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:523) through [src/TrancheController.sol:529](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:529).
2. `_drawReserveToMain()` redeems reserve-vault shares, measures assets received, and deposits those assets into the main vault at [src/TrancheController.sol:574](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:574) through [src/TrancheController.sol:585](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:585).
3. The controller's declared and emitted events include `ReserveFunded`, `ReserveSwept`, and the aggregate `Settled(int256 pnl)`, but there is no event for automatic reserve draw/redemption/redeposit at [src/TrancheController.sol:42](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:42) through [src/TrancheController.sol:53](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:53) and [src/TrancheController.sol:556](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:556) through [src/TrancheController.sol:562](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:562).
4. The result is a direct observability gap: the economically material reserve support step occurs on-chain, but first-party controller logs do not state how much reserve was consumed or how much loss remained after the draw.

## Assessment
The omission is directly supported by the cited code. Automatic reserve consumption is a real controller action during loss settlement, and no dedicated controller event records that action or its magnitude.

Because this verifier shard did not produce executed mechanical evidence, the result remains `CONTESTED` under the phase evidence rules rather than ground-truth `CONFIRMED`.

**Preferred Tag**: [CODE-TRACE]
