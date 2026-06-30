# Variant Analysis

## HP-H-01 Core Role Handoff

Root cause: pending role is admin of live role, but live-role claim accepts arbitrary `account`; pending role is revoked from `account` rather than `msg.sender`; inherited `revokeRole` is not constrained for core live roles.

Variants found:

- `GOVERNANCE_ROLE` and `PENDING_GOVERNANCE_ROLE`.
- `DEFAULT_ADMIN_ROLE` and `PENDING_DEFAULT_ADMIN_ROLE`.
- Redirect, retained pending authority, repeated rotation, and zero-live-holder bricking all share the same root.

Search terms: `PENDING_GOVERNANCE_ROLE`, `PENDING_DEFAULT_ADMIN_ROLE`, `_grantTwoStepRole`, `revokeRole`.

## HP-H-02 Stale Hook Authority

Root cause: tranches store immutable constructor `GOVERNANCE` instead of querying current shared authorization.

Variants found:

- Base `TrancheStrategy` and `LockedTrancheStrategy` inherit the same `setHook`.
- `TrancheFactory` passes immutable factory `GOVERNANCE` into both new base and locked tranches.
- Direct deployment script passes `gov` to all tranches.

Search terms: `GOVERNANCE`, `setHook`, `new TrancheStrategy`, `new LockedTrancheStrategy`.

## HP-H-03 Stale Profit / Pending Excess

Root cause: tranche pricing reads live baseline/target accrual only, while `pendingExcess` is excluded until report.

Variants found:

- Post-settle/pre-report deposits into any tranche with pending excess.
- Hook deposit cap headroom can also be based on tranche `totalAssets()` excluding pending excess.
- Prior reports also discuss a pre-settlement stale-profit variant where Yearn vault profit exists before controller settlement; this lane validated only the post-settle/pre-report version.

Search terms: `pendingExcess`, `realizeExcess`, `_strategyTotalAssets`, `liveAssets`, `depositCap`.

## HP-H-04 Stale Loss Exit

Root cause: withdrawal cap uses main-vault deliverability and rate limits, not priority-aware coverage.

Variants found:

- Base tranche direct exits.
- Locked tranche exits after cooldown maturity.
- Any lower-priority tranche can benefit before settlement if it has available withdrawal capacity and main-vault deliverability.

Search terms: `withdrawCap`, `vaultMaxWithdraw`, `trancheCoverage`, `withdrawFromTranche`, `settle`.

## HP-M-01 Factory Defaults

Root cause: factory records intended fee recipient but does not set inherited Yearn fee/unlock parameters.

Variants found:

- `newTrancheStrategy`.
- `newLockedTrancheStrategy`.
- Direct deployment script explicitly repairs parameters, confirming the difference in deployment paths.

Search terms: `performanceFeeRecipient`, `setPerformanceFee`, `setProfitMaxUnlockTime`, `_configureStrategy`.
