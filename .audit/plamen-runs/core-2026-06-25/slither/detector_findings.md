# Detector Findings (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `static_analysis.md`

# Static Analysis

SLITHER UNAVAILABLE - grep-based fallback. Coverage is limited.

## Checks Run
- Low-level call scan: no `.call`, `.call{...}`, or `.delegatecall` patterns found in scoped production files.
- Loop scan: loops found in `TrancheController`, `Keeper`, and `VaultV3WithdrawLimit`; these are bounded by tranche count or Yearn queue length.
- Divide-before-multiply spot check: no obvious divide-then-multiply arithmetic pattern found in scoped production code.

## Manual Follow-up
- `TrancheController.settle()` contains the dominant accounting loops and the main reserve/main-vault interaction path.
- `Keeper.settleAndReport()` is the main external fan-out point because it calls `report()` across all registered tranches after settlement.
- `VaultV3WithdrawLimit.maxWithdraw()` mirrors Yearn queue traversal and should be compared against the exact upstream vault semantics during later depth review.

## Unused Struct Field Review
- No clearly unused fields were identified in `Hook.Bucket`, `LockedTrancheStrategy.UserCooldown`, or `TrancheController.Tranche`.
