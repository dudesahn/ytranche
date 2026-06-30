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
