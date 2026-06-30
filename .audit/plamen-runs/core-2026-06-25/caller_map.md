> **Status**: UNAVAILABLE: Slither unavailable; grep/parser fallback is approximate.
> **Source**: grep fallback
> **Generated**: 2026-06-25 11:44:28 UTC
| Callee | Caller | Call Site |
|---|---|---|
| `<IERC20>.balanceOf(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L577` |
| `<IERC20>.balanceOf(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L579` |
| `<IERC20>.balanceOf(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L432` |
| `<IERC20>.balanceOf(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L434` |
| `<IERC20>.forceApprove(?)` | `TrancheController.constructor(address, address, address)` | `src/TrancheController.sol:L150` |
| `<IERC20>.forceApprove(?)` | `TrancheController.fundReserve(uint256)` | `src/TrancheController.sol:L274` |
| `<IERC20>.safeTransfer(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L436` |
| `<IERC20>.safeTransferFrom(?)` | `TrancheController.depositFromTranche(uint256)` | `src/TrancheController.sol:L400` |
| `<IERC20>.safeTransferFrom(?)` | `TrancheController.fundReserve(uint256)` | `src/TrancheController.sol:L273` |
| `<IERC4626>.balanceOf(?)` | `TrancheController.reserveAssets()` | `src/TrancheController.sol:L341` |
| `<IERC4626>.balanceOf(?)` | `TrancheController.setReserveVault(address)` | `src/TrancheController.sol:L225` |
| `<IERC4626>.convertToAssets(?)` | `TrancheController.reserveAssets()` | `src/TrancheController.sol:L341` |
| `<IERC4626>.deposit(?)` | `TrancheController.fundReserve(uint256)` | `src/TrancheController.sol:L275` |
| `<IERC4626>.maxRedeem(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L575` |
| `<IERC4626>.previewWithdraw(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L575` |
| `<IERC4626>.redeem(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L578` |
| `<IHook>.depositCap(?)` | `TrancheStrategy.availableDepositLimit(address)` | `src/TrancheStrategy.sol:L138` |
| `<IHook>.post_deposit(?)` | `TrancheStrategy._postDepositHook(uint256, uint256, address)` | `src/TrancheStrategy.sol:L112` |
| `<IHook>.post_withdraw(?)` | `TrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `src/TrancheStrategy.sol:L119` |
| `<IHook>.withdrawCap(?)` | `TrancheStrategy.availableWithdrawLimit(address)` | `src/TrancheStrategy.sol:L149` |
| `<ITrancheController>.depositFromTranche(?)` | `TrancheStrategy._deployFunds(uint256)` | `src/TrancheStrategy.sol:L90` |
| `<ITrancheController>.getTranchesByPriority(?)` | `Keeper.settleAndReport()` | `src/periphery/Keeper.sol:L22` |
| `<ITrancheController>.liveAssets(?)` | `TrancheStrategy._strategyTotalAssets()` | `src/TrancheStrategy.sol:L98` |
| `<ITrancheController>.realizeExcess(?)` | `TrancheStrategy._harvestAndReport()` | `src/TrancheStrategy.sol:L105` |
| `<ITrancheController>.settle(?)` | `Keeper.settleAndReport()` | `src/periphery/Keeper.sol:L20` |
| `<ITrancheController>.vaultMaxWithdraw(?)` | `Hook.withdrawCap(address)` | `src/Hook.sol:L189` |
| `<ITrancheController>.withdrawFromTranche(?)` | `TrancheStrategy._freeFunds(uint256)` | `src/TrancheStrategy.sol:L94` |
| `<IVault>.balanceOf(?)` | `TrancheController.vaultAssets()` | `src/TrancheController.sol:L330` |
| `<IVault>.convertToAssets(?)` | `TrancheController.vaultAssets()` | `src/TrancheController.sol:L330` |
| `<IVault>.convertToAssets(?)` | `TrancheController.vaultMaxWithdraw()` | `src/TrancheController.sol:L335` |
| `<IVault>.deposit(?)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L583` |
| `<IVault>.deposit(?)` | `TrancheController.depositFromTranche(uint256)` | `src/TrancheController.sol:L401` |
| `<IVault>.maxRedeem(?)` | `TrancheController.vaultMaxWithdraw()` | `src/TrancheController.sol:L335` |
| `<IVault>.maxRedeem(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L430` |
| `<IVault>.previewWithdraw(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L430` |
| `<IVault>.redeem(?)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L433` |
| `<address>.push(?)` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L207` |
| `<external>._postWithdrawHook(?)` | `LockedTrancheStrategy._postWithdrawHook(uint256, uint256, address, address, uint256)` | `src/LockedTrancheStrategy.sol:L197` |
| `<external>.isPaused(?)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L18` |
| `<external>.isShutdown(?)` | `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `src/LockedTrancheStrategy.sol:L219` |
| `<external>.isShutdown(?)` | `LockedTrancheStrategy.availableWithdrawLimit(address)` | `src/LockedTrancheStrategy.sol:L133` |
| `<external>.maxWithdraw(?)` | `Hook.available_withdraw_limit(address, uint256, address[])` | `src/Hook.sol:L214` |
| `<external>.min(?)` | `TrancheStrategy.availableDepositLimit(address)` | `src/TrancheStrategy.sol:L138` |
| `<external>.setEmergencyAdmin(?)` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `src/TrancheFactory.sol:L99` |
| `<external>.setKeeper(?)` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `src/TrancheFactory.sol:L98` |
| `<external>.setPendingManagement(?)` | `TrancheFactory._configureStrategy(ITrancheStrategy)` | `src/TrancheFactory.sol:L100` |
| `<external>.strategies(?)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L31` |
| `<external>.totalIdle(?)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L21` |
| `<external>.withdrawCap(?)` | `LockedTrancheStrategy.availableWithdrawLimit(address)` | `src/LockedTrancheStrategy.sol:L131` |
| `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `Authorizer.grantRole(bytes32, address)` | `src/periphery/Authorizer.sol:L95` |
| `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `Authorizer.grantRole(bytes32, address)` | `src/periphery/Authorizer.sol:L99` |
| `Authorizer.grantRole(bytes32, address)` | `Authorizer._grantTwoStepRole(bytes32, address, bytes32)` | `src/periphery/Authorizer.sol:L121` |
| `Authorizer.grantRole(bytes32, address)` | `Authorizer.grantRole(bytes32, address)` | `src/periphery/Authorizer.sol:L108` |
| `Authorizer.hasRole(bytes32, address)` | `Authorizer.hasRole(bytes32, address)` | `src/periphery/Authorizer.sol:L83` |
| `Authorizer.hasRole(bytes32, address)` | `Authorizer.isAuthorized(bytes32, address)` | `src/periphery/Authorizer.sol:L77` |
| `Authorizer.hasRole(bytes32, address)` | `Authorizer.isAuthorized(bytes32, address)` | `src/periphery/Authorizer.sol:L77` |
| `Authorizer.hasRole(bytes32, address)` | `Authorizer.setRoleAdmin(bytes32, bytes32)` | `src/periphery/Authorizer.sol:L131` |
| `Hook._consume(Bucket, uint256)` | `Hook.post_deposit(address, address, uint256, uint256)` | `src/Hook.sol:L236` |
| `Hook._consume(Bucket, uint256)` | `Hook.post_withdraw(address, address, address, uint256, uint256)` | `src/Hook.sol:L250` |
| `Hook._depositLimitAvailable(uint256, uint256)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L301` |
| `Hook._min(uint256, uint256)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L299` |
| `Hook._min(uint256, uint256)` | `Hook.available_withdraw_limit(address, uint256, address[])` | `src/Hook.sol:L212` |
| `Hook._min(uint256, uint256)` | `Hook.depositCap(address)` | `src/Hook.sol:L180` |
| `Hook._min(uint256, uint256)` | `Hook.withdrawCap(address)` | `src/Hook.sol:L189` |
| `Hook._rateLimitAvailable(Bucket)` | `Hook._vaultDepositLimit(address)` | `src/Hook.sol:L300` |
| `Hook._rateLimitAvailable(Bucket)` | `Hook.available_withdraw_limit(address, uint256, address[])` | `src/Hook.sol:L213` |
| `Hook._rateLimitAvailable(Bucket)` | `Hook.withdrawCap(address)` | `src/Hook.sol:L189` |
| `Hook._vaultDepositLimit(address)` | `Hook.available_deposit_limit(address)` | `src/Hook.sol:L208` |
| `Hook._vaultDepositLimit(address)` | `Hook.depositCap(address)` | `src/Hook.sol:L180` |
| `Hook._vaultDepositLimit(address)` | `Hook.depositCap(address)` | `src/Hook.sol:L180` |
| `IReserveVault.balanceOf(address)` | `LockedTrancheStrategy._preTransferHook(address, address, uint256)` | `src/LockedTrancheStrategy.sol:L228` |
| `IReserveVault.balanceOf(address)` | `LockedTrancheStrategy.startCooldown(uint256)` | `src/LockedTrancheStrategy.sol:L160` |
| `IReserveVault.balanceOf(address)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L20` |
| `IReserveVault.convertToAssets(uint256)` | `LockedTrancheStrategy.availableWithdrawLimit(address)` | `src/LockedTrancheStrategy.sol:L144` |
| `IReserveVault.convertToAssets(uint256)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L20` |
| `ITrancheController.reserveDepositInProgress()` | `Hook.available_deposit_limit(address)` | `src/Hook.sol:L198` |
| `ITrancheController.reserveDepositInProgress()` | `Hook.post_deposit(address, address, uint256, uint256)` | `src/Hook.sol:L231` |
| `TrancheController._accrue(Tranche)` | `TrancheController.depositFromTranche(uint256)` | `src/TrancheController.sol:L396` |
| `TrancheController._accrue(Tranche)` | `TrancheController.realizeExcess()` | `src/TrancheController.sol:L449` |
| `TrancheController._accrue(Tranche)` | `TrancheController.setTrancheTargetBps(address, uint16)` | `src/TrancheController.sol:L238` |
| `TrancheController._accrue(Tranche)` | `TrancheController.settle()` | `src/TrancheController.sol:L490` |
| `TrancheController._accrue(Tranche)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L419` |
| `TrancheController._bpsToPerSecondWad(uint16)` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L194` |
| `TrancheController._bpsToPerSecondWad(uint16)` | `TrancheController.setTrancheTargetBps(address, uint16)` | `src/TrancheController.sol:L239` |
| `TrancheController._drawReserveToMain(uint256)` | `TrancheController.settle()` | `src/TrancheController.sol:L527` |
| `TrancheController._liveAssetsView(Tranche)` | `TrancheController._accrue(Tranche)` | `src/TrancheController.sol:L602` |
| `TrancheController._liveAssetsView(Tranche)` | `TrancheController.liveAssets(address)` | `src/TrancheController.sol:L319` |
| `TrancheController._liveAssetsView(Tranche)` | `TrancheController.totalClaims()` | `src/TrancheController.sol:L356` |
| `TrancheController._liveAssetsView(Tranche)` | `TrancheController.trancheCoverage(address)` | `src/TrancheController.sol:L372` |
| `TrancheController._min(uint256, uint256)` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L575` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.settle()` | `src/TrancheController.sol:L525` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.settle()` | `src/TrancheController.sol:L528` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.settle()` | `src/TrancheController.sol:L540` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.settle()` | `src/TrancheController.sol:L546` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.trancheCoverage(address)` | `src/TrancheController.sol:L373` |
| `TrancheController._min(uint256, uint256)` | `TrancheController.withdrawFromTranche(uint256)` | `src/TrancheController.sol:L430` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `TrancheController.registerTranche(address, uint16, uint16)` | `src/TrancheController.sol:L165` |
| `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `TrancheController.registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L182` |
| `TrancheController._totalExcessShareBpsExcluding(address)` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L192` |
| `TrancheController._totalExcessShareBpsExcluding(address)` | `TrancheController.setTrancheExcessShareBps(address, uint16)` | `src/TrancheController.sol:L248` |
| `TrancheController.backingAssets()` | `TrancheController.trancheCoverage(address)` | `src/TrancheController.sol:L366` |
| `TrancheController.reserveAssets()` | `TrancheController.backingAssets()` | `src/TrancheController.sol:L346` |
| `TrancheController.reserveAssets()` | `TrancheController.settle()` | `src/TrancheController.sol:L525` |
| `TrancheController.vaultAssets()` | `TrancheController.backingAssets()` | `src/TrancheController.sol:L346` |
| `TrancheController.vaultAssets()` | `TrancheController.settle()` | `src/TrancheController.sol:L495` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `TrancheFactory.newLockedTrancheStrategy(address, string, address, address, uint256, uint256)` | `src/TrancheFactory.sol:L73` |
| `TrancheFactory._configureStrategy(ITrancheStrategy)` | `TrancheFactory.newTrancheStrategy(address, string, address, address)` | `src/TrancheFactory.sol:L54` |
| `TrancheStrategy._strategyTotalAssets()` | `TrancheStrategy._harvestAndReport()` | `src/TrancheStrategy.sol:L106` |
| `TrancheStrategy.availableDepositLimit(address)` | `TrancheStrategy.availableDepositLimit(address)` | `src/TrancheStrategy.sol:L137` |
| `VaultV3WithdrawLimit._assessShareOfUnrealisedLosses(IVault, address, uint256, uint256)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L37` |
| `VaultV3WithdrawLimit._min(uint256, uint256)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L36` |
| `VaultV3WithdrawLimit._strategyWithdrawLimit(IVault, address)` | `VaultV3WithdrawLimit.maxWithdraw(IVault, address, uint256, address[])` | `src/libraries/VaultV3WithdrawLimit.sol:L40` |
