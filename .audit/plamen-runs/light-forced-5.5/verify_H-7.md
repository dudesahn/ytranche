# H-7 Verification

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
- Output: Structural temporal-accounting issue. The harm is an inter-transaction stale-loss window between external Yearn loss recognition and controller settlement.

### Verification Notes
The claimed harm is that junior holders can exit before the controller applies the junior-first loss waterfall, shifting some remaining waterfall loss to holders who stay.

Before settlement, a tranche's `availableWithdrawLimit()` simply returns `hook.withdrawCap(address(this))` (`src/TrancheStrategy.sol:148-158`). `Hook.withdrawCap()` is bounded by the tranche's rate-limit bucket and `CONTROLLER.vaultMaxWithdraw()` (`src/Hook.sol:183-190`); it does not consult tranche coverage or pending waterfall loss. When a tranche withdraws, `withdrawFromTranche()` accrues and debits the caller tranche's baseline by the requested amount, then redeems from the main vault and transfers only the assets received (`src/TrancheController.sol:413-437`).

The controller's tranche loss allocation happens only during `settle()`: if `pnl < 0`, reserve absorbs first, then tranches absorb in reverse priority order, junior first, from pending excess and then baseline (`src/TrancheController.sol:519-563`). Until that function runs, junior baseline remains at stale face value for the tranche withdrawal path and withdraw gating.

The finding is not that the redeemer avoids all Yearn redemption loss. `withdrawFromTranche()` can transfer less than the debited baseline if the Yearn vault delivers less. The confirmed issue is narrower: pre-settlement withdrawal is not constrained by current tranche coverage and occurs before the reverse-priority waterfall can impose the junior tranche's intended first-loss haircut. The primary artifact `TE-1` describes this run incentive and stale-loss window.

**Preferred Tag**: [CODE-TRACE]
