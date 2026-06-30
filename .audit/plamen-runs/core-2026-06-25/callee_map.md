> **Status**: UNAVAILABLE: Slither unavailable; grep/parser fallback is approximate.
> **Source**: grep fallback
> **Generated**: 2026-06-25 11:44:28 UTC
| Caller | Callee | Call Site |
|---|---|---|
| `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `Authorizer.grantRole(bytes32, address)` | `src/periphery/Authorizer.sol:L121` |
| `Authorizer.grantRole(bytes32, address)` | `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `src/periphery/Authorizer.sol:L95` |
| `Authorizer.grantRole(bytes32, address)` | `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `src/periphery/Authorizer.sol:L99` |
| `Authorizer.grantRole(bytes32, address)` | `Authorizer.grantRole(bytes32, address)` | `src/periphery/Authorizer.sol:L108` |
| `Authorizer.hasRole(bytes32, address)` | `Authorizer.hasRole(bytes32, address)` | `src/periphery/Authorizer.sol:L83` |
| `Authorizer.isAuthorized(bytes32, address)` | `Authorizer.hasRole(bytes32, address)` | `src/periphery/Authorizer.sol:L77` |
| `Authorizer.isAuthorized(bytes32, address)` | `Authorizer.hasRole(bytes32, address)` | `src/periphery/Authorizer.sol:L77` |
| `Authorizer.setRoleAdmin(bytes32, bytes32)` | `Authorizer.hasRole(bytes32, address)` | `src/periphery/Authorizer.sol:L131` |
| `Hook._vaultDepositLimit(address)` | `Hook._depositLimitAvailable(uint256, uint256)` | `src/Hook.sol:L301` |
| `Hook._vaultDepositLimit(address)` | `Hook._min(uint256, uint256)` | `src/Hook.sol:L299` |
| `Hook._vaultDepositLimit(address)` | `Hook._rateLimitAvailable(Bucket)` | `src/Hook.sol:L300` |
| `Hook.available_deposit_limit(address)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L208` |
| `Hook.available_deposit_limit(address)` | `ITrancheController.reserveDepositInProgress()` | `src/Hook.sol:L198` |
| `Hook.available_withdraw_limit(address, uint256, address[])` | `<external>.maxWithdraw(?)` | `src/Hook.sol:L214` |
| `Hook.available_withdraw_limit(address, uint256, address[])` | `Hook._min(uint256, uint256)` | `src/Hook.sol:L212` |
| `Hook.available_withdraw_limit(address, uint256, address[])` | `Hook._rateLimitAvailable(Bucket)` | `src/Hook.sol:L213` |
| `Hook.depositCap(address)` | `Hook._min(uint256, uint256)` | `src/Hook.sol:L180` |
| `Hook.depositCap(address)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L180` |
| `Hook.depositCap(address)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L180` |
| `Hook.post_deposit(address, address, uint256, uint256)` | `Hook._consume(Bucket, uint256)` | `src/Hook.sol:L236` |
| `Hook.post_deposit(address, address, uint256, uint256)` | `ITrancheController.reserveDepositInProgress()` | `src/Hook.sol:L231` |
| `Hook.post_withdraw(address, address, address, uint256, uint256)` | `Hook._consume(Bucket, uint256)` | `src/Hook.sol:L250` |
| `Hook.withdrawCap(address)` | `<ITrancheController>.vaultMaxWithdraw(?)` | `src/Hook.sol:L189` |
| `Hook.withdrawCap(address)` | `Hook._min(uint256, uint256)` | `src/Hook.sol:L189` |
| `Hook.withdrawCap(address)` | `Hook._rateLimitAvailable(Bucket)` | `src/Hook.sol:L189` |
| `Keeper.settleAndReport()` | `<ITrancheController>.getTranchesByPriority(?)` | `src/periphery/Keeper.sol:L22` |
| `Keeper.settleAndReport()` | `<ITrancheController>.settle(?)` | `src/periphery/Keeper.sol:L20` |
| `LockedTrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `<external>._postWithdrawHook(?)` | `src/LockedTrancheStrategy.sol:L197` |
| `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `<external>.isShutdown(?)` | `src/LockedTrancheStrategy.sol:L219` |
| `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `IReserveVault.balanceOf(address)` | `src/LockedTrancheStrategy.sol:L228` |
| `LockedTrancheStrategy.availableWithdrawLimit(address)` | `<external>.isShutdown(?)` | `src/LockedTrancheStrategy.sol:L133` |
| `LockedTrancheStrategy.availableWithdrawLimit(address)` | `<external>.withdrawCap(?)` | `src/LockedTrancheStrategy.sol:L131` |
| `LockedTrancheStrategy.availableWithdrawLimit(address)` | `IReserveVault.convertToAssets(uint256)` | `src/LockedTrancheStrategy.sol:L144` |
| `LockedTrancheStrategy.startCooldown(uint256)` | `IReserveVault.balanceOf(address)` | `src/LockedTrancheStrategy.sol:L160` |
| `TrancheController._accrue(Tranche)` | `TrancheController._liveAssetsView(Tranche)` | `src/TrancheController.sol:L602` |
| `TrancheController._drawReserveToMain(uint256)` | `<IERC20>.balanceOf(?)` | `src/TrancheController.sol:L577` |
| `TrancheController._drawReserveToMain(uint256)` | `<IERC20>.balanceOf(?)` | `src/TrancheController.sol:L579` |
| `TrancheController._drawReserveToMain(uint256)` | `<IERC4626>.maxRedeem(?)` | `src/TrancheController.sol:L575` |
| `TrancheController._drawReserveToMain(uint256)` | `<IERC4626>.previewWithdraw(?)` | `src/TrancheController.sol:L575` |
| `TrancheController._drawReserveToMain(uint256)` | `<IERC4626>.redeem(?)` | `src/TrancheController.sol:L578` |
| `TrancheController._drawReserveToMain(uint256)` | `<IVault>.deposit(?)` | `src/TrancheController.sol:L583` |
| `TrancheController._drawReserveToMain(uint256)` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L575` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `<address>.push(?)` | `src/TrancheController.sol:L207` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `TrancheController._bpsToPerSecondWad(uint16)` | `src/TrancheController.sol:L194` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `TrancheController._totalExcessShareBpsExcluding(address)` | `src/TrancheController.sol:L192` |
| `TrancheController.backingAssets()` | `TrancheController.reserveAssets()` | `src/TrancheController.sol:L346` |
| `TrancheController.backingAssets()` | `TrancheController.vaultAssets()` | `src/TrancheController.sol:L346` |
| `TrancheController.constructor(address, address, address)` | `<IERC20>.forceApprove(?)` | `src/TrancheController.sol:L150` |
| `TrancheController.depositFromTranche(uint256)` | `<IERC20>.safeTransferFrom(?)` | `src/TrancheController.sol:L400` |
| `TrancheController.depositFromTranche(uint256)` | `<IVault>.deposit(?)` | `src/TrancheController.sol:L401` |
| `TrancheController.depositFromTranche(uint256)` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L396` |
| `TrancheController.fundReserve(uint256)` | `<IERC20>.forceApprove(?)` | `src/TrancheController.sol:L274` |
| `TrancheController.fundReserve(uint256)` | `<IERC20>.safeTransferFrom(?)` | `src/TrancheController.sol:L273` |
| `TrancheController.fundReserve(uint256)` | `<IERC4626>.deposit(?)` | `src/TrancheController.sol:L275` |
| `TrancheController.liveAssets(address)` | `TrancheController._liveAssetsView(Tranche)` | `src/TrancheController.sol:L319` |
| `TrancheController.realizeExcess()` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L449` |
| `TrancheController.registerTranche(address, uint16, uint16)` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L165` |
| `TrancheController.registerTrancheAt(address, uint16, uint16, uint256)` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L182` |
| `TrancheController.reserveAssets()` | `<IERC4626>.balanceOf(?)` | `src/TrancheController.sol:L341` |
| `TrancheController.reserveAssets()` | `<IERC4626>.convertToAssets(?)` | `src/TrancheController.sol:L341` |
| `TrancheController.setReserveVault(address)` | `<IERC4626>.balanceOf(?)` | `src/TrancheController.sol:L225` |
| `TrancheController.setTrancheExcessShareBps(address, uint16)` | `TrancheController._totalExcessShareBpsExcluding(address)` | `src/TrancheController.sol:L248` |
| `TrancheController.setTrancheTargetBps(address, uint16)` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L238` |
| `TrancheController.setTrancheTargetBps(address, uint16)` | `TrancheController._bpsToPerSecondWad(uint16)` | `src/TrancheController.sol:L239` |
| `TrancheController.settle()` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L490` |
| `TrancheController.settle()` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L527` |
| `TrancheController.settle()` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L525` |
| `TrancheController.settle()` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L528` |
| `TrancheController.settle()` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L540` |
| `TrancheController.settle()` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L546` |
| `TrancheController.settle()` | `TrancheController.reserveAssets()` | `src/TrancheController.sol:L525` |
| `TrancheController.settle()` | `TrancheController.vaultAssets()` | `src/TrancheController.sol:L495` |
| `TrancheController.totalClaims()` | `TrancheController._liveAssetsView(Tranche)` | `src/TrancheController.sol:L356` |
| `TrancheController.trancheCoverage(address)` | `TrancheController._liveAssetsView(Tranche)` | `src/TrancheController.sol:L372` |
| `TrancheController.trancheCoverage(address)` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L373` |
| `TrancheController.trancheCoverage(address)` | `TrancheController.backingAssets()` | `src/TrancheController.sol:L366` |
| `TrancheController.vaultAssets()` | `<IVault>.balanceOf(?)` | `src/TrancheController.sol:L330` |
| `TrancheController.vaultAssets()` | `<IVault>.convertToAssets(?)` | `src/TrancheController.sol:L330` |
| `TrancheController.vaultMaxWithdraw()` | `<IVault>.convertToAssets(?)` | `src/TrancheController.sol:L335` |
| `TrancheController.vaultMaxWithdraw()` | `<IVault>.maxRedeem(?)` | `src/TrancheController.sol:L335` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IERC20>.balanceOf(?)` | `src/TrancheController.sol:L432` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IERC20>.balanceOf(?)` | `src/TrancheController.sol:L434` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IERC20>.safeTransfer(?)` | `src/TrancheController.sol:L436` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IVault>.maxRedeem(?)` | `src/TrancheController.sol:L430` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IVault>.previewWithdraw(?)` | `src/TrancheController.sol:L430` |
| `TrancheController.withdrawFromTranche(uint256)` | `<IVault>.redeem(?)` | `src/TrancheController.sol:L433` |
| `TrancheController.withdrawFromTranche(uint256)` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L419` |
| `TrancheController.withdrawFromTranche(uint256)` | `TrancheController._min(uint256, uint256)` | `src/TrancheController.sol:L430` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `<external>.setEmergencyAdmin(?)` | `src/TrancheFactory.sol:L99` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `<external>.setKeeper(?)` | `src/TrancheFactory.sol:L98` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `<external>.setPendingManagement(?)` | `src/TrancheFactory.sol:L100` |
| `TrancheFactory.newLockedTrancheStrategy(address, string, address, address, uint256, uint256)` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `src/TrancheFactory.sol:L73` |
| `TrancheFactory.newTrancheStrategy(address, string, address, address)` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `src/TrancheFactory.sol:L54` |
| `TrancheStrategy._deployFunds(uint256)` | `<ITrancheController>.depositFromTranche(?)` | `src/TrancheStrategy.sol:L90` |
| `TrancheStrategy._freeFunds(uint256)` | `<ITrancheController>.withdrawFromTranche(?)` | `src/TrancheStrategy.sol:L94` |
| `TrancheStrategy._harvestAndReport()` | `<ITrancheController>.realizeExcess(?)` | `src/TrancheStrategy.sol:L105` |
| `TrancheStrategy._harvestAndReport()` | `TrancheStrategy._strategyTotalAssets()` | `src/TrancheStrategy.sol:L106` |
| `TrancheStrategy._postDepositHook(uint256, uint256, address)` | `<IHook>.post_deposit(?)` | `src/TrancheStrategy.sol:L112` |
| `TrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `<IHook>.post_withdraw(?)` | `src/TrancheStrategy.sol:L119` |
| `TrancheStrategy._strategyTotalAssets()` | `<ITrancheController>.liveAssets(?)` | `src/TrancheStrategy.sol:L98` |
| `TrancheStrategy.availableDepositLimit(address)` | `<IHook>.depositCap(?)` | `src/TrancheStrategy.sol:L138` |
| `TrancheStrategy.availableDepositLimit(address)` | `<external>.min(?)` | `src/TrancheStrategy.sol:L138` |
| `TrancheStrategy.availableDepositLimit(address)` | `TrancheStrategy.availableDepositLimit(address)` | `src/TrancheStrategy.sol:L137` |
| `TrancheStrategy.availableWithdrawLimit(address)` | `<IHook>.withdrawCap(?)` | `src/TrancheStrategy.sol:L149` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `<external>.isPaused(?)` | `src/libraries/VaultV3WithdrawLimit.sol:L18` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `<external>.strategies(?)` | `src/libraries/VaultV3WithdrawLimit.sol:L31` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `<external>.totalIdle(?)` | `src/libraries/VaultV3WithdrawLimit.sol:L21` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `IReserveVault.balanceOf(address)` | `src/libraries/VaultV3WithdrawLimit.sol:L20` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `IReserveVault.convertToAssets(uint256)` | `src/libraries/VaultV3WithdrawLimit.sol:L20` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `VaultV3WithdrawLimit._assessShareOfUnrealisedLosses(IVault, address, uint256, uint256)` | `src/libraries/VaultV3WithdrawLimit.sol:L37` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `VaultV3WithdrawLimit._min(uint256, uint256)` | `src/libraries/VaultV3WithdrawLimit.sol:L36` |
| `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `VaultV3WithdrawLimit._strategyWithdrawLimit(IVault, address)` | `src/libraries/VaultV3WithdrawLimit.sol:L40` |
