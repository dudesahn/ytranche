# H-5 Verification

Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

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
- Output: Structural temporal-accounting issue. The harm depends on asynchronous Yearn vault PnL being reflected in the controller's vault shares before controller settlement, so direct code tracing is the meaningful local verifier.

### Verification Notes
The claimed harm is dilution of incumbent tranche holders because a depositor can mint against stale tranche NAV after Yearn profit exists externally but before that profit is settled into tranche accounting.

`TrancheStrategy._strategyTotalAssets()` returns `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-106`). `liveAssets()` returns `_liveAssetsView(tranche)` (`src/TrancheController.sol:314-320`), and `_liveAssetsView()` is only baseline plus target-rate accrual when not frozen (`src/TrancheController.sol:592-598`). It does not include unsettled Yearn vault profit.

The controller's actual external Yearn position is measured separately by `vaultAssets()`, which converts the controller's Yearn vault shares to assets (`src/TrancheController.sol:328-331`). During `settle()`, the controller accrues tranche claims, computes `pnl = vaultAssets() - totalClaim`, and if positive allocates that excess into each tranche's `pendingExcess` (`src/TrancheController.sol:482-518`). A tranche deposit before that point calls `depositFromTranche()`, accrues the tranche baseline, adds the new principal to `baselineAssets`, and deposits the assets into the Yearn vault (`src/TrancheController.sol:391-401`).

Therefore, a deposit can mint shares against `liveAssets()` that excludes already-earned Yearn profit, then share in the later `settle()` allocation of that pre-existing profit once it becomes tranche `pendingExcess` and is realized on report. The primary artifact `FL-1` describes the same stale-NAV window and incumbent-holder dilution.

**Preferred Tag**: [CODE-TRACE]
