# H-2 Verification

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
- Output: Structural authorization/automation coupling issue. The relevant harm is an operational batch-path DoS caused by divergent authority configuration, which is directly traceable in the cited code without a meaningful local harm assertion.

### Verification Notes
The claimed harm is that one tranche's local keeper configuration can make the shared `Keeper.settleAndReport()` transaction revert, rolling back the intended settle/report automation path.

`Keeper.settleAndReport()` calls `CONTROLLER.settle()` and then loops over every tranche returned by `getTranchesByPriority()`, calling `ITrancheStrategy(tranches[i]).report()` in the same transaction (`src/periphery/Keeper.sol:19-28`). The Yearn `report()` implementation is `external nonReentrant onlyKeepers` (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406`), and `onlyKeepers` requires the caller to be the strategy's management or keeper (`lib/tokenized-strategy/src/TokenizedStrategy.sol:283-285`).

The factory only sets the initial tranche keeper during deployment in `_configureStrategy()` (`src/TrancheFactory.sol:97-101`). After deployment, the strategy-local management can call `setKeeper(address)` and update that keeper independently (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855`). If the batch `Keeper` contract is no longer the strategy-local keeper or management for any tranche, that tranche's `report()` reverts during the loop. Because `settle()` and all `report()` calls are in one transaction, the revert prevents the shared one-shot path from completing.

The primary artifact `AC-2` matches this trace and notes that direct fallback operations may remain possible, but the canonical shared automation path is brittle to a single tranche manager rotating the local keeper.

**Preferred Tag**: [CODE-TRACE]
