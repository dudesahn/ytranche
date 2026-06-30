# Emit and State-Change List

Source-only extraction from in-scope `src/` files. Test files, mocks, build output, cache, and libraries outside `src/` were excluded except imported dependency semantics noted indirectly.

## Event Definitions and Emits

| Contract | Event | Definition | Emit Sites |
|---|---|---|---|
| `TrancheController` | `ReserveVaultSet(address)` | `src/TrancheController.sol:42` | `setReserveVault` at `src/TrancheController.sol:229` |
| `TrancheController` | `TrancheRegistered(address,uint256,uint256,uint16)` | `src/TrancheController.sol:43-45` | `_registerTrancheAt` at `src/TrancheController.sol:213` |
| `TrancheController` | `TrancheTargetRateSet(address,uint256)` | `src/TrancheController.sol:46` | `setTrancheTargetBps` at `src/TrancheController.sol:241` |
| `TrancheController` | `TrancheExcessShareSet(address,uint16)` | `src/TrancheController.sol:47` | `setTrancheExcessShareBps` at `src/TrancheController.sol:252` |
| `TrancheController` | `TrancheFrozenSet(address,bool)` | `src/TrancheController.sol:48` | `unfreeze` at `src/TrancheController.sol:263`; loss branch at `src/TrancheController.sol:556` |
| `TrancheController` | `TrancheLoss(address,uint256)` | `src/TrancheController.sol:49` | loss branch at `src/TrancheController.sol:557` |
| `TrancheController` | `ReserveFunded(address,uint256)` | `src/TrancheController.sol:50` | `fundReserve` at `src/TrancheController.sol:277` |
| `TrancheController` | `ReserveSwept(address,uint256)` | `src/TrancheController.sol:51` | `withdrawReserve` at `src/TrancheController.sol:288` |
| `TrancheController` | `Settled(int256)` | `src/TrancheController.sol:52` | `settle` at `src/TrancheController.sol:562` |
| `TrancheController` | `ExcessRealized(address,uint256)` | `src/TrancheController.sol:53` | `realizeExcess` at `src/TrancheController.sol:457` |
| `TrancheStrategy` | `SetHook(address)` | `src/TrancheStrategy.sol:37` | `setHook` at `src/TrancheStrategy.sol:82` |
| `LockedTrancheStrategy` | `CooldownDurationUpdated(uint256)` | `src/LockedTrancheStrategy.sol:37` | constructor at `src/LockedTrancheStrategy.sol:99`; setter at `src/LockedTrancheStrategy.sol:111` |
| `LockedTrancheStrategy` | `WithdrawalWindowUpdated(uint256)` | `src/LockedTrancheStrategy.sol:38` | constructor at `src/LockedTrancheStrategy.sol:100`; setter at `src/LockedTrancheStrategy.sol:118` |
| `LockedTrancheStrategy` | `CooldownStarted(address,uint256,uint256,uint256)` | `src/LockedTrancheStrategy.sol:39` | `startCooldown` at `src/LockedTrancheStrategy.sol:169` |
| `LockedTrancheStrategy` | `CooldownCancelled(address)` | `src/LockedTrancheStrategy.sol:40` | `cancelCooldown` at `src/LockedTrancheStrategy.sol:176` |
| `Hook` | `RateLimitWindowSet(uint256)` | `src/Hook.sol:35` | `setRateLimitWindow` at `src/Hook.sol:129` |
| `Hook` | `DepositLimitSet(address,uint256)` | `src/Hook.sol:36` | `setDepositLimit` at `src/Hook.sol:122` |
| `Hook` | `DepositRateLimitSet(address,uint128)` | `src/Hook.sol:37` | `setDepositRateLimit` at `src/Hook.sol:138` |
| `Hook` | `WithdrawRateLimitSet(address,uint128)` | `src/Hook.sol:38` | `setWithdrawRateLimit` at `src/Hook.sol:147` |
| `Hook` | `OpenSet(bool)` | `src/Hook.sol:40` | `setOpen` at `src/Hook.sol:159` |
| `Hook` | `AllowedSet(address,bool)` | `src/Hook.sol:41` | `setAllowed` at `src/Hook.sol:166` |
| `TrancheFactory` | `NewTrancheStrategy(address,address,address,address,address)` | `src/TrancheFactory.sol:10-12` | `newTrancheStrategy` at `src/TrancheFactory.sol:60` |
| `TrancheFactory` | `NewLockedTrancheStrategy(address,address,address,address,address,uint256,uint256)` | `src/TrancheFactory.sol:13-21` | `newLockedTrancheStrategy` at `src/TrancheFactory.sol:83-85` |
| `Keeper` | `SettledAndReported(address,uint256)` | `src/periphery/Keeper.sol:10` | `settleAndReport` at `src/periphery/Keeper.sol:28` |
| `Authorizer` | inherited OZ role events | OpenZeppelin `AccessControlEnumerable` | `grantRole`, `_grantTwoStepRole`, `_revokeRole`, `_setRoleAdmin` at `src/periphery/Authorizer.sol:91-138` |

## State-Changing Functions With Events

| Function | Contract | State Change / External Effect | Event Coverage |
|---|---|---|---|
| `registerTranche` / `registerTrancheAt` | `TrancheController` | Initializes tranche state and priority array | `TrancheRegistered` |
| `setReserveVault` | `TrancheController` | Updates reserve vault address | `ReserveVaultSet` |
| `setTrancheTargetBps` | `TrancheController` | Accrues old baseline and updates target rate | `TrancheTargetRateSet` |
| `setTrancheExcessShareBps` | `TrancheController` | Updates excess-share BPS | `TrancheExcessShareSet` |
| `unfreeze` | `TrancheController` | Clears frozen flag and checkpoint | `TrancheFrozenSet(false)` |
| `fundReserve` | `TrancheController` | Pulls ASSET, approves reserve vault, deposits | `ReserveFunded` |
| `withdrawReserve` | `TrancheController` | Transfers reserve shares out | `ReserveSwept` |
| `realizeExcess` | `TrancheController` | Moves pending excess into baseline | `ExcessRealized` when nonzero |
| `settle` | `TrancheController` | Applies accrual, PnL waterfall, reserve draw, freeze/loss state | `Settled`; loss emits freeze/loss |
| `setHook` | `TrancheStrategy` | Updates hook reference | `SetHook` |
| `setCooldownDuration` | `LockedTrancheStrategy` | Updates cooldown duration | `CooldownDurationUpdated` |
| `setWithdrawalWindow` | `LockedTrancheStrategy` | Updates withdrawal window | `WithdrawalWindowUpdated` |
| `startCooldown` | `LockedTrancheStrategy` | Writes caller cooldown record | `CooldownStarted` |
| `cancelCooldown` | `LockedTrancheStrategy` | Deletes caller cooldown record | `CooldownCancelled` |
| `setDepositLimit` | `Hook` | Updates aggregate deposit limit | `DepositLimitSet` |
| `setRateLimitWindow` | `Hook` | Updates rate-limit window | `RateLimitWindowSet` |
| `setDepositRateLimit` | `Hook` | Updates deposit bucket rate limit | `DepositRateLimitSet` |
| `setWithdrawRateLimit` | `Hook` | Updates withdraw bucket rate limit | `WithdrawRateLimitSet` |
| `setOpen` | `Hook` | Updates main-vault open flag | `OpenSet` |
| `setAllowed` | `Hook` | Updates main-vault allow-list | `AllowedSet` |
| `newTrancheStrategy` | `TrancheFactory` | Deploys/configures strategy and records deployment | `NewTrancheStrategy` |
| `newLockedTrancheStrategy` | `TrancheFactory` | Deploys/configures locked strategy and records deployment | `NewLockedTrancheStrategy` |
| `grantRole` | `Authorizer` | Grants roles and finalizes core handoffs | inherited OZ events |
| `setRoleAdmin` | `Authorizer` | Updates admin role for non-core roles | inherited OZ events |
| `settleAndReport` | `Keeper` | Settles and reports all tranches | `SettledAndReported` plus downstream controller/strategy events |

## State-Changing Functions Without Local Events

| Function | Contract | State Change / External Effect | Event Gap |
|---|---|---|---|
| `depositFromTranche` | `TrancheController` | Accrues/increases baseline, transfers ASSET, deposits to Yearn vault | No local event; relies on tranche/Yearn events. |
| `withdrawFromTranche` | `TrancheController` | Accrues/decreases baseline, redeems Yearn shares, transfers received ASSET | No local event for baseline debit or received amount. |
| `_drawReserveToMain` | `TrancheController` | Redeems reserve shares, toggles `reserveDepositInProgress`, deposits into Yearn vault | Internal only; no local event for reserve draw amount. |
| profit branch inside `settle` | `TrancheController` | Adds `pendingExcess`; auto-clears frozen flag | `Settled` emitted, but no per-tranche `pendingExcess` event and no `TrancheFrozenSet(false)` for auto-unfreeze. |
| `post_deposit` | `Hook` | Consumes caller deposit bucket unless reserve bypass applies | No bucket-consumption event. |
| `post_withdraw` | `Hook` | Consumes caller withdraw bucket | No bucket-consumption event. |
| `_postWithdrawHook` | `LockedTrancheStrategy` | Decrements/deletes cooled shares after withdrawal | No cooldown update event on partial/full consumption. |
| `setAddresses` | `TrancheFactory` | Updates future deployment management, performance fee recipient, keeper | WARNING: SILENT SETTER. |
| `pauseVault` | `EmergencyAdmin` | Calls external target `setPaused(true)` | No local event; target may emit. |
| `shutdownVault` | `EmergencyAdmin` | Calls external Yearn vault shutdown | No local event; target may emit. |
| `shutdownStrategy` | `EmergencyAdmin` | Calls external strategy shutdown | No local event; target may emit. |
| `emergencyWithdraw` | `EmergencyAdmin` | Calls external strategy emergency withdraw | No local event; target may emit. |
| `zeroMaxDebtForStrategy` | `EmergencyAdmin` | Calls external Yearn vault max-debt update | No local event; target may emit. |

## Event Correctness Follow-Up Notes

- `settle` emits one aggregate `Settled(pnl)`, but profit allocations to per-tranche `pendingExcess` are not individually emitted.
- `settle` emits `TrancheFrozenSet(true)` when loss freezes a tranche, but the profit path clears `frozen` without `TrancheFrozenSet(false)`.
- Hook bucket consumption changes user-visible capacity but emits no event; monitorability depends on view queries.
- `TrancheFactory.setAddresses` is the clearest silent setter in local code.
