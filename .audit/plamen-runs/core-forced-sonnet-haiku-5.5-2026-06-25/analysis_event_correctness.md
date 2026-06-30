# Event Correctness Breadth Analysis

Scope: production contracts listed in `.audit/plamen/scope.txt`. Excluded `lib/`, `out/`, `cache/`, and `src/test/` except for high-level coverage orientation from prior artifacts. Methodology followed: enumerate emits from `.scratchpad/emit_list.md`, compare emitted values to the actual state transition, and flag event streams that can mislead indexers/accounting watchers.

## Summary

Concrete findings: 5

The explicit emitted parameter values for straightforward setters and deployments generally match the assigned storage values:

- `TrancheRegistered` emits the inserted `_index`, calculated `ratePerSecondWad`, and `_excessShareBps` after the priority insertion.
- `ReserveVaultSet`, `TrancheTargetRateSet`, `TrancheExcessShareSet`, `SetHook`, cooldown duration/window setters, `Hook` limit/access setters, and factory deployment events emit values consistent with the new state.
- `TrancheLoss` emits `fromPending + fromBaseline`, matching the claim loss applied to the tranche.
- `ExcessRealized` emits the amount moved from `pendingExcess` to `baselineAssets`.

The issues below are event-state divergence cases: state changes occur in paths where existing events imply watchers can reconstruct state, but no corresponding event is emitted.

## Findings

### [EV-1] Profitable settlement clears frozen flags without emitting `TrancheFrozenSet(false)`

Location: `src/TrancheController.sol:497-515`, especially `src/TrancheController.sol:505-508`

In `settle()`, the profit branch auto-unfreezes any tranche frozen by a prior loss:

- `if (tranche.frozen) { tranche.frozen = false; }`

However, the contract only emits `TrancheFrozenSet(_tranche, false)` in the manual `unfreeze()` path at `src/TrancheController.sol:260-263`. The loss branch emits `TrancheFrozenSet(trancheAddress, true)` when a tranche is frozen at `src/TrancheController.sol:552-557`.

Impact:

Indexers and downstream accounting watchers that maintain tranche freeze state from `TrancheFrozenSet` events will remain stale after any profitable settlement that auto-unfreezes a tranche. This is directly misleading because the same state variable is evented on manual unfreeze and on loss freeze, but not on settlement auto-unfreeze. Frontends may continue displaying a tranche as frozen, and monitoring systems may believe target accrual is still paused even though `_liveAssetsView()` resumes accrual after the flag clears.

Recommended fix:

Emit `TrancheFrozenSet(trancheAddress, false)` inside the profit branch when `tranche.frozen` is cleared.

Severity: Low/Medium. No direct fund loss from the event alone, but it misreports a key accounting/lifecycle state used by integrators.

### [EV-2] Reserve draw during loss settlement has no event, while `Settled(pnl)` only reports pre-draw main-vault PnL

Location: `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`, `src/TrancheController.sol:562`

During a negative settlement, the controller computes `pnl` from main-vault NAV before reserve support:

- `pnl = int256(vaultAssets()) - int256(totalClaim)` at `src/TrancheController.sol:494-495`
- `fromReserve = min(loss, reserveAssets())` at `src/TrancheController.sol:523-525`
- `_drawReserveToMain(fromReserve)` redeems reserve shares and deposits actual received assets into the main vault at `src/TrancheController.sol:574-585`
- `Settled(pnl)` is emitted at the end with the original pre-reserve PnL at `src/TrancheController.sol:562`

The emitted `Settled(pnl)` is internally consistent with the code's PnL definition, but the reserve movement that changes system backing is silent. There is also no emitted value for the requested reserve draw, shares redeemed, actual underlying received, or amount deposited to the main vault.

Impact:

Off-chain accounting watchers cannot reconcile negative `Settled(pnl)` with the final tranche losses and reserve balance solely from protocol events. A settlement may emit a large negative PnL but smaller or zero `TrancheLoss` events because reserve support covered part or all of the loss. Without a reserve-draw event, observers may misclassify reserve-supported losses as unexplained vault/accounting drift or may fail to attribute reserve depletion.

Recommended fix:

Emit a reserve movement event from `_drawReserveToMain`, for example `ReserveDrawn(uint256 requestedAssets, uint256 sharesRedeemed, uint256 assetsReceived)`, and consider including the post-reserve residual loss in the settlement event or a separate event.

Severity: Low/Medium. The on-chain accounting still executes, but the settlement event stream is incomplete for reserve-backed loss accounting.

### [EV-3] Cooldown withdrawals mutate cooldown records without emitting an update/cancel event

Location: `src/LockedTrancheStrategy.sol:196-210`

`LockedTrancheStrategy` exposes lifecycle events for user cooldown records:

- `CooldownStarted(user, shares, cooldownEnd, windowEnd)` at `src/LockedTrancheStrategy.sol:169`
- `CooldownCancelled(user)` at `src/LockedTrancheStrategy.sol:176`

However, the normal withdrawal path also changes the same `cooldowns[_owner]` record in `_postWithdrawHook()`:

- full consumption deletes the record at `src/LockedTrancheStrategy.sol:206-207`
- partial consumption decrements `cooldown.shares` at `src/LockedTrancheStrategy.sol:208-210`

No event is emitted for either mutation.

Impact:

Indexers that track cooldown availability from `CooldownStarted` and `CooldownCancelled` events will overstate cooled shares after partial redemption and may continue showing an active cooldown after a full redemption deleted it. This affects withdrawal-window UX, cooldown accounting dashboards, and any downstream system estimating user exit capacity from events.

Recommended fix:

Emit an event on withdrawal-side cooldown consumption, such as `CooldownConsumed(address indexed user, uint256 sharesBurned, uint256 remainingShares)`. If remaining shares reach zero, either emit `CooldownCancelled(user)` or a more semantically precise `CooldownEnded(user)`.

Severity: Low/Medium. This does not bypass cooldown checks on-chain, but it can materially mislead withdrawal lifecycle tracking.

### [EV-4] Hook rolling bucket consumption is silent for both tranche and Yearn-vault flows

Location: `src/Hook.sol:222-259`, `src/Hook.sol:276-285`

The hook emits configuration changes for limits:

- `DepositRateLimitSet(target, newRateLimit)`
- `WithdrawRateLimitSet(target, newRateLimit)`
- `RateLimitWindowSet(newRateLimitWindow)`

But actual bucket state changes are silent. `post_deposit()` and `post_withdraw()` call `_consume()`, which can reset `windowStart`, reset `used`, and then write the new `used` value:

- deposit bucket consumption at `src/Hook.sol:243`
- withdraw bucket consumption at `src/Hook.sol:258`
- bucket mutation at `src/Hook.sol:277-285`

The bucket key is `msg.sender`, so the same hook surface meters direct main-vault activity, tranche deposits, and tranche withdrawals. Reserve deposits deliberately bypass the main-vault deposit bucket at `src/Hook.sol:235-240`.

Impact:

Rate-limit watchers cannot reconstruct the active bucket state from events. This is especially relevant because `depositCap()`, `withdrawCap()`, `available_deposit_limit()`, and `available_withdraw_limit()` all depend on current bucket headroom. Downstream systems may display stale available limits or fail to distinguish user/tranche consumption from reserve-bypass deposits.

Recommended fix:

Emit bucket-consumption events after `_consume()`, including direction, bucket target, assets consumed, resulting `used`, `rateLimit`, and `windowStart`. For the reserve bypass branch, consider a distinct `DepositRateLimitBypassed` or reserve-draw event per [EV-2] so watchers can intentionally ignore that flow.

Severity: Low. On-chain rate limits remain enforced, but event-derived monitoring of capacity is unreliable.

### [EV-5] Factory future-deployment authority/config changes are silent

Location: `src/TrancheFactory.sol:89-95`

`TrancheFactory.setAddresses()` updates three values used to configure future strategy deployments:

- `management`
- `performanceFeeRecipient`
- `keeper`

The deployment events emit the created tranche, asset, controller, hook, and governance, but they do not include the management, performance-fee recipient, keeper, or emergency admin that `_configureStrategy()` applies immediately after deployment at `src/TrancheFactory.sol:97-101`. More importantly, `setAddresses()` emits no event when those future deployment parameters change.

Impact:

Indexers and registry watchers cannot track factory configuration changes from protocol events. A future tranche can be deployed with different management/keeper/fee-recipient settings than observers expect from the last indexed deployment context. This is an authority/configuration event gap rather than an immediate accounting bug.

Recommended fix:

Emit an event from `setAddresses()`, for example `FactoryAddressesSet(address management, address performanceFeeRecipient, address keeper)`. Consider including the configured management, performance fee recipient, keeper, and emergency admin in deployment events if factory deployments are consumed as canonical registry records.

Severity: Low. The setter is management-gated, but the absence of events weakens deployment and authority-change monitoring.

## Residual Risk Notes

- `ReserveSwept(receiver, amount)` emits reserve-vault shares, not underlying assets. The source comment says shares are transferred, so I did not classify this as incorrect, but a clearer parameter name like `shares` would reduce ambiguity for reserve accounting.
- `Settled(int256 pnl)` is not a complete settlement accounting event. It reports main-vault PnL before reserve draw and tranche loss absorption. [EV-2] covers the concrete missing reserve movement; a richer settlement event could also include total claims, vault assets, reserve used, and residual loss.
- Controller deposit and withdrawal routing has no local event for baseline credit/debit or actual assets received from Yearn. Inherited ERC4626/TokenizedStrategy events likely cover user-facing deposits and withdrawals, but controller-level ledger deltas are not reconstructable from local events alone.
- OpenZeppelin `AccessControl` events cover `Authorizer` grants, revokes, and role-admin changes. I did not find a local emitted-value mismatch there.
