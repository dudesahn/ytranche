# Recon Magic Coverage Gap Notes

Scope inspected: `magic/target-functions.json`, `context_output/src/**`, `test/fizz/**/*.sol`, `echidna.yaml`, `medusa.json`.

## High-Confidence Coverage Gaps

### Auth-gated strategy secondary handlers

Likely affected targets:
- `TrancheStrategy`: `setDoHealthCheck`, `setLossLimitRatio`, `setOpen`, `setProfitLimitRatio`
- `LockedTrancheStrategy`: `setCooldownDuration`, `setDoHealthCheck`, `setLossLimitRatio`, `setOpen`, `setProfitLimitRatio`, `setWithdrawalWindow`

Root cause:
- These functions are `onlyManagement()` in the source context.
- The generated `_trancheStrategy_*` and `_lockedTrancheStrategy_*` helpers call the target directly without `vm.prank(management)`.
- By contrast, Hook and Controller secondary helpers do prank the required role.
- Because the calls are wrapped in `try/catch`, LCOV may show only modifier/revert-side coverage or no useful body coverage, with no failing sequence.

Priority improvement:
- Add management-pranked shortcut handlers for strategy and locked-strategy config setters.
- Clamp `setProfitLimitRatio` to `1..type(uint16).max`; current handler passes raw `arg0`, so even after auth is fixed a large or zero value will revert before body coverage.

### Missing equity-tranche surface

Likely affected targets:
- Not directly listed as a separate contract in `target-functions.json`, but `eTranche` is configured in setup and returned by `toRegisteredTranche` / `toLimitTarget`.
- Any `LockedTrancheStrategy` behavior unique to the third registered tranche will be weakly covered.

Root cause:
- Strategy handlers only exercise `aTranche`.
- Locked strategy handlers only exercise `bTranche`.
- `eTranche` is included in controller and Hook target selection, but there is no deposit/mint/startCooldown/withdraw/redeem/transfer path for `eTranche`.

Priority improvement:
- Add a generic locked-tranche selector helper that chooses between `bTranche` and `eTranche`, or add a small `equityLockedTranche_*_clamped` suite mirroring the current locked handlers.

### Hook rate-limit and aggregate-cap starvation

Likely affected targets and branches:
- `Hook.depositCap`, `Hook.withdrawCap`, `available_deposit_limit`, `available_withdraw_limit`
- `Hook.post_deposit`, `Hook.post_withdraw`
- Strategy `deposit`, `mint`, `withdraw`, `redeem` post-hook paths

Root cause:
- In Hook, zero `depositRateLimit`, `withdrawRateLimit`, or `depositLimit` means zero allowed.
- `hook_secondary` can set target and main-vault limits to arbitrary values, including zero or values below current assets / used amount.
- `depositCap(tranche)` is the min of tranche headroom and main-vault headroom, so a bad limit on either side starves all tranche deposits.
- `withdrawCap(tranche)` is the min of tranche withdraw-rate headroom and `controller.vaultMaxWithdraw()`.
- Consumption resets only when `block.timestamp >= windowStart + rateLimitWindow`; the handler can set the window up to 30 days but has no dedicated "advance past Hook window and reopen headroom" shortcut.

Priority improvement:
- Add an explicit `hook_openCapsFor(target, amount)`-style shortcut that sets deposit/withdraw rate limits and aggregate deposit limit for both the selected tranche and `mainVault`.
- Add a paired time-skip shortcut for `rateLimitWindow + 1`.
- Bias cap amounts above `MAX_ACTION_AMOUNT` / current assets to keep clamped deposit/withdraw paths alive during coverage runs.

### Share/balance availability and duplicate raw handlers

Likely affected targets:
- `TrancheStrategy`: `redeem`, `withdraw`, `transfer`, `transferFrom`
- `LockedTrancheStrategy`: `startCooldown`, `cancelCooldown`, `redeem`, `withdraw`, `transfer`, `transferFrom`

Root cause:
- The clamped handlers correctly return early when the selected actor has no shares or no `maxWithdraw`.
- But the raw public handlers are also exposed on `FuzzTester` and accept arbitrary amounts/owners/receivers; they are likely to revert or hit no-op catch paths often.
- Actor switching is global, and deposits can mint to a receiver different from `actor`, so later share-dependent calls may select an actor with no balance unless the sequence happens to switch to the receiver.

Priority improvement:
- Prefer clamped handlers in the fuzzer target set if possible, or add shortcut handlers that deposit/mint directly to `actor` immediately before share-consuming flows.
- For transferFrom, keep the existing approval shortcut but ensure `from` is chosen from actors with nonzero balance rather than arbitrary `toActor(from)`.

### Locked cooldown/time-window preconditions

Likely affected targets:
- `LockedTrancheStrategy.startCooldown`
- `LockedTrancheStrategy.cancelCooldown`
- `LockedTrancheStrategy.withdraw`
- `LockedTrancheStrategy.redeem`
- `LockedTrancheStrategy.availableWithdrawLimit`

Root cause:
- `startCooldown` requires `_shares > 0`, `cooldownDuration > 0`, and caller balance.
- `cancelCooldown` requires an active cooldown.
- `availableWithdrawLimit` returns zero until cooldown exists, cooldown has ended, and current time is not beyond `windowEnd`.
- The handler has a useful `_ensureMatureCooldown` path for withdraw/redeem, but it depends on the actor already having `bTranche` shares.
- Config setters that would vary `cooldownDuration` and `withdrawalWindow` are currently blocked by the missing management prank noted above.

Priority improvement:
- Add one deterministic shortcut: deposit/mint to `actor`, start cooldown for a clamped share amount, warp to `cooldownEnd + 1`, then call withdraw/redeem.
- Keep the current cancellation shortcut, but seed a cooldown with `bTranche` or `eTranche` shares first.

### Reserve accounting preconditions

Likely affected targets:
- `TrancheController.fundReserve`
- `TrancheController.withdrawReserve`
- `TrancheController.settle` loss path reserve draw

Root cause:
- `fundReserve` is straightforward and the handler mints/approves assets, but it requires a nonzero `reserveVault` and a functioning 4626 deposit path.
- `withdrawReserve` returns early if `reserveVault == address(0)` or controller reserve shares are zero.
- The `settle` reserve draw branch only fires on negative PnL and positive reserve assets.

Priority improvement:
- Add a reserve-seeding shortcut that funds reserve, asserts/observes controller reserve shares, then exercises `withdrawReserve`.
- For settlement coverage, pair reserve funding with a controlled negative-PnL setup if the harness exposes one; otherwise expect the reserve-loss branch to remain weak.

### Settlement/report preconditions

Likely affected targets:
- `Keeper.settleAndReport`
- `TrancheController.settle`
- `TrancheStrategy.report`
- `LockedTrancheStrategy.report`

Root cause:
- `Keeper.settleAndReport` calls `controller.settle()` and then reports every tranche.
- The handler pranks `keeper`, and setup grants `KEEPER_ROLE` to `keeperContract`, but direct `controller.settle()` is pranked as `keeper`. Coverage depends on the underlying authorizer state also recognizing that address as a keeper.
- Interesting settlement branches require nonzero tranche claims plus positive or negative PnL. Plain deposits tend to cover only the neutral/accrual path unless sequences create surplus, loss, paused accrual, or pending excess.
- `report()` body coverage also depends on TokenizedStrategy delegatecall behavior, health-check state, and whether `controller.realizeExcess` has anything to realize.

Priority improvement:
- Add a "settle scenario" shortcut: seed deposits into all tranches, advance time, optionally fund reserve, then call `settle` and `report`.
- Add a specific paused-accrual/resume path only if there is a harness-safe way to force a loss; otherwise `resumeAccrual` will mostly revert on `!paused`.

### Controller config edge constraints

Likely affected targets:
- `TrancheController.setTrancheExcessShareBps`
- `TrancheController.setTrancheTargetBps`
- `TrancheController.resumeAccrual`

Root cause:
- `setTrancheTargetBps` is well clamped to `< MAX_BPS`.
- `setTrancheExcessShareBps` clamps each input to `0..MAX_BPS`, but still reverts if the total across other tranches would exceed `MAX_BPS`.
- `resumeAccrual` requires the tranche to already be registered and `accrualPaused == true`; the handler picks registered tranches but does not create the paused state.

Priority improvement:
- Add a low-BPS excess-share shortcut that first sets all tranches to a known small allocation before varying one.
- Treat `resumeAccrual` as dependent on a forced/observed loss path; otherwise deprioritize before LCOV.

## Top Improvements To Prioritize

1. Fix strategy secondary auth: add `vm.prank(management)` around `TrancheStrategy` and `LockedTrancheStrategy` setter calls, and clamp profit ratio to a valid nonzero uint16 range.
2. Add Hook cap/window shortcuts: configure nonzero high deposit and withdraw limits for selected tranche plus main vault, and provide a `skipTime(rateLimitWindow + 1)` helper.
3. Add deterministic share-seeding flows: deposit/mint to `actor` immediately before withdraw/redeem/transfer/startCooldown handlers.
4. Add locked-tranche mature-cooldown shortcut: seed shares, start cooldown, warp into the withdrawal window, then withdraw/redeem/cancel.
5. Add eTranche coverage: mirror locked handlers for `eTranche` or generalize the locked handler to select both locked tranches.
6. Add settlement scenario shortcuts only after the above: seed all tranches, settle/report, and separately attempt reserve-funded loss/resume paths if the harness can create PnL.

Expected LCOV root causes before fixes: strategy setter bodies undercovered due auth, Hook cap branches skewed to zero-headroom, share-consuming functions dominated by early balance/maxWithdraw returns, locked withdrawal branches dependent on cooldown time state, controller reserve/loss/resume branches dependent on hard-to-create economic states, and `eTranche` behavior mostly absent from direct strategy flow coverage.
