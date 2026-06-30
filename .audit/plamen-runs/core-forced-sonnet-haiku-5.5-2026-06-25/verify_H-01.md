# H-01 Verification

Finding ID: H-01
Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

### Claim Verified
Junior tranches can withdraw before keeper settlement and reduce their own baseline before the settlement loss waterfall runs, causing residual unsettled loss to be absorbed by remaining tranches instead of the junior tranche that exited.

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
- Output: Structural verifier shard. No executable harness was written because the assigned row is structural and the harm depends on externally reflected Yearn vault NAV between independent keeper settlement events and user withdrawals.

### Verification Trace
The finding is confirmed by the cited controller ordering.

`withdrawFromTranche()` is callable by a registered tranche and rolls forward only that tranche's accounting. It then caps the requested withdrawal to that tranche's own `baselineAssets`, subtracts the amount from the same baseline, redeems from the shared Yearn vault, and transfers the received assets back to the tranche (`src/TrancheController.sol:413-437`). It does not call `settle()`, does not check `trancheCoverage()`, and does not account for senior claims before debiting the junior claim.

The waterfall loss logic is only in `settle()`. There, the controller first accrues every tranche and computes PnL as `vaultAssets() - totalClaim` (`src/TrancheController.sol:482-495`). If PnL is negative, reserve absorbs first, then losses are applied in reverse priority order, junior first, against each tranche's `pendingExcess` and `baselineAssets` (`src/TrancheController.sol:519-558`).

Concrete trace with the code's own accounting:

1. Senior claim is 100 and junior claim is 100, so total claim is 200.
2. The main vault falls to 150 before `settle()`.
3. Junior withdraws 100 first. `withdrawFromTranche()` reduces junior `baselineAssets` from 100 to 0 before any waterfall loss allocation.
4. The shared vault now has 50 assets left backing the senior's 100 claim.
5. A later `settle()` sees total claim of 100 and vault assets of 50, so the remaining 50 loss cannot be charged to the exited junior baseline and is charged to remaining claims.

The reserve does not refute this path because the withdrawal code comments and implementation make the reserve a settlement-time backstop only, not a redemption source (`src/TrancheController.sol:404-437`). The primary artifact `EDA-1` reaches the same conclusion: withdrawal caps are liquidity limits, not priority-solvency limits, and the waterfall is delayed until keeper settlement.

### Conclusion
Confirmed. The code enforces tranche priority only at settlement, while withdrawals can reduce a junior tranche's claim before that settlement. That creates a real pre-settlement exit race under reflected vault losses.

**Preferred Tag**: [CODE-TRACE]
