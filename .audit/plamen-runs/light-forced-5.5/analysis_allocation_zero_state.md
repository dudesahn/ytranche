# allocation_zero_state

## Scope

Focus: share-allocation fairness, zero-state/empty-vault behavior, tranche waterfall allocation, reserve ERC4626 accounting, cooldown share lifecycle, rounding/dust, and preview-vs-actual edge states. Analysis used local source plus x-ray/test artifacts only. Network/MCP not used.

## Candidate findings

### [AZ-1] Post-settlement, pre-report deposits can buy into already-earned `pendingExcess`

- Affected files/functions:
  - `src/TrancheController.sol:447-455` `realizeExcess()`
  - `src/TrancheController.sol:482-515` `settle()`
  - `src/TrancheStrategy.sol:97-106` `_strategyTotalAssets()` / `_harvestAndReport()`
- Why it happens:
  - `settle()` assigns profit to each tranche as `pendingExcess`, but explicitly keeps that amount out of live NAV until a later `report()`.
  - The ERC4626 share price exposed by the tranche strategy is driven by `CONTROLLER.liveAssets(address(this))`, which excludes `pendingExcess`.
  - A new depositor between `settle()` and `report()` therefore mints shares against a stale, lower `totalAssets()` denominator, then participates pro rata when `report()` later realizes the already-assigned `pendingExcess` into baseline.
- Concrete example:
  - The existing tests show B at `20.85e18` live assets and `0.63e18` pending excess after settle (`src/test/Invariants.t.sol:166-181`).
  - A depositor entering B before report mints against `20.85e18`, not the economic claim `21.48e18`, and captures part of the `0.63e18` that was meant for pre-existing B holders.
- Impact:
  - Dilution of incumbent tranche holders whenever keepers call `settle()` without atomically following with tranche `report()`.
  - This is an allocation-fairness failure, not just a UI mismatch; it directly changes who receives settled profit.
- Likelihood:
  - Medium. The repo ships a `Keeper.settleAndReport()` helper, but `settle()` is still separately callable and nothing in the tranche deposit path blocks deposits while `pendingExcess > 0`.

### [AZ-2] Tranche deposit ceilings ignore `pendingExcess`, so cap enforcement is weaker than the tranche’s economic claim

- Affected files/functions:
  - `src/Hook.sol:176-180` `depositCap()`
  - `src/Hook.sol:298-302` `_vaultDepositLimit()`
  - `src/TrancheStrategy.sol:136-138` `availableDepositLimit()`
- Why it happens:
  - Hook-side tranche deposit caps are computed from `IVault(_target).totalAssets()`.
  - For tranche strategies, `totalAssets()` resolves to controller `liveAssets()`, which excludes `pendingExcess`.
  - The controller itself treats `liveAssets + pendingExcess` as the tranche’s full claim (`src/TrancheController.sol:349-357`, `369-373`), so the cap surface and the accounting surface diverge.
- Evidence in tests:
  - `src/test/Hook.t.sol:82-101` intentionally demonstrates that after B has `0.63e18` pending excess, `maxDeposit()` is still computed from `20.85e18` live assets only.
- Impact:
  - Management can believe a tranche is capped at a given aggregate exposure while profitable settled-but-unreported excess leaves extra headroom.
  - Combined with [AZ-1], this increases the size of the unfair post-settlement deposit window.
- Likelihood:
  - High. This is current intended behavior per tests, so it will occur whenever deposit limits are relied on as economic exposure caps rather than just live-NAV caps.

## No-issue notes

- Empty-tranche settlement looks clean in the current controller math. Registration initializes `baselineAssets = 0`, and zero-supply settle paths are covered by `src/test/Invariants.t.sol:130-147`; I did not find a first-depositor inflation issue caused by stale controller balances on a freshly empty tranche.
- Cooldown buckets are share-denominated and remain economically active by design. `LockedTrancheStrategy.availableWithdrawLimit()` converts cooled shares at current PPS (`src/LockedTrancheStrategy.sol:130-145`), and `_postWithdrawHook()` decrements cooled shares by actual burned shares (`196-210`). I did not find a zero-state bug there beyond the broader post-settlement pricing issue above.
- Reserve accounting is internally consistent for standard ERC4626 behavior: backing/coverage count reserve via `convertToAssets(balanceOf)`, and settlement loss draws use share-exact `redeem` semantics to avoid asset-exact withdraw rounding traps (`src/TrancheController.sol:338-346`, `574-586`).
