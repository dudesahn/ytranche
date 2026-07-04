# Novel properties / findings review

Scope inspected: `test/fizz/Properties.sol`, `Snapshots.sol`, `Base.sol`, `test/fizz/handlers/*.sol`, selected `fizz_data` summaries/logs, and core contracts under `src/`.

## Executive summary

The current Fizz suite has handlers but essentially no state properties:

- `Properties.sol` contains no public/global properties and no internal post-call properties.
- `Snapshots.sol` only records `actor.balance`, which is not meaningful for this ERC20/vault system.
- Most handler entrypoints swallow reverts and only increment a few ghosts, so the suite mostly checks "no unexpected assertion" rather than controller, hook, cooldown, or accounting invariants.

I found one credible edge that the current Fizz harness would almost certainly miss because all action amounts are clamped far below the problematic range. The rest are test-hardening properties that look valuable but did not become standalone suspected protocol findings in this pass.

## Suspected finding: locked cooldown share amount is truncated to uint128

Status: credible edge / likely low severity unless protocol expects balances above `type(uint128).max`.

Relevant code:

- `src/LockedTrancheStrategy.sol:68-72` stores `UserCooldown.shares` as `uint128`.
- `src/LockedTrancheStrategy.sol:156-169` accepts `_shares` as `uint256`, checks only `_shares <= balance`, then stores `shares: uint128(_shares)`.
- `src/LockedTrancheStrategy.sol:130-145` uses the stored `cooldown.shares` to compute withdraw availability.
- `src/LockedTrancheStrategy.sol:232-235` uses the stored `cooldown.shares` to decide how many shares remain transferable.

Why Fizz misses it:

- `test/fizz/Base.sol:21-22` caps handler action amounts at `1_000_000e18`.
- `test/fizz/handlers/LockedTrancheStrategyHandler.sol:20-32` uses that cap for deposit/mint.
- `test/fizz/handlers/LockedTrancheStrategyHandler.sol:53-58` clamps cooldown shares to the actor balance, but the reachable balances are far below `type(uint128).max`.

Impact sketch:

If a locked-tranche holder has more than `type(uint128).max` shares and calls `startCooldown(_shares)` with a larger value, the event reports the full `_shares` but the stored cooldown bucket is truncated. That means:

- `getCooldownStatus(user)` returns a smaller share amount than requested.
- `availableWithdrawLimit(user)` can understate the matured bucket.
- `_preTransferHook` treats only the truncated amount as locked, so the user may transfer shares that they intended, and the event implied, were cooled.

This is not a demonstrated third-party theft path. It is more likely a large-balance correctness / self-protection bug. Still, the contract accepts `uint256` share amounts and TokenizedStrategy balances are `uint256`, so either the cooldown storage should reject values above `type(uint128).max` or store shares as `uint256`.

Suggested Fizz property:

- Add an unclamped or deliberately high-magnitude cooldown path for locked tranches.
- After successful `startCooldown(shares)`, assert `getCooldownStatus(actor).shares == shares`.
- If keeping `uint128` storage is intended, assert the function reverts for `shares > type(uint128).max` instead.

## High-value hardening properties, not standalone findings

### 1. Controller accounting conservation across settlement/report

Current gap:

- `controller.settle()` is reachable (`TrancheControllerHandler.sol:36-40`) and tranche reports are reachable (`Base.sol:156-167`), but no property checks the post-state.
- The Fizz handlers do not expose risky-strategy PnL, so settlement mostly sees deposits/reserve/accounting drift rather than profitable/lossy vault states.

Suggested properties:

- `totalClaims()` equals the sum over registered tranches of `liveAssets(tranche) + pendingExcess(tranche)`, within rounding tolerance.
- `trancheCoverage(tranche)` is senior-first: covered claims for lower-priority tranches cannot be positive while any higher-priority claim is under-covered.
- After `settle()` with loss, reserve decreases before tranche baselines/pending excess decrease.
- After `settle()` with profit, `pendingExcess` changes according to `excessShareBps`, and repeated `settle()` without new PnL does not redistribute the same surplus.

Credible issue exposure:

These would catch waterfall-order regressions, pending-excess double counting, and reserve/tranche loss ordering bugs. I did not find a new current violation from static review.

### 2. Pending excess should not be silently claimable by an empty tranche unless intended

Current gap:

- `settle()` assigns positive `pendingExcess` based only on `excessShareBps` (`TrancheController.sol:510-528`), not tranche supply.
- `realizeExcess()` later moves all pending excess into that tranche baseline (`TrancheController.sol:460-469`).
- Fizz currently has no PnL injection, no property around zero supply, and no economic postcondition after report.

Suggested property:

- If `totalSupply(tranche) == 0`, either `pendingExcess(tranche) == 0` after settlement, or the suite should explicitly document and assert the chosen behavior.
- If a zero-supply tranche has pending excess, assert the first subsequent depositor's exchange rate behavior is intended after report.

Credible issue exposure:

This can expose first-depositor windfalls from stranded pending excess. I am not classifying it as a novel confirmed bug here because the repository's deterministic tests appear to intentionally document this behavior; still, the Fizz suite would not catch a regression or force the design decision to remain explicit.

### 3. Cooldown state machine invariants

Current gap:

- The handler starts, cancels, transfers, and redeems locked shares, but no invariant asserts the cooldown record matches expected lock semantics.
- `_ensureMatureCooldown` can auto-start and warp to maturity before redeem/withdraw, which helps reach exits but hides pre-maturity and expired-window states (`LockedTrancheStrategyHandler.sol:179-195`).

Suggested properties:

- While `cooldownDuration > 0`, `cooldown.shares > 0`, and `block.timestamp <= windowEnd`, a user cannot transfer more than `balance - cooldown.shares`.
- After partial redeem/withdraw, cooled shares decrease by burned shares and never underflow/truncate.
- After full redeem or cancel, `getCooldownStatus(user).shares == 0`.
- Expired cooldowns should block withdrawal but no longer block transfer, matching the intended behavior in `LockedTrancheStrategy.sol:228-235`.

Credible issue exposure:

Useful for catching transfer-lock bypasses, stale record mishandling, and the `uint128` truncation issue above.

### 4. Hook cap and bucket invariants

Current gap:

- Hook limit setters are fuzzed, and deposits/withdrawals consume buckets, but no property compares public caps to storage behavior.
- Handler config intentionally limits targets to the three tranches plus main vault (`Base.sol:119-125`), which is good, but it means arbitrary-target configuration behavior is not explored.

Suggested properties:

- `depositCap(tranche) <= depositLimitAvailable(tranche)` and `depositCap(tranche) <= depositLimitAvailable(mainVault)` by observing `maxDeposit` before and after deposits.
- Filling one tranche's deposit or withdraw bucket must not reduce another tranche's bucket.
- Lowering a rate limit below already-used amount should floor available headroom at zero until the window rolls.
- Main-vault withdraw rate limit should constrain tranche `maxWithdraw` because `withdrawCap` includes `CONTROLLER.vaultMaxWithdraw()`.

Credible issue exposure:

These are mostly regression guards around policy enforcement. I did not find a new policy bypass from the current code.

### 5. Reserve-vault and direct-main-vault flows

Current gap:

- Fizz can fund and withdraw reserve shares, but does not simulate reserve NAV gains/losses or risky-strategy PnL.
- It also does not expose direct main-vault deposits/withdrawals, even though Hook is wired as the main-vault hook.

Suggested properties:

- Reserve funding changes `reserveAssets()` but not tranche `liveAssets()`.
- Drawing reserve during settlement must clear `reserveDepositInProgress` afterward.
- Reserve draw should bypass Hook main-vault ingress caps only during the internal reserve deposit path.
- Direct main-vault deposits to non-controller receivers should not change controller claims.

Credible issue exposure:

These would catch reserve draw flag leaks, reserve/main-vault hook interaction bugs, and accidental controller NAV pollution. No current confirmed issue found.

## Practical additions to the Fizz suite

Highest priority additions:

1. Add meaningful snapshots: actor asset balances, tranche share balances, tranche total supply/assets, controller `vaultAssets`, `reserveAssets`, `totalClaims`, per-tranche `pendingExcess`, per-tranche `liveAssets`, cooldown records, and key hook bucket/cap state.
2. Add PnL handlers: bounded positive/negative risky-strategy PnL, process report, reserve NAV mark up/down, and direct main-vault deposit paths.
3. Add public global invariants for conservation and coverage, and call targeted postconditions from handlers after cooldown, settle, report, deposit, withdraw, and limit updates.
4. Add one high-magnitude path outside `MAX_ACTION_AMOUNT` specifically for numeric boundary checks, especially `startCooldown(type(uint128).max + k)`.

Bottom line: the current Fizz suite is structurally ready for stateful coverage but has almost no oracle. The most concrete novel edge I found is the `uint128` cooldown-share truncation; the rest are high-value properties that would make existing waterfall, hook, and reserve behaviors continuously checked rather than only covered by deterministic unit tests.
