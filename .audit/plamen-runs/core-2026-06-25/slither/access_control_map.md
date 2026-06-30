# Access Control Map (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `modifiers.md`

# Modifiers

| File | Contract | Modifier | Line |
|---|---|---|---:|
| `src/TrancheController.sol` | `TrancheController` | `onlyTranche` | 86 |
| `src/periphery/Authorized.sol` | `Authorized` | `isAuthorized` | 28 |
| `src/periphery/Authorized.sol` | `Authorized` | `hasRole` | 34 |

## Source: `setter_list.md`

# Setter List

## Privileged Setters And Admin Functions

| Contract | Function | Parameter / State Changed | Access | Emits? | Notes |
|----------|----------|---------------------------|--------|--------|-------|
| `TrancheController` | `registerTranche(address,uint16,uint16)` | registers tranche; appends priority order; seeds target/excess params | `GOVERNANCE_ROLE` via `isAuthorized` | `TrancheRegistered` | governance superuser path applies (`src/TrancheController.sol:164-170`) |
| `TrancheController` | `registerTrancheAt(address,uint16,uint16,uint256)` | registers tranche at custom priority index | `GOVERNANCE_ROLE` via `isAuthorized` | `TrancheRegistered` | insertion changes downstream loss/profit ordering (`src/TrancheController.sol:181-207`) |
| `TrancheController` | `setReserveVault(address)` | rotates `reserveVault` | `GOVERNANCE_ROLE` via `isAuthorized` | `ReserveVaultSet` | enforces same-asset and empty old reserve (`src/TrancheController.sol:220-229`) |
| `TrancheController` | `setTrancheTargetBps(address,uint16)` | accrues then rewrites `targetRatePerSecondWad` | `GOVERNANCE_ROLE` via `isAuthorized` | `TrancheTargetRateSet` | monetary parameter setter (`src/TrancheController.sol:234-242`) |
| `TrancheController` | `setTrancheExcessShareBps(address,uint16)` | rewrites `excessShareBps` | `GOVERNANCE_ROLE` via `isAuthorized` | `TrancheExcessShareSet` | monetary parameter setter (`src/TrancheController.sol:245-253`) |
| `TrancheController` | `unfreeze(address)` | clears tranche `frozen`, resets `lastAccrual` | `MANAGEMENT_ROLE` via `isAuthorized` | `TrancheFrozenSet(false)` | management can resume accrual without profit event (`src/TrancheController.sol:256-264`) |
| `TrancheController` | `withdrawReserve(uint256,address)` | transfers reserve-vault shares out of controller | `GOVERNANCE_ROLE` via `isAuthorized` | `ReserveSwept` | share sweep, not asset redeem (`src/TrancheController.sol:284-289`) |
| `TrancheController` | `settle()` | accrual, pending excess allocation, reserve draw, baseline/pending loss writes, freeze writes | `KEEPER_ROLE` via `isAuthorized` | `Settled`, `TrancheFrozenSet(true)`, `TrancheLoss` | high-impact state transition (`src/TrancheController.sol:482-563`) |
| `TrancheStrategy` | `setHook(address)` | rewrites `hook` | immutable `GOVERNANCE` address only | `SetHook` | bypasses `Authorizer`; separate authority plane (`src/TrancheStrategy.sol:77-83`) |
| `LockedTrancheStrategy` | `setCooldownDuration(uint256)` | rewrites `cooldownDuration` | inherited `onlyManagement` | `CooldownDurationUpdated` | temporal parameter (`src/LockedTrancheStrategy.sol:107-112`) |
| `LockedTrancheStrategy` | `setWithdrawalWindow(uint256)` | rewrites `withdrawalWindow` | inherited `onlyManagement` | `WithdrawalWindowUpdated` | temporal parameter (`src/LockedTrancheStrategy.sol:114-119`) |
| `Hook` | `setDepositLimit(address,uint256)` | rewrites `depositLimits[target]` | `MANAGEMENT_ROLE` via `isAuthorized` | `DepositLimitSet` | applies to tranches and `address(VAULT)` (`src/Hook.sol:118-123`) |
| `Hook` | `setRateLimitWindow(uint256)` | rewrites `rateLimitWindow` | `MANAGEMENT_ROLE` via `isAuthorized` | `RateLimitWindowSet` | global timing basis for all buckets (`src/Hook.sol:125-130`) |
| `Hook` | `setDepositRateLimit(address,uint128)` | rewrites `depositRateLimit[target].rateLimit` | `MANAGEMENT_ROLE` via `isAuthorized` | `DepositRateLimitSet` | caller-keyed rate bucket (`src/Hook.sol:134-139`) |
| `Hook` | `setWithdrawRateLimit(address,uint128)` | rewrites `withdrawRateLimit[target].rateLimit` | `MANAGEMENT_ROLE` via `isAuthorized` | `WithdrawRateLimitSet` | caller-keyed rate bucket (`src/Hook.sol:143-148`) |
| `Hook` | `setOpen(bool)` | rewrites `open` | `MANAGEMENT_ROLE` via `isAuthorized` | `OpenSet` | direct main-vault deposit gate (`src/Hook.sol:156-160`) |
| `Hook` | `setAllowed(address,bool)` | rewrites `allowed[allowee]` | `MANAGEMENT_ROLE` via `isAuthorized` | `AllowedSet` | main-vault direct-deposit allowlist (`src/Hook.sol:163-166`) |
| `TrancheFactory` | `setAddresses(address,address,address)` | rewrites future deployment `management`, `performanceFeeRecipient`, `keeper` | factory-local `management` | **NO local event** | `MISSING_EVENT`; only affects future deployments (`src/TrancheFactory.sol:89-95`) |
| `Authorizer` | `grantRole(bytes32,address)` | grants roles; special two-step finalization for governance/default admin | strict role-admin via OZ access control | inherited `RoleGranted` | central authority mutation, event inherited from OZ not locally declared (`src/periphery/Authorizer.sol:93-127`) |
| `Authorizer` | `setRoleAdmin(bytes32,bytes32)` | rewires admin role for non-core roles | strict `DEFAULT_ADMIN_ROLE` | **NO local event** | `MISSING_EVENT`; changes authority topology (`src/periphery/Authorizer.sol:129-138`) |
| `EmergencyAdmin` | `pauseVault(address)` | pauses arbitrary named target | `EMERGENCY_ROLE` via `isAuthorized` | external-only / no local event | side effect lands on external vault/strategy (`src/periphery/EmergencyAdmin.sol:34-36`) |
| `EmergencyAdmin` | `shutdownVault(address)` | shuts down arbitrary vault | `MANAGEMENT_ROLE` via `isAuthorized` | external-only / no local event | irreversible external effect (`src/periphery/EmergencyAdmin.sol:40-42`) |
| `EmergencyAdmin` | `shutdownStrategy(address)` | shuts down arbitrary strategy | `MANAGEMENT_ROLE` via `isAuthorized` | external-only / no local event | irreversible external effect (`src/periphery/EmergencyAdmin.sol:45-47`) |
| `EmergencyAdmin` | `emergencyWithdraw(address,uint256)` | forces external strategy withdrawal | `EMERGENCY_ROLE` via `isAuthorized` | external-only / no local event | assumes target strategy honors call (`src/periphery/EmergencyAdmin.sol:51-53`) |
| `EmergencyAdmin` | `zeroMaxDebtForStrategy(address,address)` | sets external vault strategy max debt to zero | `EMERGENCY_ROLE` via `isAuthorized` | external-only / no local event | assumes external vault roles (`src/periphery/EmergencyAdmin.sol:57-59`) |

## Permissionless State-Modifiers

| Contract | Function | State Changed | Emits? | Notes |
|----------|----------|---------------|--------|-------|
| `TrancheFactory` | `newTrancheStrategy(address,string,address,address)` | deploys new tranche and marks `isDeployedTranche[tranche]=true` | `NewTrancheStrategy` | permissionless non-canonical deployment path (`src/TrancheFactory.sol:50-61`) |
| `TrancheFactory` | `newLockedTrancheStrategy(address,string,address,address,uint256,uint256)` | deploys new locked tranche and marks `isDeployedLockedTranche[tranche]=true` | `NewLockedTrancheStrategy` | permissionless non-canonical deployment path (`src/TrancheFactory.sol:64-86`) |
| `TrancheController` | `fundReserve(uint256)` | transfers underlying in and mints reserve-vault shares to controller | `ReserveFunded` | permissionless capital injection into loss buffer (`src/TrancheController.sol:271-277`) |
| `LockedTrancheStrategy` | `startCooldown(uint256)` | overwrites `cooldowns[msg.sender]` | `CooldownStarted` | share-timed state gate (`src/LockedTrancheStrategy.sol:156-170`) |
| `LockedTrancheStrategy` | `cancelCooldown()` | deletes `cooldowns[msg.sender]` | `CooldownCancelled` | clears cooldown state (`src/LockedTrancheStrategy.sol:173-177`) |
| `TrancheStrategy` / `LockedTrancheStrategy` | inherited deposit/mint/withdraw/redeem/report | mutate inherited share state plus controller baselines/hook buckets | inherited / UNVERIFIED locally | local effects occur via overrides in `src/TrancheStrategy.sol:89-123` and `src/LockedTrancheStrategy.sol:196-232` |

## Constraint Variables

| Variable | Writers | Notes |
|----------|---------|-------|
| `targetRatePerSecondWad` | `registerTranche*`, `setTrancheTargetBps` | annual target converted to per-second WAD |
| `excessShareBps` | `registerTranche*`, `setTrancheExcessShareBps` | profit-share allocation |
| `baselineAssets` | `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `settle`, `_accrue` | core NAV ledger |
| `pendingExcess` | `settle`, `realizeExcess` | report-gated profit bucket |
| `frozen` | `settle`, `unfreeze` | target accrual gate |
| `reserveVault` | `setReserveVault` | optional settlement backstop |
| `reserveDepositInProgress` | `_drawReserveToMain` | temporary hook bypass flag |
| `depositLimits` | `setDepositLimit` | aggregate deposit ceilings |
| `depositRateLimit` | `setDepositRateLimit`, `post_deposit` | per-window deposit throttle |
| `withdrawRateLimit` | `setWithdrawRateLimit`, `post_withdraw` | per-window withdraw throttle |
| `rateLimitWindow` | `setRateLimitWindow` | bucket reset window |
| `open` / `allowed` | `setOpen`, `setAllowed` | direct main-vault deposit gating |
| `cooldownDuration` / `withdrawalWindow` | locked-tranche setters | user exit timing |
| `cooldowns[user]` | `startCooldown`, `cancelCooldown`, `_postWithdrawHook` | user cooldown bucket |
| `management` / `performanceFeeRecipient` / `keeper` | `TrancheFactory.setAddresses` | future deployment config only |

## Setter×Emit Cross-Reference

| Contract | Function | Local Event Coverage | Status |
|----------|----------|----------------------|--------|
| `TrancheController.registerTranche` | `TrancheRegistered` | explicit | covered |
| `TrancheController.registerTrancheAt` | `TrancheRegistered` | explicit | covered |
| `TrancheController.setReserveVault` | `ReserveVaultSet` | explicit | covered |
| `TrancheController.setTrancheTargetBps` | `TrancheTargetRateSet` | explicit | covered |
| `TrancheController.setTrancheExcessShareBps` | `TrancheExcessShareSet` | explicit | covered |
| `TrancheController.unfreeze` | `TrancheFrozenSet(false)` | explicit | covered |
| `TrancheController.withdrawReserve` | `ReserveSwept` | explicit | covered |
| `TrancheController.settle` | `Settled`, `TrancheFrozenSet(true)`, `TrancheLoss` | explicit | covered |
| `TrancheStrategy.setHook` | `SetHook` | explicit | covered |
| `LockedTrancheStrategy.setCooldownDuration` | `CooldownDurationUpdated` | explicit | covered |
| `LockedTrancheStrategy.setWithdrawalWindow` | `WithdrawalWindowUpdated` | explicit | covered |
| `Hook.setDepositLimit` | `DepositLimitSet` | explicit | covered |
| `Hook.setRateLimitWindow` | `RateLimitWindowSet` | explicit | covered |
| `Hook.setDepositRateLimit` | `DepositRateLimitSet` | explicit | covered |
| `Hook.setWithdrawRateLimit` | `WithdrawRateLimitSet` | explicit | covered |
| `Hook.setOpen` | `OpenSet` | explicit | covered |
| `Hook.setAllowed` | `AllowedSet` | explicit | covered |
| `TrancheFactory.setAddresses` | none | local silent setter | `MISSING_EVENT` |
| `Authorizer.grantRole` | inherited `RoleGranted` | non-local inherited coverage | covered, but not by a local event definition |
| `Authorizer.setRoleAdmin` | none | local silent setter | `MISSING_EVENT` |
| `EmergencyAdmin.pauseVault` | none local | external-only side effect | silent locally |
| `EmergencyAdmin.shutdownVault` | none local | external-only side effect | silent locally |
| `EmergencyAdmin.shutdownStrategy` | none local | external-only side effect | silent locally |
| `EmergencyAdmin.emergencyWithdraw` | none local | external-only side effect | silent locally |
| `EmergencyAdmin.zeroMaxDebtForStrategy` | none local | external-only side effect | silent locally |

## Silent Setter Summary

- `TrancheFactory.setAddresses` is a true local silent setter affecting future deployment configuration.
- `Authorizer.setRoleAdmin` is a true local silent authority-topology setter.
- `EmergencyAdmin` methods are locally silent but their side effects land on external targets; event visibility depends on the external Yearn contracts.
