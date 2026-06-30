# Emit List

## Local Event Definitions And Emit Sites

| Contract | Event | Parameters | Emitting Function |
|----------|-------|------------|-------------------|
| `TrancheController` | `ReserveVaultSet` | `newReserveVault` | `setReserveVault` (`src/TrancheController.sol:220-229`) |
| `TrancheController` | `TrancheRegistered` | `tranche`, `priority`, `targetRatePerSecondWad`, `excessShareBps` | `_registerTrancheAt` via `registerTranche` / `registerTrancheAt` (`src/TrancheController.sol:188-207`) |
| `TrancheController` | `TrancheTargetRateSet` | `tranche`, `newRatePerSecondWad` | `setTrancheTargetBps` (`src/TrancheController.sol:234-242`) |
| `TrancheController` | `TrancheExcessShareSet` | `tranche`, `newExcessShareBps` | `setTrancheExcessShareBps` (`src/TrancheController.sol:245-253`) |
| `TrancheController` | `TrancheFrozenSet` | `tranche`, `frozen` | `unfreeze`, `settle` (`src/TrancheController.sol:256-264`, `src/TrancheController.sol:552-557`) |
| `TrancheController` | `TrancheLoss` | `tranche`, `amount` | `settle` (`src/TrancheController.sol:552-557`) |
| `TrancheController` | `ReserveFunded` | `funder`, `amount` | `fundReserve` (`src/TrancheController.sol:271-277`) |
| `TrancheController` | `ReserveSwept` | `receiver`, `amount` | `withdrawReserve` (`src/TrancheController.sol:284-289`) |
| `TrancheController` | `Settled` | `pnl` | `settle` (`src/TrancheController.sol:482-563`) |
| `TrancheController` | `ExcessRealized` | `tranche`, `amount` | `realizeExcess` (`src/TrancheController.sol:447-457`) |
| `TrancheStrategy` | `SetHook` | `hook` | `setHook` (`src/TrancheStrategy.sol:77-83`) |
| `LockedTrancheStrategy` | `CooldownDurationUpdated` | `newCooldownDuration` | constructor, `setCooldownDuration` (`src/LockedTrancheStrategy.sol:95-100`, `src/LockedTrancheStrategy.sol:107-112`) |
| `LockedTrancheStrategy` | `WithdrawalWindowUpdated` | `newWithdrawalWindow` | constructor, `setWithdrawalWindow` (`src/LockedTrancheStrategy.sol:97-100`, `src/LockedTrancheStrategy.sol:114-119`) |
| `LockedTrancheStrategy` | `CooldownStarted` | `user`, `shares`, `cooldownEnd`, `windowEnd` | `startCooldown` (`src/LockedTrancheStrategy.sol:156-170`) |
| `LockedTrancheStrategy` | `CooldownCancelled` | `user` | `cancelCooldown` (`src/LockedTrancheStrategy.sol:173-177`) |
| `Hook` | `RateLimitWindowSet` | `newRateLimitWindow` | `setRateLimitWindow` (`src/Hook.sol:125-130`) |
| `Hook` | `DepositLimitSet` | `target`, `newLimit` | `setDepositLimit` (`src/Hook.sol:118-123`) |
| `Hook` | `DepositRateLimitSet` | `target`, `newRateLimit` | `setDepositRateLimit` (`src/Hook.sol:134-139`) |
| `Hook` | `WithdrawRateLimitSet` | `target`, `newRateLimit` | `setWithdrawRateLimit` (`src/Hook.sol:143-148`) |
| `Hook` | `OpenSet` | `open` | `setOpen` (`src/Hook.sol:156-160`) |
| `Hook` | `AllowedSet` | `allowee`, `allowed` | `setAllowed` (`src/Hook.sol:163-166`) |
| `Keeper` | `SettledAndReported` | `caller`, `trancheCount` | `settleAndReport` (`src/periphery/Keeper.sol:19-28`) |
| `TrancheFactory` | `NewTrancheStrategy` | `tranche`, `asset`, `controller`, `hook`, `governance` | `newTrancheStrategy` (`src/TrancheFactory.sol:50-61`) |
| `TrancheFactory` | `NewLockedTrancheStrategy` | `tranche`, `asset`, `controller`, `hook`, `governance`, `cooldownDuration`, `withdrawalWindow` | `newLockedTrancheStrategy` (`src/TrancheFactory.sol:64-86`) |

## Inherited / External Event Caveats

| Surface | Event Visibility | Note |
|---------|------------------|------|
| `Authorizer.grantRole` | inherited OpenZeppelin `RoleGranted` | state change is observable, but the event is not locally declared in-scope |
| inherited tranche deposit/mint/withdraw/redeem/report | UNVERIFIED locally | local overrides participate in flows, but emit surfaces come from inherited TokenizedStrategy/BaseHooks code |
| `EmergencyAdmin` external actions | target-dependent | any event visibility comes from the external Yearn vault/strategy, not local contracts |

## State-Changing Functions Without Local Event Coverage

| Contract | Function | Why It Matters | Flag |
|----------|----------|----------------|------|
| `TrancheFactory` | `setAddresses` | future deployment keeper/management/fee-recipient changes are silent in local logs | `MISSING_EVENT` |
| `Authorizer` | `setRoleAdmin` | authority-topology rewiring is silent in local logs | `MISSING_EVENT` |
| `EmergencyAdmin` | `pauseVault` | emergency target selection is silent locally | local silent external side effect |
| `EmergencyAdmin` | `shutdownVault` | shutdown target selection is silent locally | local silent external side effect |
| `EmergencyAdmin` | `shutdownStrategy` | shutdown target selection is silent locally | local silent external side effect |
| `EmergencyAdmin` | `emergencyWithdraw` | forced withdrawal target/amount is silent locally | local silent external side effect |
| `EmergencyAdmin` | `zeroMaxDebtForStrategy` | debt-zero target pair is silent locally | local silent external side effect |

## Setter×Emit Cross-Reference

| Setter Function | Event Match | Result |
|-----------------|------------|--------|
| `registerTranche` / `registerTrancheAt` | `TrancheRegistered` | matched |
| `setReserveVault` | `ReserveVaultSet` | matched |
| `setTrancheTargetBps` | `TrancheTargetRateSet` | matched |
| `setTrancheExcessShareBps` | `TrancheExcessShareSet` | matched |
| `unfreeze` | `TrancheFrozenSet(false)` | matched |
| `withdrawReserve` | `ReserveSwept` | matched |
| `settle` | `Settled` plus conditional freeze/loss events | matched |
| `setHook` | `SetHook` | matched |
| `setCooldownDuration` | `CooldownDurationUpdated` | matched |
| `setWithdrawalWindow` | `WithdrawalWindowUpdated` | matched |
| `setDepositLimit` | `DepositLimitSet` | matched |
| `setRateLimitWindow` | `RateLimitWindowSet` | matched |
| `setDepositRateLimit` | `DepositRateLimitSet` | matched |
| `setWithdrawRateLimit` | `WithdrawRateLimitSet` | matched |
| `setOpen` | `OpenSet` | matched |
| `setAllowed` | `AllowedSet` | matched |
| `setAddresses` | none | silent setter |
| `grantRole` | inherited `RoleGranted` | covered, but by inherited event |
| `setRoleAdmin` | none | silent setter |
