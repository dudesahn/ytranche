# Verification H-05

Finding ID: H-05
Title: Management can manually unfreeze loss-hit tranches without recovery checks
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
- Output: Structural authority-boundary trace. A meaningful executable harm assertion would require building a loss settlement state and role-timed withdrawal/report sequence; the cited code directly establishes the missing recovery check.

### Trace
- `unfreeze(address _tranche)` is callable by `MANAGEMENT_ROLE`, requires only that the tranche is registered, sets `tranche.frozen = false`, and resets `tranche.lastAccrual = block.timestamp` (`src/TrancheController.sol:256-263`).
- `_liveAssetsView()` returns exactly `baselineAssets` while frozen, but once unfrozen it resumes target-rate accrual based on elapsed time and `targetRatePerSecondWad` (`src/TrancheController.sol:593-598`).
- The profit branch in `settle()` separately auto-unfreezes frozen tranches only when `pnl > 0`, giving the automatic path a recovery condition (`src/TrancheController.sol:482-518`).
- STR-2 and CC-07 identify that manual unfreeze lacks the recovery/profit check, so management can restart accrual for a loss-hit tranche before the main vault has recovered.

### Assessment
The cited code confirms the finding. The harm is bounded by semi-trusted management authority, elapsed time, target rate, liquidity, and later settlement, but the missing condition is real: manual unfreeze can create resumed claim accrual that the automatic path would not allow absent positive settlement.

**Preferred Tag**: [CODE-TRACE]
