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
