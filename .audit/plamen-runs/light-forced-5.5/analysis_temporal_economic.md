# Temporal/Economic breadth analysis

## Scope

Focus: `settle` / `report` ordering, stale parameter windows, cooldown timing, Yearn V3 withdraw-limit mirroring, reserve economics, and timing-sensitive deposit/withdraw behavior.

## Candidate Findings

### [TE-1] Junior holders can exit against stale face-value claims before a loss is settled

- Affected paths:
  - `src/TrancheController.sol:413-437` `withdrawFromTranche`
  - `src/Hook.sol:183-190` `withdrawCap`
  - `src/TrancheStrategy.sol:148-158` `availableWithdrawLimit`
  - `src/TrancheController.sol:482-563` `settle`
- Why it matters:
  - Losses are only allocated to tranche baselines/pending excess during `settle()`.
  - Before that happens, each tranche still reports `totalAssets()` from `controller.liveAssets(...)`, which is just pre-settlement baseline plus target accrual.
  - Withdraw gating only checks rate-limit headroom plus `controller.vaultMaxWithdraw()`. It does not haircut a junior tranche by current `trancheCoverage(...)` or by already-observable vault under-collateralization.
  - `withdrawFromTranche()` then debits the caller tranche's baseline by the requested amount and pulls whatever the main vault can currently deliver. If the Yearn vault has already recognized a loss but the controller has not settled yet, a junior holder can redeem before the reverse-priority loss waterfall lands, pushing more of the remaining loss onto the tranches still left in the system.
- Concrete evidence:
  - `trancheCoverage()` already exposes under-coverage information at `src/TrancheController.sol:360-380`.
  - The test suite explicitly accepts this timing window in `src/test/Hook.t.sol:10-34` (`test_insolvency_allowsDepositsAndWithdrawals`), including the comment that exits remain allowed while a junior tranche is under-covered.
- Impact:
  - Economic value can move from faster junior redeemers to slower junior holders, seniors, or the reserve, depending on who remains when the keeper finally calls `settle()`.
  - In a stress event this creates a predictable run incentive: monitor Yearn loss realization, redeem junior paper first, and leave the waterfall to socialize the loss afterward.
- Likelihood: Medium-High
  - Requires a time gap between external vault loss recognition and controller settlement, but that gap is an intended operational mode, not a corner case.

### [TE-2] Deposits after `settle()` but before `report()` can buy into already-assigned `pendingExcess`

- Affected paths:
  - `src/TrancheController.sol:447-457` `realizeExcess`
  - `src/TrancheController.sol:497-518` profitable `settle`
  - `src/TrancheStrategy.sol:97-106` `_strategyTotalAssets` / `_harvestAndReport`
  - `src/Hook.sol:176-180, 298-302` `depositCap` / `_vaultDepositLimit`
  - `src/periphery/Keeper.sol:19-26` optional atomic `settleAndReport`
- Why it matters:
  - A profitable `settle()` records tranche profit as `pendingExcess`, but that amount is intentionally excluded from live NAV until `report()` realizes it.
  - New deposits are still priced off `controller.liveAssets(...)` because `TrancheStrategy._strategyTotalAssets()` returns only live assets, not live assets plus pending excess.
  - As a result, a user depositing into B/E after `settle()` but before `report()` mints shares at a price that ignores already-assigned profit, then participates in the later NAV jump when `report()` calls `realizeExcess()`.
- Concrete evidence:
  - `src/test/Hook.t.sol:82-101` shows this state directly: after `_settle()`, B has `0.63e18` pending excess while `totalAssets()` still reads only `20.85e18`; after `_reportTranches()`, `totalAssets()` jumps to `21.48e18`.
  - The batch helper in `src/periphery/Keeper.sol:19-26` removes the window only when operators always use `settleAndReport()`. The controller still exposes standalone `settle()`, so the dilution window remains part of the live design.
- Impact:
  - Existing holders can be diluted out of profit that was already economically assigned to them at settlement.
  - This is most relevant for tranches with nonzero `excessShareBps`, where opportunistic deposits can target known reportable profit.
- Likelihood: Medium
  - Exploitable whenever keepers call `settle()` and `report()` in separate transactions, or if one tranche report is delayed/reverted while others succeed.

## Notes / No Issue Found

- `settle()` itself does not appear to double-count profit across repeated calls without reports. The second settle measures `vaultAssets - (baseline + pending)` and leaves existing pending excess unchanged if no new vault PnL arrived. This is also covered in `src/test/Invariants.t.sol:185-196`.
- Report ordering across tranches does not look state-coupled. `Keeper.settleAndReport()` iterates A/B/E in priority order, but `realizeExcess()` only moves the caller's own `pendingExcess` into its own baseline.
- The cooldown bucket is share-based, not asset-based (`src/LockedTrancheStrategy.sol:137-145, 202-210`), which means report-time price-per-share changes do not let a user withdraw more cooled shares than were actually matured. I did not find a direct cooldown bypass from profit realization timing.
- Yearn V3 withdraw-limit mirroring looks conservative rather than optimistic. Tranche exits are bounded by `vaultMaxWithdraw()` and the direct main-vault hook uses the resolved queue mirror in `VaultV3WithdrawLimit`; I did not find an obvious stale-queue over-withdraw bug from the local code alone.
