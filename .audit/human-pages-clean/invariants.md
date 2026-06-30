# Human Pages Clean-Room Invariants

## Accounting and waterfall

`INV-01`: Only registered tranche contracts may mutate controller accounting through deposit, withdrawal, or excess-realization hooks.
- relied on by: `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`
- evidence: `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`

`INV-02`: `settle()` is the sole transition that assigns profit to `pendingExcess` or socializes loss through the reserve-plus-junior-first waterfall.
- relied on by: all tranche pricing and coverage assumptions
- evidence: `README.md:72`, `src/TrancheController.sol:482-559`

`INV-03`: Pending excess is excluded from live tranche NAV until the tranche calls `report()` and `realizeExcess()`.
- relied on by: tranche `convertToAssets`, deposit pricing, profit locking
- evidence: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-514`, `src/TrancheStrategy.sol:101-106`

`INV-04`: Withdrawal paths must not let a tranche escape losses that should be assigned by the waterfall after vault PnL has already changed.
- relied on by: junior-first loss ordering
- evidence: `src/TrancheController.sol:413-436`, `src/TrancheController.sol:519-559`, `src/Hook.sol:183-190`

`INV-05`: Profit allocated to an excess tranche should only benefit holders who bore the economic state that generated that profit, not later entrants or an empty tranche's first depositor.
- relied on by: fairness of `excessShareBps`
- evidence: `README.md:45`, `src/TrancheController.sol:497-514`, `src/TrancheController.sol:447-457`

`INV-06`: Reserve support is a settlement-time backstop and must not permanently block loss settlement when configured.
- relied on by: liveness during loss events
- evidence: `README.md:81`, `src/TrancheController.sol:525-529`, `src/TrancheController.sol:574-584`

## Authority and governance

`INV-07`: Two-step governance/default-admin handoffs should end with exactly one live holder and no lingering pending holder after claim.
- relied on by: role safety and operator expectations
- evidence: `src/periphery/Authorizer.sol:62-67`, `src/periphery/Authorizer.sol:93-127`

`INV-08`: A tranche strategy's hook-rotation authority should track the current intended governance domain, not a stale immutable address after control-plane handoff.
- relied on by: ability to recover or replace hook policy safely
- evidence: `src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:77-82`

`INV-09`: Governance/default-admin superuser semantics in `Authorizer` should not leave a previously nominated account able to keep replacing the live holder.
- relied on by: safe use of `isAuthorized()`
- evidence: `src/periphery/Authorizer.sol:76-77`, `src/periphery/Authorizer.sol:114-123`

## Deployment and factory assumptions

`INV-10`: Fresh tranche instances should not retain upstream TokenizedStrategy defaults that contradict the repo's deployment baseline unless that normalization is intentionally deferred and enforced elsewhere.
- relied on by: fee routing and profit-unlock behavior
- evidence: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:97-100`, `script/Deploy.s.sol:59-70`

`INV-11`: `performanceFeeRecipient` stored on the factory should either be applied to newly created strategies or be treated as dead configuration.
- relied on by: operator expectation when using factory deployments
- evidence: `src/TrancheFactory.sol:27`, `src/TrancheFactory.sol:44`, `src/TrancheFactory.sol:89-100`

## User flow and liquidity

`INV-12`: Hook withdrawal gating should preserve the ability to exit without letting users redeem against stale tranche coverage after vault losses are already known.
- relied on by: solvency-sensitive redemption fairness
- evidence: `src/Hook.sol:183-190`, `README.md:102`

`INV-13`: Locked tranches may delay exits, but matured cooldown positions remain exposed to the same accounting windows as atomic tranches once withdrawable.
- relied on by: B/E tranche safety
- evidence: `src/LockedTrancheStrategy.sol:130-152`, `src/LockedTrancheStrategy.sol:156-173`

`INV-14`: Direct `settle()` and batched `settleAndReport()` should not create exploitable windows where historical profit is claimable by a same-block or mempool-front-running entrant.
- relied on by: fair realization of historical excess
- evidence: `src/periphery/Keeper.sol:19-26`, `src/TrancheController.sol:497-514`
