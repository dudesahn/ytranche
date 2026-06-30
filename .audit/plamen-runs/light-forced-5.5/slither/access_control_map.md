# Access Control Map (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `setter_list.md`

# Setter/Admin and State-Modifier List - Recon Agent 3B

Scope: in-scope Solidity under `src/`, excluding tests and generated/dependency directories.

## Setter / Admin Functions
| Contract | Function | Access | State / Target Modified | Emits Event? | Event | Silent Setter? |
|---|---|---|---|---:|---|---:|
| `TrancheController` | `registerTranche` / `registerTrancheAt` | `isAuthorized(GOVERNANCE_ROLE)` | `tranches`, `tranchesByPriority`, target rate, excess share, priority | YES | `TrancheRegistered` | NO |
| `TrancheController` | `setReserveVault` | `isAuthorized(GOVERNANCE_ROLE)` | `reserveVault` | YES | `ReserveVaultSet` | NO |
| `TrancheController` | `setTrancheTargetBps` | `isAuthorized(GOVERNANCE_ROLE)` | accrues baseline, sets `targetRatePerSecondWad` | YES | `TrancheTargetRateSet` | NO |
| `TrancheController` | `setTrancheExcessShareBps` | `isAuthorized(GOVERNANCE_ROLE)` | `excessShareBps` | YES | `TrancheExcessShareSet` | NO |
| `TrancheController` | `unfreeze` | `isAuthorized(MANAGEMENT_ROLE)` | `frozen = false`, `lastAccrual = block.timestamp` | YES | `TrancheFrozenSet(false)` | NO |
| `TrancheController` | `withdrawReserve` | `isAuthorized(GOVERNANCE_ROLE)` | transfers reserve vault shares to receiver | YES | `ReserveSwept` | NO |
| `TrancheStrategy` | `setHook` | `msg.sender == GOVERNANCE` | `hook` | YES | `SetHook` | NO |
| `LockedTrancheStrategy` | `setCooldownDuration` | inherited `onlyManagement` | `cooldownDuration` | YES | `CooldownDurationUpdated` | NO |
| `LockedTrancheStrategy` | `setWithdrawalWindow` | inherited `onlyManagement` | `withdrawalWindow` | YES | `WithdrawalWindowUpdated` | NO |
| `Hook` | `setDepositLimit` | `isAuthorized(MANAGEMENT_ROLE)` | `depositLimits[target]` | YES | `DepositLimitSet` | NO |
| `Hook` | `setRateLimitWindow` | `isAuthorized(MANAGEMENT_ROLE)` | `rateLimitWindow` | YES | `RateLimitWindowSet` | NO |
| `Hook` | `setDepositRateLimit` | `isAuthorized(MANAGEMENT_ROLE)` | `depositRateLimit[target].rateLimit` | YES | `DepositRateLimitSet` | NO |
| `Hook` | `setWithdrawRateLimit` | `isAuthorized(MANAGEMENT_ROLE)` | `withdrawRateLimit[target].rateLimit` | YES | `WithdrawRateLimitSet` | NO |
| `Hook` | `setOpen` | `isAuthorized(MANAGEMENT_ROLE)` | `open` | YES | `OpenSet` | NO |
| `Hook` | `setAllowed` | `isAuthorized(MANAGEMENT_ROLE)` | `allowed[allowee]` | YES | `AllowedSet` | NO |
| `Authorizer` | `grantRole` | OpenZeppelin role-admin path | role membership; core handoff claim path | YES | inherited `RoleGranted` / `RoleRevoked` | NO |
| `Authorizer` | `setRoleAdmin` | strict `DEFAULT_ADMIN_ROLE` | non-core role admin role | YES | inherited `RoleAdminChanged` | NO |
| `Authorizer` | `renounceRole` | public but always reverts | none | N/A | N/A | NO |
| `TrancheFactory` | `setAddresses` | `msg.sender == management` | `management`, `performanceFeeRecipient`, `keeper` for future deployments | NO | none | YES - MISSING EVENT |
| `EmergencyAdmin` | `pauseVault` | `isAuthorized(EMERGENCY_ROLE)` | external vault/strategy pause state | External only | target-dependent | NO local event |
| `EmergencyAdmin` | `shutdownVault` | `isAuthorized(MANAGEMENT_ROLE)` | external Yearn vault shutdown | External only | target-dependent | NO local event |
| `EmergencyAdmin` | `shutdownStrategy` | `isAuthorized(MANAGEMENT_ROLE)` | external strategy shutdown | External only | target-dependent | NO local event |
| `EmergencyAdmin` | `emergencyWithdraw` | `isAuthorized(EMERGENCY_ROLE)` | external strategy idle/deployed funds | External only | target-dependent | NO local event |
| `EmergencyAdmin` | `zeroMaxDebtForStrategy` | `isAuthorized(EMERGENCY_ROLE)` | external vault strategy max debt | External only | target-dependent | NO local event |

## Permissionless State Modifiers
| Contract | Function | State / Asset Effect | Emits Event? | Event | Notes |
|---|---|---|---:|---|---|
| `TrancheFactory` | `newTrancheStrategy` | Deploys strategy, writes `isDeployedTranche[new] = true`, configures strategy admin fields. | YES | `NewTrancheStrategy` | Caller-supplied controller/hook/asset. |
| `TrancheFactory` | `newLockedTrancheStrategy` | Deploys locked strategy, writes `isDeployedLockedTranche[new] = true`, configures strategy admin fields. | YES | `NewLockedTrancheStrategy` | Caller-supplied controller/hook/asset/cooldown params. |
| `TrancheController` | `fundReserve` | Pulls asset from caller, deposits into reserve ERC4626 for controller. | YES | `ReserveFunded` | Requires configured reserve vault; external ERC4626 behavior. |
| `LockedTrancheStrategy` | `startCooldown` | Overwrites `cooldowns[msg.sender]`. | YES | `CooldownStarted` | One bucket per user; previous bucket replaced. |
| `LockedTrancheStrategy` | `cancelCooldown` | Deletes `cooldowns[msg.sender]`. | YES | `CooldownCancelled` | Requires active cooldown. |
| `Hook` | `post_deposit` | Mutates `depositRateLimit[msg.sender].used/windowStart`. | NO | none | Not a setter, but state-changing permissionless hook. |
| `Hook` | `post_withdraw` | Mutates `withdrawRateLimit[msg.sender].used/windowStart`. | NO | none | Not a setter, but state-changing permissionless hook. |

## Setter x Emit Cross-Reference
| Setter Function | Contract | Emits Event? | Event Name | Missing? |
|---|---|---:|---|---:|
| `registerTranche` / `registerTrancheAt` | `TrancheController` | YES | `TrancheRegistered` | NO |
| `setReserveVault` | `TrancheController` | YES | `ReserveVaultSet` | NO |
| `setTrancheTargetBps` | `TrancheController` | YES | `TrancheTargetRateSet` | NO |
| `setTrancheExcessShareBps` | `TrancheController` | YES | `TrancheExcessShareSet` | NO |
| `unfreeze` | `TrancheController` | YES | `TrancheFrozenSet` | NO |
| `withdrawReserve` | `TrancheController` | YES | `ReserveSwept` | NO |
| `setHook` | `TrancheStrategy` | YES | `SetHook` | NO |
| `setCooldownDuration` | `LockedTrancheStrategy` | YES | `CooldownDurationUpdated` | NO |
| `setWithdrawalWindow` | `LockedTrancheStrategy` | YES | `WithdrawalWindowUpdated` | NO |
| `setDepositLimit` | `Hook` | YES | `DepositLimitSet` | NO |
| `setRateLimitWindow` | `Hook` | YES | `RateLimitWindowSet` | NO |
| `setDepositRateLimit` | `Hook` | YES | `DepositRateLimitSet` | NO |
| `setWithdrawRateLimit` | `Hook` | YES | `WithdrawRateLimitSet` | NO |
| `setOpen` | `Hook` | YES | `OpenSet` | NO |
| `setAllowed` | `Hook` | YES | `AllowedSet` | NO |
| `grantRole` | `Authorizer` | YES | inherited `RoleGranted` / `RoleRevoked` | NO |
| `setRoleAdmin` | `Authorizer` | YES | inherited `RoleAdminChanged` | NO |
| `setAddresses` | `TrancheFactory` | NO | none | YES - SILENT SETTER |

## Event Blind-Spot Signals
- `TrancheFactory.setAddresses` is a user-facing/admin parameter setter with no local event. It changes management, fee recipient, and keeper used by future deployments.
- `EmergencyAdmin` pass-through actions emit no local events; monitoring must rely on target Yearn vault/strategy events.
- `Hook.post_deposit` and `Hook.post_withdraw` consume rate-limit buckets with no event; high-volume bucket state changes are intentionally silent but reduce observability.
- `TrancheController.settle` profit path clears `frozen` without `TrancheFrozenSet(false)`; manual `unfreeze` emits false, loss path emits true.
