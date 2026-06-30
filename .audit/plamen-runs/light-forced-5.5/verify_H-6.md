# H-6 Verification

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
- Output: Structural settle/report ordering issue. The local code directly shows a state window where profit has been assigned to `pendingExcess` but is excluded from tranche NAV and deposit-cap calculations.

### Verification Notes
The claimed harm is that, after a profitable `settle()` but before tranche `report()`, deposits and cap checks operate on stale NAV because assigned profit remains in `pendingExcess`.

On profit, `settle()` calculates `excess = uint256(pnl)` and adds each tranche's allocation to `tranche.pendingExcess` (`src/TrancheController.sol:497-518`). `realizeExcess()` later moves `pendingExcess` into `baselineAssets` and clears it, but only when called by the tranche (`src/TrancheController.sol:447-457`). The tranche report path calls `CONTROLLER.realizeExcess()` inside `_harvestAndReport()` before returning `_strategyTotalAssets()` (`src/TrancheStrategy.sol:101-106`).

Until that report occurs, `_strategyTotalAssets()` still returns `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-106`), and `liveAssets()` excludes `pendingExcess` because it delegates to `_liveAssetsView()`, which uses baseline plus target accrual only. The hook's tranche deposit cap also depends on the target vault's current `totalAssets()` through `_vaultDepositLimit(..., IVault(_target).totalAssets())` (`src/Hook.sol:176-180`, `src/Hook.sol:298-302`). For a tranche target, that `totalAssets()` is the same stale tranche NAV until report.

The primary artifact `FL-2` matches the trace: a standalone `settle()` or delayed per-tranche reports creates a window where already-assigned profit is omitted from share pricing and from cap headroom consumption.

**Preferred Tag**: [CODE-TRACE]
