# Access Control Map (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `setter_list.md`

# Setter/Admin Function List

Source-only extraction from in-scope `src/` files. Inherited Yearn/OpenZeppelin setters/events are noted where locally called but not exhaustively enumerated.

## Setter/Admin Functions

| Function | Contract | Permission | State / External Effect | Event |
|---|---|---|---|---|
| `registerTranche(address,uint16,uint16)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Registers tranche at most-junior priority, initializes tranche state, shifts no existing entries | `TrancheRegistered` |
| `registerTrancheAt(address,uint16,uint16,uint256)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Registers tranche at explicit priority and shifts lower-priority entries | `TrancheRegistered` |
| `setReserveVault(address)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Changes optional reserve ERC4626 after asset check and old reserve-empty check | `ReserveVaultSet` |
| `setTrancheTargetBps(address,uint16)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Accrues old rate and updates `targetRatePerSecondWad` | `TrancheTargetRateSet` |
| `setTrancheExcessShareBps(address,uint16)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Updates tranche excess-share BPS subject to total cap | `TrancheExcessShareSet` |
| `unfreeze(address)` | `TrancheController` | `MANAGEMENT_ROLE` via `isAuthorized` | Clears frozen flag and resets accrual checkpoint | `TrancheFrozenSet(false)` |
| `withdrawReserve(uint256,address)` | `TrancheController` | `GOVERNANCE_ROLE` via `isAuthorized` | Transfers reserve vault shares out for migration/sweep | `ReserveSwept` |
| `settle()` | `TrancheController` | `KEEPER_ROLE` via `isAuthorized` | Accrues claims, applies profit/loss waterfall, draws reserve, freezes loss-hit tranches | `Settled`; `TrancheFrozenSet(true)`/`TrancheLoss` on loss |
| `setHook(address)` | `TrancheStrategy` | `msg.sender == GOVERNANCE` | Rotates hook contract for a tranche strategy | `SetHook` |
| `setCooldownDuration(uint256)` | `LockedTrancheStrategy` | inherited `onlyManagement` | Updates cooldown duration, max 30 days | `CooldownDurationUpdated` |
| `setWithdrawalWindow(uint256)` | `LockedTrancheStrategy` | inherited `onlyManagement` | Updates withdrawal window, min 1 day | `WithdrawalWindowUpdated` |
| `setDepositLimit(address,uint256)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Updates aggregate deposit ceiling for target | `DepositLimitSet` |
| `setRateLimitWindow(uint256)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Updates shared rolling-window length | `RateLimitWindowSet` |
| `setDepositRateLimit(address,uint128)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Updates per-target deposit bucket rate limit | `DepositRateLimitSet` |
| `setWithdrawRateLimit(address,uint128)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Updates per-target withdrawal bucket rate limit | `WithdrawRateLimitSet` |
| `setOpen(bool)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Opens/re-gates direct main-vault deposits | `OpenSet` |
| `setAllowed(address,bool)` | `Hook` | `MANAGEMENT_ROLE` via `isAuthorized` | Updates direct main-vault allow-list | `AllowedSet` |
| `setAddresses(address,address,address)` | `TrancheFactory` | current `management` only | Updates future deployment `management`, `performanceFeeRecipient`, and `keeper` | none |
| `grantRole(bytes32,address)` | `Authorizer` | OZ AccessControl role admin rules | Grants regular roles; finalizes governance/default-admin handoff for core roles | OZ `RoleGranted`; revokes old core holder via OZ `RoleRevoked` |
| `setRoleAdmin(bytes32,bytes32)` | `Authorizer` | current `DEFAULT_ADMIN_ROLE` only | Changes admin role for non-core roles | OZ `RoleAdminChanged` |
| `pauseVault(address)` | `EmergencyAdmin` | `EMERGENCY_ROLE` via `isAuthorized` | Calls `setPaused(true)` on vault/strategy target | target-defined event, not local |
| `shutdownVault(address)` | `EmergencyAdmin` | `MANAGEMENT_ROLE` via `isAuthorized` | Calls Yearn `shutdown_vault()` | target-defined event, not local |
| `shutdownStrategy(address)` | `EmergencyAdmin` | `MANAGEMENT_ROLE` via `isAuthorized` | Calls strategy `shutdownStrategy()` | target-defined event, not local |
| `emergencyWithdraw(address,uint256)` | `EmergencyAdmin` | `EMERGENCY_ROLE` via `isAuthorized` | Calls strategy `emergencyWithdraw(amount)` | target-defined event, not local |
| `zeroMaxDebtForStrategy(address,address)` | `EmergencyAdmin` | `EMERGENCY_ROLE` via `isAuthorized` | Calls Yearn vault `update_max_debt_for_strategy(strategy,0)` | target-defined event, not local |
| `settleAndReport()` | `Keeper` | `KEEPER_ROLE` via `isAuthorized` | Calls controller `settle`, then each tranche `report` | `SettledAndReported` locally plus downstream events |

## Permissionless State-Modifiers

| Function | Contract | State / External Effect | Event | Notes |
|---|---|---|---|---|
| `fundReserve(uint256)` | `TrancheController` | Pulls caller ASSET, approves reserve vault, deposits into reserve ERC4626 | `ReserveFunded` | Anyone may alter reserve size and first-loss capacity by funding reserve. |
| `depositFromTranche(uint256)` | `TrancheController` | Accrues and increases caller tranche baseline, transfers ASSET from tranche, deposits into Yearn vault | none locally | Permissionless only for registered tranche contracts via `onlyTranche`; downstream Yearn events expected. |
| `withdrawFromTranche(uint256)` | `TrancheController` | Accrues and decreases caller tranche baseline, redeems Yearn shares, transfers received ASSET to tranche | none locally | Permissionless only for registered tranche contracts via `onlyTranche`; silent local accounting path. |
| `realizeExcess()` | `TrancheController` | Moves caller tranche `pendingExcess` into baseline | `ExcessRealized` when nonzero | Permissionless only for registered tranche contracts via `onlyTranche`; zero path emits nothing. |
| `post_deposit(address,address,uint256,uint256)` | `Hook` | Consumes `depositRateLimit[msg.sender]` unless reserve-deposit bypass applies | none | Public hook surface intentionally keyed by caller; bucket state changes are silent. |
| `post_withdraw(address,address,address,uint256,uint256)` | `Hook` | Consumes `withdrawRateLimit[msg.sender]` | none | Public hook surface intentionally keyed by caller; bucket state changes are silent. |
| `startCooldown(uint256)` | `LockedTrancheStrategy` | Sets/overwrites caller cooldown bucket | `CooldownStarted` | [ELEVATE:SINGLE_ENTRY] one pending cooldown record per user. |
| `cancelCooldown()` | `LockedTrancheStrategy` | Deletes caller cooldown bucket | `CooldownCancelled` | User-controlled lifecycle state. |
| `newTrancheStrategy(address,string,address,address)` | `TrancheFactory` | Deploys/configures new tranche and records mapping | `NewTrancheStrategy` | Permissionless factory deployment; uses factory-stored roles. |
| `newLockedTrancheStrategy(address,string,address,address,uint256,uint256)` | `TrancheFactory` | Deploys/configures new locked tranche and records mapping | `NewLockedTrancheStrategy` | Permissionless factory deployment; uses factory-stored roles. |

## Setter x Emit Cross-Reference

| Setter Function | Contract | Emits Event? | Event Name | Missing? |
|---|---|---:|---|---|
| `registerTranche` / `registerTrancheAt` | `TrancheController` | YES | `TrancheRegistered` | No |
| `setReserveVault` | `TrancheController` | YES | `ReserveVaultSet` | No |
| `setTrancheTargetBps` | `TrancheController` | YES | `TrancheTargetRateSet` | No |
| `setTrancheExcessShareBps` | `TrancheController` | YES | `TrancheExcessShareSet` | No |
| `unfreeze` | `TrancheController` | YES | `TrancheFrozenSet` | No |
| `withdrawReserve` | `TrancheController` | YES | `ReserveSwept` | No |
| `settle` | `TrancheController` | YES | `Settled`; conditional `TrancheFrozenSet`, `TrancheLoss` | Partial: profitable auto-unfreeze inside `settle` does not emit `TrancheFrozenSet(false)`. |
| `setHook` | `TrancheStrategy` | YES | `SetHook` | No |
| `setCooldownDuration` | `LockedTrancheStrategy` | YES | `CooldownDurationUpdated` | No |
| `setWithdrawalWindow` | `LockedTrancheStrategy` | YES | `WithdrawalWindowUpdated` | No |
| `setDepositLimit` | `Hook` | YES | `DepositLimitSet` | No |
| `setRateLimitWindow` | `Hook` | YES | `RateLimitWindowSet` | No |
| `setDepositRateLimit` | `Hook` | YES | `DepositRateLimitSet` | No |
| `setWithdrawRateLimit` | `Hook` | YES | `WithdrawRateLimitSet` | No |
| `setOpen` | `Hook` | YES | `OpenSet` | No |
| `setAllowed` | `Hook` | YES | `AllowedSet` | No |
| `setAddresses` | `TrancheFactory` | NO | none | WARNING: SILENT SETTER; future deployment management/performance-fee/keeper changes lack local event. |
| `grantRole` | `Authorizer` | YES | inherited OZ `RoleGranted`/`RoleRevoked` | No local event, but inherited events expected. |
| `setRoleAdmin` | `Authorizer` | YES | inherited OZ `RoleAdminChanged` | No local event, but inherited event expected. |
| `pauseVault` | `EmergencyAdmin` | NO local | target-defined | WARNING: local emergency admin does not emit target/action event; monitoring must watch target events. |
| `shutdownVault` | `EmergencyAdmin` | NO local | target-defined | WARNING: local emergency admin does not emit target/action event; monitoring must watch target events. |
| `shutdownStrategy` | `EmergencyAdmin` | NO local | target-defined | WARNING: local emergency admin does not emit target/action event; monitoring must watch target events. |
| `emergencyWithdraw` | `EmergencyAdmin` | NO local | target-defined | WARNING: local emergency admin does not emit target/action event; monitoring must watch target events. |
| `zeroMaxDebtForStrategy` | `EmergencyAdmin` | NO local | target-defined | WARNING: local emergency admin does not emit target/action event; monitoring must watch target events. |

## Silent Setter / Event Notes

- WARNING: SILENT SETTER: `TrancheFactory.setAddresses` mutates role configuration used by future deployments but emits no local event.
- WARNING: PARTIAL EVENT COVERAGE: `TrancheController.settle` emits freeze/loss events on loss, but profitable auto-unfreeze changes `tranche.frozen = false` without `TrancheFrozenSet(false)`.
- WARNING: SILENT STATE MODIFIER: Hook `post_deposit` and `post_withdraw` consume rate-limit buckets without events; this may be acceptable for high-frequency hooks but limits monitoring of bucket exhaustion/rollover.
- WARNING: LOCAL EMERGENCY EVENT GAP: `EmergencyAdmin` forwards privileged actions to external Yearn targets without local events; target events may exist but production behavior is UNVERIFIED.
