# H-02 Verification

Finding ID: H-02
Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

### Claim Verified
After profitable settlement but before tranche report, newly deposited shares are priced against live assets that exclude already allocated `pendingExcess`, allowing late or first deposits to receive value from profit settled before they entered.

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
- Output: Structural verifier shard. No executable harness was written because the assigned row is structural and the harm depends on the cross-function ordering between standalone settlement, ERC4626/TokenizedStrategy share pricing, and later report realization.

### Verification Trace
The finding is confirmed by the cited settlement/report split.

`pendingExcess()` is explicitly documented as excess recorded at settlement and "Not part of the Tranche's live NAV" (`src/TrancheController.sol:322-325`). `totalClaims()` includes `_liveAssetsView(tranche) + tranche.pendingExcess` for settlement accounting (`src/TrancheController.sol:349-357`), so pending excess is a real tranche claim even while excluded from live NAV.

On profitable settlement, the controller allocates the positive PnL into each tranche's `pendingExcess` according to `excessShareBps` (`src/TrancheController.sol:497-515`). That allocation does not immediately increase the tranche strategy's pricing NAV.

The only realization path is `realizeExcess()`, which is callable by the tranche and moves all caller `pendingExcess` into `baselineAssets` (`src/TrancheController.sol:447-457`). `TrancheStrategy._harvestAndReport()` calls `CONTROLLER.realizeExcess()` and then returns `_strategyTotalAssets()` (`src/TrancheStrategy.sol:101-106`), while `_strategyTotalAssets()` itself returns `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-99`).

The keeper helper can perform the safe atomic sequence by calling `settle()` and then reporting every tranche (`src/periphery/Keeper.sol:19-26`). However, `TrancheController.settle()` is independently callable by an authorized keeper (`src/TrancheController.sol:482`), so the source permits a state where settlement has assigned pending excess but report has not yet realized it.

Concrete trace:

1. A tranche has 100 shares and 100 live assets.
2. `settle()` assigns 20 of profit to that tranche as `pendingExcess`.
3. Before report, `_strategyTotalAssets()` still exposes only the 100 live assets.
4. A late depositor adds 100 assets and mints against a price that excludes the already settled 20 pending profit.
5. A later report calls `realizeExcess()`, moving the 20 into baseline assets now shared across both old and new shares.

The zero-supply variant is also confirmed by the same code path: if supply reaches zero while `pendingExcess` remains nonzero, the next first depositor mints against a live NAV that omits the stale pending profit, and the later report realizes that profit to the new supply. Primary artifacts `SAF-1`, `ZS-1`, and `VS-002` all identify this as a settled-profit ownership transfer rather than a display-only lag.

### Conclusion
Confirmed. The code records settled profit as a tranche-level pending claim but excludes it from the tranche share-pricing NAV until report, creating a deposit-before-report value capture window.

**Preferred Tag**: [CODE-TRACE]
