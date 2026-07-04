# Handler reachability improvements

Scope reviewed: `magic/target-functions.json`, `test/fizz/Base.sol`, `test/fizz/handlers/*.sol`, and context output for `Hook`, `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, and `Keeper`.

## High-value minimal changes

1. Make `Keeper.settleAndReport()` reachable.
   - Current `Base.setup()` grants the deployed `keeperContract` the Authorizer `KEEPER_ROLE`, but `_configureTrancheForFizz()` keeps each TokenizedStrategy keeper set to the EOA `keeper`.
   - `Keeper.settleAndReport()` calls each tranche's `report()` from `address(keeperContract)`, so the Authorizer check can pass while the TokenizedStrategy `onlyKeepers()` check fails.
   - Minimal handler/setup fix: either set each tranche keeper to `address(keeperContract)` before `keeper_settleAndReport()`, or temporarily set it inside `keeper_settleAndReport_clamped()` and restore it to `keeper` afterwards. If changing setup globally, also update `_fizzReportTranches()` to prank `address(keeperContract)` or call reports as management.

2. Clamp `setProfitLimitRatio` in both strategy secondary handlers.
   - `trancheStrategy_secondary()` and `lockedTrancheStrategy_secondary()` pass raw `arg0` into `_setProfitLimitRatio`.
   - The implementation requires `arg0 > 0` and `arg0 <= type(uint16).max`, so raw fuzz values will mostly revert.
   - Minimal fix: use `clampBetween(arg0, 1, type(uint16).max)` for `_trancheStrategy_setProfitLimitRatio` and `_lockedTrancheStrategy_setProfitLimitRatio`. The existing loss-limit clamps are already valid because loss must be `< MAX_BPS`.

3. Clamp deposits and mints to live strategy limits, not only `MAX_ACTION_AMOUNT`.
   - The clamped deposit/mint handlers mint assets but do not consult `maxDeposit(receiver)` / `maxMint(receiver)`.
   - Hook policy can be changed by `hook_secondary()`: deposit limits and rate limits are opt-in/zero-means-zero, so later deposit/mint calls often hit a Hook cap even after minting and approving.
   - Minimal fix: after selecting `receiver`, read `IStrategy(tranche).maxDeposit(receiver)` for deposit and `maxMint(receiver)` for mint. Return if zero; otherwise clamp to `min(_boundActionAmount(seed), max...)`, then mint/approve only the resulting asset amount.

4. Add allowance-prepped withdraw/redeem variants for non-current owners.
   - Current clamped `redeem`/`withdraw` always use `owner = actor`, while raw duplicate overloads accept arbitrary owners but do not prepare balances, allowances, or cooldown state.
   - This reaches direct-owner paths but mostly misses the ERC4626 allowance branch for `owner != msg.sender`.
   - Minimal fix: add one clamped owner-seeded variant per strategy for `redeem` and `withdraw`: map `owner = toActor(ownerSeed)`, choose `receiver = toActor(receiverSeed)`, approve `actor` from `owner` for the required shares, clamp to `owner`'s `maxRedeem` / `maxWithdraw`, and call as `actor`. Mirror the existing `transferFrom_clamped` pattern.

5. Make locked cooldown prep resilient when cooldowns are disabled.
   - `lockedTrancheStrategy_startCooldown_clamped()` returns on zero balance, but if `lockedTrancheStrategy_secondary()` has set `cooldownDuration` to `0`, the prepared call still reverts with `no cooldown`.
   - Minimal fix: in the clamped start-cooldown path, if `cooldownDuration() == 0`, set it to a small nonzero value as management before calling `startCooldown`. Keep raw/unclamped paths available for testing the revert.
   - For `withdraw`/`redeem`, `_ensureMatureCooldown()` is directionally good; keep the stale-window restart behavior and `skipTime(cooldownEnd - block.timestamp + 1)`.

6. Clamp controller excess-share updates to remaining headroom.
   - `setTrancheExcessShareBps` allows a target tranche value only if `newBps + sum(other excess shares) <= MAX_BPS`.
   - Current handler uses `arg0 % (MAX_BPS + 1)`, which is locally valid but still often reverts once other tranches already consume headroom.
   - Minimal fix: compute remaining headroom from `controller.tranches(...)` over the registered tranches excluding the selected tranche, then clamp `newBps` to `0..remaining`.

## Lower-priority tweaks

- Consider a small `hook_restore_limits_clamped(targetSeed)` secondary branch that sets selected tranche/main-vault deposit and withdraw limits back to useful fuzz ranges. This should be separate from deposit handlers so Hook closed/zero-limit states remain testable.
- `withdrawReserve` is already well clamped to `reserveVault.balanceOf(address(controller))` and uses governance. No obvious reserve-share improvement needed.
- Authorization prank choices are mostly correct: Hook uses management, controller BPS/reserve uses governance, controller settlement uses keeper, and tranche secondary setters rely on the handler contract being strategy management from setup.
