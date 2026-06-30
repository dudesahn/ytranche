# Breadth Agent B7 - economic_vault_accounting

[EA-1] High - Pre-settlement redemptions bypass the tranche waterfall and let junior holders outrun senior coverage

Affected code:
- `src/TrancheController.sol:363-380`
- `src/TrancheController.sol:413-436`
- `src/Hook.sol:183-189`
- `src/test/Hook.t.sol:10-34`

Why it matters:
`trancheCoverage()` explicitly computes senior-first coverage from total backing, including reserve (`backingAssets()`), so the intended economics are senior-first on distress. But the actual withdrawal path never consults coverage or priority. `Hook.withdrawCap()` only checks the caller tranche's withdraw rate bucket and the controller's aggregate `vaultMaxWithdraw()`, and `withdrawFromTranche()` immediately debits the caller tranche baseline and redeems shared vault liquidity for that caller.

This means any tranche with positive baseline can redeem shared main-vault liquidity ahead of settlement even when its own coverage is already impaired. The tests codify this behavior: `test_insolvency_allowsDepositsAndWithdrawals()` shows withdrawals remain open while a junior tranche is under-covered, and the reserve remains untouched.

Concrete failure mode:
1. Senior tranche A has claim 70, junior tranche B has claim 20, reserve 10, and risky assets lose 15 before settlement.
2. `trancheCoverage(B)` is already short, but B can still redeem because `withdrawCap()` ignores coverage and only uses `vaultMaxWithdraw()`.
3. If B exits first, it consumes main-vault liquidity that the waterfall says should protect A first.
4. When the keeper later settles, the remaining loss is pushed onto whoever stayed, so effective priority becomes "fastest redeemer first" rather than configured seniority.

Impact:
The waterfall is only enforced at keeper settlement time, not at user exit time. In a stressed market or delayed keeper window, junior or equity holders can front-run senior holders and extract liquidity that should have remained senior-protected.

Remediation ideas:
- Gate redemptions by tranche-specific covered amount, not only global vault deliverable.
- Alternatively force settlement before allowing withdrawals when any tranche is under-covered.
- If the design intentionally allows free exits, document that seniority is advisory until settlement and not enforceable on user redemption paths.

[EA-2] Medium - Depositors can buy into already-settled profit before `report()` realizes `pendingExcess`

Affected code:
- `src/TrancheController.sol:447-455`
- `src/TrancheController.sol:497-518`
- `src/TrancheStrategy.sol:97-106`
- `src/Hook.sol:298-302`
- `src/test/Hook.t.sol:82-100`

Why it matters:
Profits assigned at `settle()` are recorded as `pendingExcess`, but `TrancheStrategy.totalAssets()` still reads only `CONTROLLER.liveAssets(address(this))`, which excludes that pending amount until `report()` calls `realizeExcess()`. During that window, deposits price against stale NAV.

The test suite demonstrates the gap directly:
- after `settle()`, B has `20.85e18` live assets and `0.63e18` pending excess,
- `totalAssets()` still returns `20.85e18`,
- `maxDeposit()` still allows fresh capital before `_reportTranches()` realizes the excess.

Concrete failure mode:
1. Keeper calls `settle()` and records tranche profit as `pendingExcess`.
2. Existing holders have economically earned that profit, but share price still reflects only pre-report NAV.
3. A new depositor mints shares at the stale PPS.
4. The next `report()` realizes `pendingExcess` into baseline, and the new shares participate in profit that was earned before they entered.

Impact:
This dilutes incumbent holders of profitable tranches and rewards depositors who arrive between `settle()` and `report()`. The helper `Keeper.settleAndReport()` narrows the window but does not eliminate it, because `settle()` and each tranche `report()` remain independently callable flows.

Remediation ideas:
- Include `pendingExcess` in tranche NAV for mint pricing, even if report-time locking still uses `realizeExcess()`.
- Or block deposits into a tranche while it has non-zero `pendingExcess`.
- Or make settlement and all tranche reports an atomic required path rather than a best-effort operational pattern.

[EA-3] Medium - Reserve support can fail exactly when the main vault is paused or shut down

Affected code:
- `src/TrancheController.sol:523-528`
- `src/TrancheController.sol:574-585`
- `src/test/EmergencyAdmin.t.sol:53-65`
- `src/test/Hook.t.sol:118-141`

Why it matters:
The reserve is described as a settlement-time backstop, but the implementation does not apply reserve assets directly against claims. `_drawReserveToMain()` first redeems reserve-vault shares and then immediately redeposits the received assets into the main vault. If that deposit path is unavailable, reserve support is unavailable too.

`test_shutdownVault_blocksDepositsAllowsWithdrawals()` shows main-vault deposits are blocked once the vault is shut down. Meanwhile the reserve path depends on `VAULT.deposit(received, address(this))`, and the existing reserve tests only cover the normal case where that deposit succeeds.

Concrete failure mode:
1. Management shuts down or pauses the main vault during stress.
2. A later `settle()` detects loss and tries to use the reserve.
3. `_drawReserveToMain()` redeems reserve assets, then calls back into `VAULT.deposit(...)`.
4. Because deposits are disabled in the halted state, settlement reverts instead of applying the reserve buffer.

Impact:
The protocol can end up in the worst of both worlds during emergency conditions: direct redemptions still do not use reserve assets, and settlement may also be unable to use them. The reserve therefore stops functioning precisely when operators are most likely to halt the vault.

Remediation ideas:
- Let settlement net reserve assets directly against loss accounting without requiring a redeposit into the main vault.
- Or add a halt-mode branch that keeps redeemed reserve assets at the controller and counts them as backing for exits/settlement.
- At minimum, document that pausing or shutting down the main vault also disables reserve replenishment.
