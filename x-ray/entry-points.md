# Entry Point Map

> ytranche | 31 state-changing entry points | 6 permissionless | 19 role-gated | 6 admin-only

---

## Protocol Flow Paths

### Setup

`Authorizer.constructor()` -> `TrancheController.constructor()` -> `Hook.constructor()` -> `TrancheFactory.constructor()`

`[setup above]` -> `TrancheFactory.newTrancheStrategy()` / `newLockedTrancheStrategy()` -> `TrancheController.registerTrancheAt()` <- governance must register deployed strategies

`[setup above]` -> `TrancheController.setReserveVault()` <- reserve vault must be same-asset and previous reserve shares must be swept

### User Flow

`[registered tranche above]` -> inherited `deposit()` / `mint()` -> `TrancheStrategy._deployFunds()` -> `TrancheController.depositFromTranche()` -> Yearn V3 `deposit()`

`[registered tranche above]` -> `LockedTrancheStrategy.startCooldown()` -> inherited `withdraw()` / `redeem()` -> `TrancheStrategy._freeFunds()` -> `TrancheController.withdrawFromTranche()` -> Yearn V3 `redeem()`

`[optional reserve setup above]` -> `TrancheController.fundReserve()` -> reserve ERC4626 `deposit()`

### Maintenance

`[registered tranches above]` -> `TrancheController.settle()` -> `TrancheStrategy.report()` -> `TrancheController.realizeExcess()`

`[registered tranches above]` -> `Keeper.settleAndReport()` -> `TrancheController.settle()` -> every tranche `report()`

### Emergency

`[roles granted above]` -> `EmergencyAdmin.pauseVault()` / `shutdownVault()` / `shutdownStrategy()` / `emergencyWithdraw()` / `zeroMaxDebtForStrategy()`

---

## Permissionless

### `TrancheFactory.newTrancheStrategy()`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Anyone |
| Parameters | `_asset`, `_name`, `_controller`, `_hook` (user-controlled) |
| Call chain | `-> new TrancheStrategy(...) -> _configureStrategy()` |
| State modified | `isDeployedTranche[address(tranche)] = true` |
| Value flow | None |
| Reentrancy guard | no |

### `TrancheFactory.newLockedTrancheStrategy()`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Anyone |
| Parameters | `_asset`, `_name`, `_controller`, `_hook`, `_cooldownDuration`, `_withdrawalWindow` (user-controlled) |
| Call chain | `-> new LockedTrancheStrategy(...) -> _configureStrategy()` |
| State modified | `isDeployedLockedTranche[address(tranche)] = true` |
| Value flow | None |
| Reentrancy guard | no |

### `TrancheController.fundReserve()`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Anyone with asset approval |
| Parameters | `_amount` (user-controlled) |
| Call chain | `-> ASSET.safeTransferFrom() -> reserveVault.deposit()` |
| State modified | External reserve vault shares held by controller |
| Value flow | Sender asset -> controller -> reserve ERC4626 |
| Reentrancy guard | no |

### `LockedTrancheStrategy.startCooldown()`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Shareholder |
| Parameters | `_shares` (user-controlled) |
| Call chain | `-> TokenizedStrategy.balanceOf() -> cooldowns[msg.sender] = ...` |
| State modified | `cooldowns[msg.sender]` |
| Value flow | None |
| Reentrancy guard | no |

### `LockedTrancheStrategy.cancelCooldown()`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Shareholder with active cooldown |
| Parameters | None |
| Call chain | `-> delete cooldowns[msg.sender]` |
| State modified | `cooldowns[msg.sender]` |
| Value flow | None |
| Reentrancy guard | no |

### Inherited strategy ERC4626 flows

| Aspect | Detail |
|--------|--------|
| Visibility | external/public in Yearn TokenizedStrategy, inherited |
| Caller | Users and keepers depending on inherited function |
| Parameters | User-controlled deposit/withdraw/share parameters |
| Call chain | `-> TrancheStrategy._deployFunds()` / `_freeFunds()` / `_postDepositHook()` / `_postWithdrawHook()` |
| State modified | Inherited strategy accounting plus controller baseline and hook buckets |
| Value flow | User <-> tranche strategy <-> controller <-> Yearn V3 vault |
| Reentrancy guard | inherited, out-of-scope source |

---

## Role-Gated

### `GOVERNANCE_ROLE`

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| TrancheController | `registerTranche()` | tranche, target bps, excess share | `tranches`, `tranchesByPriority` |
| TrancheController | `registerTrancheAt()` | tranche, target bps, excess share, index | `tranches`, `tranchesByPriority` |
| TrancheController | `setReserveVault()` | new reserve vault | `reserveVault` |
| TrancheController | `setTrancheTargetBps()` | tranche, new bps | `baselineAssets`, `lastAccrual`, `targetRatePerSecondWad` |
| TrancheController | `setTrancheExcessShareBps()` | tranche, new bps | `excessShareBps` |
| TrancheController | `withdrawReserve()` | shares, receiver | Transfers reserve-vault shares |
| TrancheStrategy | `setHook()` | new hook | `hook` |

### `MANAGEMENT_ROLE`

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| Hook | `setDepositLimit()` | target, new limit | `depositLimits[target]` |
| Hook | `setRateLimitWindow()` | new window | `rateLimitWindow` |
| Hook | `setDepositRateLimit()` | target, new limit | `depositRateLimit[target].rateLimit` |
| Hook | `setWithdrawRateLimit()` | target, new limit | `withdrawRateLimit[target].rateLimit` |
| Hook | `setOpen()` | open flag | `open` |
| Hook | `setAllowed()` | allowee, flag | `allowed[allowee]` |
| TrancheController | `unfreeze()` | tranche | `frozen`, `lastAccrual` |
| LockedTrancheStrategy | `setCooldownDuration()` | new duration | `cooldownDuration` |
| LockedTrancheStrategy | `setWithdrawalWindow()` | new window | `withdrawalWindow` |
| EmergencyAdmin | `shutdownVault()` | vault | External Yearn vault shutdown |
| EmergencyAdmin | `shutdownStrategy()` | strategy | External Yearn strategy shutdown |

### `KEEPER_ROLE`

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| TrancheController | `settle()` | none | tranche baselines, pending excess, frozen flags, reserve path |
| Keeper | `settleAndReport()` | none | calls `settle()` then every tranche `report()` |

### `EMERGENCY_ROLE`

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| EmergencyAdmin | `pauseVault()` | target | External vault or strategy pause state |
| EmergencyAdmin | `emergencyWithdraw()` | strategy, amount | External strategy idle/deployed funds |
| EmergencyAdmin | `zeroMaxDebtForStrategy()` | vault, strategy | External vault strategy max debt |

### Registered Tranche Only

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| TrancheController | `depositFromTranche()` | amount | caller tranche baseline, main-vault position |
| TrancheController | `withdrawFromTranche()` | amount | caller tranche baseline, main-vault position |
| TrancheController | `realizeExcess()` | none | caller tranche pending excess and baseline |

---

## Admin-Only

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| Authorizer | `grantRole()` | role, account | role membership; core roles through pending handoff |
| Authorizer | `setRoleAdmin()` | role, admin role | admin role for non-core roles |
| Authorizer | `renounceRole()` | role, account | always reverts |
| TrancheFactory | `setAddresses()` | management, fee recipient, keeper | factory config for future deployments |

## Initialization

Constructors set immutable controller/vault/asset/authorizer/governance references. There are no proxy `initialize()` functions in scoped production code.
