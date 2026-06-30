> **Status**: UNAVAILABLE: Slither unavailable; grep/parser fallback is approximate.
> **Source**: grep fallback
> **Generated**: 2026-06-25 11:44:28 UTC
| State Variable | Writer Function | Write Site | Access |
|---|---|---|---|
| `Authorized.AUTHORIZER` | `Authorized.constructor(address)` | `src/periphery/Authorized.sol:L24` | `set` |
| `Hook.CONTROLLER` | `Hook.constructor(address, address)` | `src/Hook.sol:L109` | `set` |
| `Hook.allowed` | `Hook.setAllowed(address, bool)` | `src/Hook.sol:L164` | `set` |
| `Hook.depositLimits` | `Hook.setDepositLimit(address, uint256)` | `src/Hook.sol:L120` | `set` |
| `Hook.open` | `Hook.setOpen(bool)` | `src/Hook.sol:L157` | `set` |
| `Hook.rateLimitWindow` | `Hook.constructor(address, address)` | `src/Hook.sol:L111` | `set` |
| `Hook.rateLimitWindow` | `Hook.setRateLimitWindow(uint256)` | `src/Hook.sol:L127` | `set` |
| `Keeper.CONTROLLER` | `Keeper.constructor(address, address)` | `src/periphery/Keeper.sol:L16` | `set` |
| `LockedTrancheStrategy.cooldownDuration` | `LockedTrancheStrategy.constructor(address, string, address, address, address, uint256, uint256)` | `src/LockedTrancheStrategy.sol:L89` | `set` |
| `LockedTrancheStrategy.cooldownDuration` | `LockedTrancheStrategy.setCooldownDuration(uint256)` | `src/LockedTrancheStrategy.sol:L109` | `set` |
| `LockedTrancheStrategy.withdrawalWindow` | `LockedTrancheStrategy.constructor(address, string, address, address, address, uint256, uint256)` | `src/LockedTrancheStrategy.sol:L90` | `set` |
| `LockedTrancheStrategy.withdrawalWindow` | `LockedTrancheStrategy.setWithdrawalWindow(uint256)` | `src/LockedTrancheStrategy.sol:L116` | `set` |
| `TrancheController.ASSET` | `TrancheController.constructor(address, address, address)` | `src/TrancheController.sol:L145` | `set` |
| `TrancheController.VAULT` | `TrancheController.constructor(address, address, address)` | `src/TrancheController.sol:L146` | `set` |
| `TrancheController.reserveDepositInProgress` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L582` | `set` |
| `TrancheController.reserveDepositInProgress` | `TrancheController._drawReserveToMain(uint256)` | `src/TrancheController.sol:L584` | `set` |
| `TrancheController.reserveVault` | `TrancheController.setReserveVault(address)` | `src/TrancheController.sol:L227` | `set` |
| `TrancheController.tranches` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L195` | `set` |
| `TrancheController.tranchesByPriority` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L207` | `push/pop` |
| `TrancheController.tranchesByPriority` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L209` | `set` |
| `TrancheController.tranchesByPriority` | `TrancheController._registerTrancheAt(address, uint16, uint16, uint256)` | `src/TrancheController.sol:L211` | `set` |
| `TrancheFactory.EMERGENCY_ADMIN` | `TrancheFactory.constructor(address, address, address, address, address)` | `src/TrancheFactory.sol:L40` | `set` |
| `TrancheFactory.GOVERNANCE` | `TrancheFactory.constructor(address, address, address, address, address)` | `src/TrancheFactory.sol:L41` | `set` |
| `TrancheFactory.isDeployedLockedTranche` | `TrancheFactory.newLockedTrancheStrategy(address, string, address, address, uint256, uint256)` | `src/TrancheFactory.sol:L74` | `set` |
| `TrancheFactory.isDeployedTranche` | `TrancheFactory.newTrancheStrategy(address, string, address, address)` | `src/TrancheFactory.sol:L55` | `set` |
| `TrancheFactory.keeper` | `TrancheFactory.constructor(address, address, address, address, address)` | `src/TrancheFactory.sol:L39` | `set` |
| `TrancheFactory.keeper` | `TrancheFactory.setAddresses(address, address, address)` | `src/TrancheFactory.sol:L94` | `set` |
| `TrancheFactory.management` | `TrancheFactory.constructor(address, address, address, address, address)` | `src/TrancheFactory.sol:L37` | `set` |
| `TrancheFactory.management` | `TrancheFactory.setAddresses(address, address, address)` | `src/TrancheFactory.sol:L92` | `set` |
| `TrancheFactory.performanceFeeRecipient` | `TrancheFactory.constructor(address, address, address, address, address)` | `src/TrancheFactory.sol:L38` | `set` |
| `TrancheFactory.performanceFeeRecipient` | `TrancheFactory.setAddresses(address, address, address)` | `src/TrancheFactory.sol:L93` | `set` |
| `TrancheStrategy.CONTROLLER` | `TrancheStrategy.constructor(address, string, address, address, address)` | `src/TrancheStrategy.sol:L62` | `set` |
| `TrancheStrategy.GOVERNANCE` | `TrancheStrategy.constructor(address, string, address, address, address)` | `src/TrancheStrategy.sol:L63` | `set` |
| `TrancheStrategy.hook` | `TrancheStrategy.constructor(address, string, address, address, address)` | `src/TrancheStrategy.sol:L64` | `set` |
| `TrancheStrategy.hook` | `TrancheStrategy.setHook(address)` | `src/TrancheStrategy.sol:L80` | `set` |
