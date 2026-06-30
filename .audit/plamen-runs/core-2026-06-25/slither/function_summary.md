# Function Summary (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `function_summary.md`

> **Status**: UNAVAILABLE: Slither unavailable; grep/parser fallback is approximate.
> **Source**: grep fallback
> **Generated**: 2026-06-25 11:44:28 UTC
| Function | Visibility | Modifiers | #Callers | #Callees | State Reads | State Writes |
|---|---|---|---:|---:|---|---|
| `Hook.constructor(address, address)` | `internal` | `-` | 0 | 0 | `Hook.CONTROLLER, Hook.rateLimitWindow` | `Hook.CONTROLLER, Hook.rateLimitWindow` |
| `Hook.setDepositLimit(address, uint256)` | `external` | `-` | 0 | 0 | `Hook.depositLimits` | `Hook.depositLimits` |
| `Hook.setRateLimitWindow(uint256)` | `external` | `-` | 0 | 0 | `Hook.rateLimitWindow` | `Hook.rateLimitWindow` |
| `Hook.setDepositRateLimit(address, uint128)` | `external` | `-` | 0 | 0 | `Hook.depositRateLimit` | `-` |
| `Hook.setWithdrawRateLimit(address, uint128)` | `external` | `-` | 0 | 0 | `Hook.withdrawRateLimit` | `-` |
| `Hook.setOpen(bool)` | `external` | `-` | 0 | 0 | `Hook.open` | `Hook.open` |
| `Hook.setAllowed(address, bool)` | `external` | `-` | 0 | 0 | `Hook.allowed` | `Hook.allowed` |
| `Hook.depositCap(address)` | `external` | `-` | 0 | 2 | `-` | `-` |
| `Hook.withdrawCap(address)` | `external` | `-` | 0 | 3 | `Hook.CONTROLLER, Hook.withdrawRateLimit` | `-` |
| `Hook.available_deposit_limit(address)` | `external` | `-` | 0 | 2 | `Hook.CONTROLLER, Hook.allowed, Hook.open` | `-` |
| `Hook.available_withdraw_limit(address, uint256, address[])` | `external` | `-` | 0 | 3 | `Hook.withdrawRateLimit` | `-` |
| `Hook.post_deposit(address, address, uint256, uint256)` | `external` | `-` | 0 | 2 | `Hook.CONTROLLER, Hook.depositRateLimit` | `-` |
| `Hook.post_withdraw(address, address, address, uint256, uint256)` | `external` | `-` | 0 | 1 | `Hook.withdrawRateLimit` | `-` |
| `Hook._rateLimitAvailable(Bucket)` | `internal` | `-` | 3 | 0 | `Hook.rateLimitWindow` | `-` |
| `Hook._consume(Bucket, uint256)` | `internal` | `-` | 2 | 0 | `Hook.rateLimitWindow` | `-` |
| `Hook._depositLimitAvailable(uint256, uint256)` | `internal` | `-` | 1 | 0 | `-` | `-` |
| `Hook._vaultDepositLimit(address)` | `internal` | `-` | 2 | 3 | `Hook.depositLimits, Hook.depositRateLimit` | `-` |
| `Hook._min(uint256, uint256)` | `internal` | `-` | 4 | 0 | `-` | `-` |
| `LockedTrancheStrategy.constructor(address, string, address, address, address, uint256, uint256)` | `internal` | `_name, _controller, _hook` | 0 | 0 | `LockedTrancheStrategy.MAX_COOLDOWN_DURATION, LockedTrancheStrategy.MIN_WITHDRAWAL_WINDOW, LockedTrancheStrategy.cooldownDuration, LockedTrancheStrategy.withdrawalWindow` | `LockedTrancheStrategy.cooldownDuration, LockedTrancheStrategy.withdrawalWindow` |
| `LockedTrancheStrategy.setCooldownDuration(uint256)` | `external` | `onlyManagement` | 0 | 0 | `LockedTrancheStrategy.MAX_COOLDOWN_DURATION, LockedTrancheStrategy.cooldownDuration` | `LockedTrancheStrategy.cooldownDuration` |
| `LockedTrancheStrategy.setWithdrawalWindow(uint256)` | `external` | `onlyManagement` | 0 | 0 | `LockedTrancheStrategy.MIN_WITHDRAWAL_WINDOW, LockedTrancheStrategy.withdrawalWindow` | `LockedTrancheStrategy.withdrawalWindow` |
| `LockedTrancheStrategy.availableWithdrawLimit(address)` | `public` | `-` | 0 | 3 | `LockedTrancheStrategy.cooldownDuration` | `-` |
| `LockedTrancheStrategy.startCooldown(uint256)` | `external` | `-` | 0 | 1 | `LockedTrancheStrategy.cooldownDuration, LockedTrancheStrategy.withdrawalWindow` | `-` |
| `LockedTrancheStrategy.cancelCooldown()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `LockedTrancheStrategy.getCooldownStatus(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `LockedTrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `internal` | `-` | 0 | 1 | `-` | `-` |
| `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `internal` | `-` | 0 | 2 | `LockedTrancheStrategy.cooldownDuration` | `-` |
| `TrancheController.constructor(address, address, address)` | `internal` | `-` | 0 | 1 | `TrancheController.ASSET, TrancheController.VAULT` | `TrancheController.ASSET, TrancheController.VAULT` |
| `TrancheController.registerTranche(address, uint16, uint16)` | `external` | `-` | 0 | 1 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController.registerTrancheAt(address, uint16, uint16, uint256)` | `external` | `-` | 0 | 1 | `-` | `-` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `internal` | `-` | 2 | 3 | `TrancheController.MAX_BPS, TrancheController.tranches, TrancheController.tranchesByPriority` | `TrancheController.tranches, TrancheController.tranchesByPriority` |
| `TrancheController.setReserveVault(address)` | `external` | `-` | 0 | 1 | `TrancheController.ASSET, TrancheController.reserveVault` | `TrancheController.reserveVault` |
| `TrancheController.setTrancheTargetBps(address, uint16)` | `external` | `-` | 0 | 2 | `TrancheController.tranches` | `-` |
| `TrancheController.setTrancheExcessShareBps(address, uint16)` | `external` | `-` | 0 | 1 | `TrancheController.MAX_BPS, TrancheController.tranches` | `-` |
| `TrancheController.unfreeze(address)` | `external` | `-` | 0 | 0 | `TrancheController.tranches` | `-` |
| `TrancheController.fundReserve(uint256)` | `external` | `-` | 0 | 3 | `TrancheController.ASSET, TrancheController.reserveVault` | `-` |
| `TrancheController.withdrawReserve(uint256, address)` | `external` | `-` | 0 | 0 | `TrancheController.reserveVault` | `-` |
| `TrancheController.tranchesLength()` | `external` | `-` | 0 | 0 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController.getTranchesByPriority()` | `external` | `-` | 0 | 0 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController.isTranche(address)` | `external` | `-` | 0 | 0 | `TrancheController.tranches` | `-` |
| `TrancheController.isFrozen(address)` | `external` | `-` | 0 | 0 | `TrancheController.tranches` | `-` |
| `TrancheController.liveAssets(address)` | `external` | `-` | 0 | 1 | `TrancheController.tranches` | `-` |
| `TrancheController.pendingExcess(address)` | `external` | `-` | 0 | 0 | `TrancheController.tranches` | `-` |
| `TrancheController.vaultAssets()` | `public` | `-` | 2 | 2 | `TrancheController.VAULT` | `-` |
| `TrancheController.vaultMaxWithdraw()` | `external` | `-` | 0 | 2 | `TrancheController.VAULT` | `-` |
| `TrancheController.reserveAssets()` | `public` | `-` | 2 | 2 | `TrancheController.reserveVault` | `-` |
| `TrancheController.backingAssets()` | `public` | `-` | 1 | 2 | `-` | `-` |
| `TrancheController.totalClaims()` | `public` | `-` | 0 | 1 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController.trancheCoverage(address)` | `external` | `-` | 0 | 3 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController.depositFromTranche(uint256)` | `external` | `onlyTranche` | 0 | 3 | `TrancheController.ASSET, TrancheController.VAULT, TrancheController.tranches` | `-` |
| `TrancheController.withdrawFromTranche(uint256)` | `external` | `onlyTranche` | 0 | 8 | `TrancheController.ASSET, TrancheController.VAULT, TrancheController.tranches` | `-` |
| `TrancheController.realizeExcess()` | `external` | `onlyTranche` | 0 | 1 | `TrancheController.tranches` | `-` |
| `TrancheController.settle()` | `external` | `-` | 0 | 8 | `TrancheController.MAX_BPS, TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController._drawReserveToMain(uint256)` | `internal` | `-` | 1 | 7 | `TrancheController.ASSET, TrancheController.VAULT, TrancheController.reserveDepositInProgress, TrancheController.reserveVault` | `TrancheController.reserveDepositInProgress` |
| `TrancheController._liveAssetsView(Tranche)` | `internal` | `-` | 4 | 0 | `-` | `-` |
| `TrancheController._accrue(Tranche)` | `internal` | `-` | 5 | 1 | `-` | `-` |
| `TrancheController._totalExcessShareBpsExcluding(address)` | `internal` | `-` | 2 | 0 | `TrancheController.tranches, TrancheController.tranchesByPriority` | `-` |
| `TrancheController._bpsToPerSecondWad(uint16)` | `internal` | `-` | 2 | 0 | `TrancheController.MAX_BPS, TrancheController.SECONDS_PER_YEAR` | `-` |
| `TrancheController._min(uint256, uint256)` | `internal` | `-` | 7 | 0 | `-` | `-` |
| `TrancheFactory.constructor(address, address, address, address, address)` | `internal` | `-` | 0 | 0 | `TrancheFactory.EMERGENCY_ADMIN, TrancheFactory.GOVERNANCE, TrancheFactory.keeper, TrancheFactory.management, TrancheFactory.performanceFeeRecipient` | `TrancheFactory.EMERGENCY_ADMIN, TrancheFactory.GOVERNANCE, TrancheFactory.keeper, TrancheFactory.management, TrancheFactory.performanceFeeRecipient` |
| `TrancheFactory.newTrancheStrategy(address, string, address, address)` | `external` | `-` | 0 | 1 | `TrancheFactory.GOVERNANCE, TrancheFactory.isDeployedTranche` | `TrancheFactory.isDeployedTranche` |
| `TrancheFactory.newLockedTrancheStrategy(address, string, address, address, uint256, uint256)` | `external` | `-` | 0 | 1 | `TrancheFactory.GOVERNANCE, TrancheFactory.isDeployedLockedTranche` | `TrancheFactory.isDeployedLockedTranche` |
| `TrancheFactory.setAddresses(address, address, address)` | `external` | `-` | 0 | 0 | `TrancheFactory.keeper, TrancheFactory.management, TrancheFactory.performanceFeeRecipient` | `TrancheFactory.keeper, TrancheFactory.management, TrancheFactory.performanceFeeRecipient` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `internal` | `-` | 2 | 3 | `TrancheFactory.EMERGENCY_ADMIN, TrancheFactory.keeper, TrancheFactory.management` | `-` |
| `TrancheStrategy.constructor(address, string, address, address, address)` | `internal` | `-` | 0 | 0 | `TrancheStrategy.CONTROLLER, TrancheStrategy.GOVERNANCE, TrancheStrategy.hook` | `TrancheStrategy.CONTROLLER, TrancheStrategy.GOVERNANCE, TrancheStrategy.hook` |
| `TrancheStrategy.setHook(address)` | `external` | `-` | 0 | 0 | `TrancheStrategy.GOVERNANCE, TrancheStrategy.hook` | `TrancheStrategy.hook` |
| `TrancheStrategy._deployFunds(uint256)` | `internal` | `-` | 0 | 1 | `TrancheStrategy.CONTROLLER` | `-` |
| `TrancheStrategy._freeFunds(uint256)` | `internal` | `-` | 0 | 1 | `TrancheStrategy.CONTROLLER` | `-` |
| `TrancheStrategy._strategyTotalAssets()` | `internal` | `-` | 1 | 1 | `TrancheStrategy.CONTROLLER` | `-` |
| `TrancheStrategy._harvestAndReport()` | `internal` | `-` | 0 | 2 | `TrancheStrategy.CONTROLLER` | `-` |
| `TrancheStrategy._postDepositHook(uint256, uint256, address)` | `internal` | `-` | 0 | 1 | `TrancheStrategy.hook` | `-` |
| `TrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `internal` | `-` | 0 | 1 | `TrancheStrategy.hook` | `-` |
| `TrancheStrategy.availableDepositLimit(address)` | `public` | `-` | 1 | 3 | `TrancheStrategy.hook` | `-` |
| `TrancheStrategy.availableWithdrawLimit(address)` | `public` | `-` | 0 | 1 | `TrancheStrategy.hook` | `-` |
| `IHook.depositCap(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IHook.withdrawCap(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IHook.available_deposit_limit(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IHook.available_withdraw_limit(address, uint256, address[])` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IHook.post_deposit(address, address, uint256, uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IHook.post_withdraw(address, address, address, uint256, uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.asset()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.deposit(uint256, address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.redeem(uint256, address, address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.withdraw(uint256, address, address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.maxWithdraw(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `IReserveVault.convertToAssets(uint256)` | `external` | `-` | 2 | 0 | `-` | `-` |
| `IReserveVault.balanceOf(address)` | `external` | `-` | 3 | 0 | `-` | `-` |
| `ITrancheController.depositFromTranche(uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.withdrawFromTranche(uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.settle()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.realizeExcess()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.VAULT()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.reserveAssets()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.reserveDepositInProgress()` | `external` | `-` | 2 | 0 | `-` | `-` |
| `ITrancheController.vaultAssets()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.vaultMaxWithdraw()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.backingAssets()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.trancheCoverage(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.liveAssets(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.pendingExcess(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.isFrozen(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.isTranche(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheController.getTranchesByPriority()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.MAX_COOLDOWN_DURATION()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.MIN_WITHDRAWAL_WINDOW()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.cooldownDuration()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.withdrawalWindow()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.setCooldownDuration(uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.setWithdrawalWindow(uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.startCooldown(uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.cancelCooldown()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ILockedTrancheStrategy.getCooldownStatus(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheStrategy.hook()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `ITrancheStrategy.setHook(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `internal` | `-` | 0 | 8 | `VaultV3WithdrawLimit.MAX_BPS` | `-` |
| `VaultV3WithdrawLimit._strategyWithdrawLimit(IVault, address)` | `private` | `-` | 1 | 0 | `-` | `-` |
| `VaultV3WithdrawLimit._assessShareOfUnrealisedLosses(IVault, address, uint256, uint256)` | `private` | `-` | 1 | 0 | `-` | `-` |
| `VaultV3WithdrawLimit._min(uint256, uint256)` | `private` | `-` | 1 | 0 | `-` | `-` |
| `Authorized.constructor(address)` | `internal` | `-` | 0 | 0 | `Authorized.AUTHORIZER` | `Authorized.AUTHORIZER` |
| `Authorizer.constructor(address, address)` | `internal` | `-` | 0 | 0 | `Authorizer.PENDING_DEFAULT_ADMIN_ROLE, Authorizer.PENDING_GOVERNANCE_ROLE` | `-` |
| `Authorizer.isAuthorized(bytes32, address)` | `public` | `-` | 0 | 1 | `-` | `-` |
| `Authorizer.hasRole(bytes32, address)` | `public` | `-` | 3 | 1 | `-` | `-` |
| `Authorizer.grantRole(bytes32, address)` | `public` | `-` | 2 | 3 | `Authorizer.PENDING_DEFAULT_ADMIN_ROLE, Authorizer.PENDING_GOVERNANCE_ROLE` | `-` |
| `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `internal` | `-` | 2 | 1 | `-` | `-` |
| `Authorizer.setRoleAdmin(bytes32, bytes32)` | `external` | `-` | 0 | 1 | `Authorizer.PENDING_DEFAULT_ADMIN_ROLE, Authorizer.PENDING_GOVERNANCE_ROLE` | `-` |
| `Authorizer.renounceRole(bytes32, address)` | `public` | `-` | 0 | 0 | `-` | `-` |
| `Authorizer.governance()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `Authorizer.defaultAdmin()` | `external` | `-` | 0 | 0 | `-` | `-` |
| `Authorizer.pendingGovernance()` | `external` | `-` | 0 | 0 | `Authorizer.PENDING_GOVERNANCE_ROLE` | `-` |
| `Authorizer.pendingDefaultAdmin()` | `external` | `-` | 0 | 0 | `Authorizer.PENDING_DEFAULT_ADMIN_ROLE` | `-` |
| `EmergencyAdmin.constructor(address)` | `internal` | `-` | 0 | 0 | `-` | `-` |
| `EmergencyAdmin.pauseVault(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `EmergencyAdmin.shutdownVault(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `EmergencyAdmin.shutdownStrategy(address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `EmergencyAdmin.emergencyWithdraw(address, uint256)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `EmergencyAdmin.zeroMaxDebtForStrategy(address, address)` | `external` | `-` | 0 | 0 | `-` | `-` |
| `Keeper.constructor(address, address)` | `internal` | `-` | 0 | 0 | `Keeper.CONTROLLER` | `Keeper.CONTROLLER` |
| `Keeper.settleAndReport()` | `external` | `-` | 0 | 2 | `Keeper.CONTROLLER` | `-` |

## Source: `function_list.md`

# Function List

- Scope files scanned: 15
- Contracts/libraries/interfaces scanned: 16
- Functions/constructors listed: 138

| File | Contract | Line | Kind | Function | Visibility | Modifiers |
|---|---|---:|---|---|---|---|
| `src/Hook.sol` | `Hook` | 107 | `constructor` | `Hook.constructor(address, address)` | `internal` | `-` |
| `src/Hook.sol` | `Hook` | 118 | `function` | `Hook.setDepositLimit(address, uint256)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 125 | `function` | `Hook.setRateLimitWindow(uint256)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 134 | `function` | `Hook.setDepositRateLimit(address, uint128)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 143 | `function` | `Hook.setWithdrawRateLimit(address, uint128)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 156 | `function` | `Hook.setOpen(bool)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 163 | `function` | `Hook.setAllowed(address, bool)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 176 | `function` | `Hook.depositCap(address)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 183 | `function` | `Hook.withdrawCap(address)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 196 | `function` | `Hook.available_deposit_limit(address)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 211 | `function` | `Hook.available_withdraw_limit(address, uint256, address[])` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 227 | `function` | `Hook.post_deposit(address, address, uint256, uint256)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 249 | `function` | `Hook.post_withdraw(address, address, address, uint256, uint256)` | `external` | `-` |
| `src/Hook.sol` | `Hook` | 267 | `function` | `Hook._rateLimitAvailable(Bucket)` | `internal` | `-` |
| `src/Hook.sol` | `Hook` | 277 | `function` | `Hook._consume(Bucket, uint256)` | `internal` | `-` |
| `src/Hook.sol` | `Hook` | 289 | `function` | `Hook._depositLimitAvailable(uint256, uint256)` | `internal` | `-` |
| `src/Hook.sol` | `Hook` | 298 | `function` | `Hook._vaultDepositLimit(address)` | `internal` | `-` |
| `src/Hook.sol` | `Hook` | 305 | `function` | `Hook._min(uint256, uint256)` | `internal` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 86 | `constructor` | `LockedTrancheStrategy.constructor(address, string, address, address, address, uint256, uint256)` | `internal` | `_name, _controller, _hook` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 107 | `function` | `LockedTrancheStrategy.setCooldownDuration(uint256)` | `external` | `onlyManagement` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 114 | `function` | `LockedTrancheStrategy.setWithdrawalWindow(uint256)` | `external` | `onlyManagement` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 130 | `function` | `LockedTrancheStrategy.availableWithdrawLimit(address)` | `public` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 156 | `function` | `LockedTrancheStrategy.startCooldown(uint256)` | `external` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 173 | `function` | `LockedTrancheStrategy.cancelCooldown()` | `external` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 180 | `function` | `LockedTrancheStrategy.getCooldownStatus(address)` | `external` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 196 | `function` | `LockedTrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `internal` | `-` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 214 | `function` | `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 141 | `constructor` | `TrancheController.constructor(address, address, address)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 164 | `function` | `TrancheController.registerTranche(address, uint16, uint16)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 181 | `function` | `TrancheController.registerTrancheAt(address, uint16, uint16, uint256)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 188 | `function` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 220 | `function` | `TrancheController.setReserveVault(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 234 | `function` | `TrancheController.setTrancheTargetBps(address, uint16)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 245 | `function` | `TrancheController.setTrancheExcessShareBps(address, uint16)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 256 | `function` | `TrancheController.unfreeze(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 271 | `function` | `TrancheController.fundReserve(uint256)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 284 | `function` | `TrancheController.withdrawReserve(uint256, address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 296 | `function` | `TrancheController.tranchesLength()` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 300 | `function` | `TrancheController.getTranchesByPriority()` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 306 | `function` | `TrancheController.isTranche(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 310 | `function` | `TrancheController.isFrozen(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 316 | `function` | `TrancheController.liveAssets(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 324 | `function` | `TrancheController.pendingExcess(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 329 | `function` | `TrancheController.vaultAssets()` | `public` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 334 | `function` | `TrancheController.vaultMaxWithdraw()` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 339 | `function` | `TrancheController.reserveAssets()` | `public` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 345 | `function` | `TrancheController.backingAssets()` | `public` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 352 | `function` | `TrancheController.totalClaims()` | `public` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 363 | `function` | `TrancheController.trancheCoverage(address)` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 391 | `function` | `TrancheController.depositFromTranche(uint256)` | `external` | `onlyTranche` |
| `src/TrancheController.sol` | `TrancheController` | 413 | `function` | `TrancheController.withdrawFromTranche(uint256)` | `external` | `onlyTranche` |
| `src/TrancheController.sol` | `TrancheController` | 447 | `function` | `TrancheController.realizeExcess()` | `external` | `onlyTranche` |
| `src/TrancheController.sol` | `TrancheController` | 482 | `function` | `TrancheController.settle()` | `external` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 574 | `function` | `TrancheController._drawReserveToMain(uint256)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 593 | `function` | `TrancheController._liveAssetsView(Tranche)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 601 | `function` | `TrancheController._accrue(Tranche)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 608 | `function` | `TrancheController._totalExcessShareBpsExcluding(address)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 618 | `function` | `TrancheController._bpsToPerSecondWad(uint16)` | `internal` | `-` |
| `src/TrancheController.sol` | `TrancheController` | 622 | `function` | `TrancheController._min(uint256, uint256)` | `internal` | `-` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 33 | `constructor` | `TrancheFactory.constructor(address, address, address, address, address)` | `internal` | `-` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 50 | `function` | `TrancheFactory.newTrancheStrategy(address, string, address, address)` | `external` | `-` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 64 | `function` | `TrancheFactory.newLockedTrancheStrategy(address, string, address, address, uint256, uint256)` | `external` | `-` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 89 | `function` | `TrancheFactory.setAddresses(address, address, address)` | `external` | `-` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 97 | `function` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 60 | `constructor` | `TrancheStrategy.constructor(address, string, address, address, address)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 77 | `function` | `TrancheStrategy.setHook(address)` | `external` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 89 | `function` | `TrancheStrategy._deployFunds(uint256)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 93 | `function` | `TrancheStrategy._freeFunds(uint256)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 97 | `function` | `TrancheStrategy._strategyTotalAssets()` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 101 | `function` | `TrancheStrategy._harvestAndReport()` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 111 | `function` | `TrancheStrategy._postDepositHook(uint256, uint256, address)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 118 | `function` | `TrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `internal` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 136 | `function` | `TrancheStrategy.availableDepositLimit(address)` | `public` | `-` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 148 | `function` | `TrancheStrategy.availableWithdrawLimit(address)` | `public` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 18 | `function` | `IHook.depositCap(address)` | `external` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 19 | `function` | `IHook.withdrawCap(address)` | `external` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 25 | `function` | `IHook.available_deposit_limit(address)` | `external` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 26 | `function` | `IHook.available_withdraw_limit(address, uint256, address[])` | `external` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 30 | `function` | `IHook.post_deposit(address, address, uint256, uint256)` | `external` | `-` |
| `src/interfaces/IHook.sol` | `IHook` | 31 | `function` | `IHook.post_withdraw(address, address, address, uint256, uint256)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 7 | `function` | `IReserveVault.asset()` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 8 | `function` | `IReserveVault.deposit(uint256, address)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 9 | `function` | `IReserveVault.redeem(uint256, address, address)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 10 | `function` | `IReserveVault.withdraw(uint256, address, address)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 11 | `function` | `IReserveVault.maxWithdraw(address)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 12 | `function` | `IReserveVault.convertToAssets(uint256)` | `external` | `-` |
| `src/interfaces/IReserveVault.sol` | `IReserveVault` | 13 | `function` | `IReserveVault.balanceOf(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 13 | `function` | `ITrancheController.depositFromTranche(uint256)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 14 | `function` | `ITrancheController.withdrawFromTranche(uint256)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 17 | `function` | `ITrancheController.settle()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 21 | `function` | `ITrancheController.realizeExcess()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 24 | `function` | `ITrancheController.VAULT()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 25 | `function` | `ITrancheController.reserveAssets()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 26 | `function` | `ITrancheController.reserveDepositInProgress()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 27 | `function` | `ITrancheController.vaultAssets()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 28 | `function` | `ITrancheController.vaultMaxWithdraw()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 29 | `function` | `ITrancheController.backingAssets()` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 30 | `function` | `ITrancheController.trancheCoverage(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 31 | `function` | `ITrancheController.liveAssets(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 32 | `function` | `ITrancheController.pendingExcess(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 33 | `function` | `ITrancheController.isFrozen(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 34 | `function` | `ITrancheController.isTranche(address)` | `external` | `-` |
| `src/interfaces/ITrancheController.sol` | `ITrancheController` | 35 | `function` | `ITrancheController.getTranchesByPriority()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 17 | `function` | `ILockedTrancheStrategy.MAX_COOLDOWN_DURATION()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 18 | `function` | `ILockedTrancheStrategy.MIN_WITHDRAWAL_WINDOW()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 20 | `function` | `ILockedTrancheStrategy.cooldownDuration()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 21 | `function` | `ILockedTrancheStrategy.withdrawalWindow()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 23 | `function` | `ILockedTrancheStrategy.setCooldownDuration(uint256)` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 24 | `function` | `ILockedTrancheStrategy.setWithdrawalWindow(uint256)` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 26 | `function` | `ILockedTrancheStrategy.startCooldown(uint256)` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 27 | `function` | `ILockedTrancheStrategy.cancelCooldown()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ILockedTrancheStrategy` | 29 | `function` | `ILockedTrancheStrategy.getCooldownStatus(address)` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ITrancheStrategy` | 11 | `function` | `ITrancheStrategy.hook()` | `external` | `-` |
| `src/interfaces/ITrancheStrategy.sol` | `ITrancheStrategy` | 12 | `function` | `ITrancheStrategy.setHook(address)` | `external` | `-` |
| `src/libraries/VaultV3WithdrawLimit.sol` | `VaultV3WithdrawLimit` | 17 | `function` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `internal` | `-` |
| `src/libraries/VaultV3WithdrawLimit.sol` | `VaultV3WithdrawLimit` | 73 | `function` | `VaultV3WithdrawLimit._strategyWithdrawLimit(IVault, address)` | `private` | `-` |
| `src/libraries/VaultV3WithdrawLimit.sol` | `VaultV3WithdrawLimit` | 77 | `function` | `VaultV3WithdrawLimit._assessShareOfUnrealisedLosses(IVault, address, uint256, uint256)` | `private` | `-` |
| `src/libraries/VaultV3WithdrawLimit.sol` | `VaultV3WithdrawLimit` | 100 | `function` | `VaultV3WithdrawLimit._min(uint256, uint256)` | `private` | `-` |
| `src/periphery/Authorized.sol` | `Authorized` | 22 | `constructor` | `Authorized.constructor(address)` | `internal` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 52 | `constructor` | `Authorizer.constructor(address, address)` | `internal` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 76 | `function` | `Authorizer.isAuthorized(bytes32, address)` | `public` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 82 | `function` | `Authorizer.hasRole(bytes32, address)` | `public` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 93 | `function` | `Authorizer.grantRole(bytes32, address)` | `public` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 114 | `function` | `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `internal` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 130 | `function` | `Authorizer.setRoleAdmin(bytes32, bytes32)` | `external` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 142 | `function` | `Authorizer.renounceRole(bytes32, address)` | `public` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 147 | `function` | `Authorizer.governance()` | `external` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 152 | `function` | `Authorizer.defaultAdmin()` | `external` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 157 | `function` | `Authorizer.pendingGovernance()` | `external` | `-` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 162 | `function` | `Authorizer.pendingDefaultAdmin()` | `external` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 29 | `constructor` | `EmergencyAdmin.constructor(address)` | `internal` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 34 | `function` | `EmergencyAdmin.pauseVault(address)` | `external` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 40 | `function` | `EmergencyAdmin.shutdownVault(address)` | `external` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 45 | `function` | `EmergencyAdmin.shutdownStrategy(address)` | `external` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 51 | `function` | `EmergencyAdmin.emergencyWithdraw(address, uint256)` | `external` | `-` |
| `src/periphery/EmergencyAdmin.sol` | `EmergencyAdmin` | 57 | `function` | `EmergencyAdmin.zeroMaxDebtForStrategy(address, address)` | `external` | `-` |
| `src/periphery/Keeper.sol` | `Keeper` | 14 | `constructor` | `Keeper.constructor(address, address)` | `internal` | `-` |
| `src/periphery/Keeper.sol` | `Keeper` | 19 | `function` | `Keeper.settleAndReport()` | `external` | `-` |

## Per-Contract Counts

| Contract | Functions |
|---|---:|
| `Hook` | 18 |
| `LockedTrancheStrategy` | 9 |
| `TrancheController` | 32 |
| `TrancheFactory` | 5 |
| `TrancheStrategy` | 10 |
| `IHook` | 6 |
| `IReserveVault` | 7 |
| `ITrancheController` | 16 |
| `ILockedTrancheStrategy` | 9 |
| `ITrancheStrategy` | 2 |
| `VaultV3WithdrawLimit` | 4 |
| `Authorized` | 1 |
| `Authorizer` | 11 |
| `EmergencyAdmin` | 6 |
| `Keeper` | 2 |
| `Roles` | 0 |
