# State Variables

- Scope files scanned: 15
- State variables listed: 38

| File | Contract | Line | State Variable | Type | Attributes |
|---|---|---:|---|---|---|
| `src/Hook.sol` | `Hook` | 67 | `Hook.CONTROLLER` | `ITrancheController` | `public, immutable` |
| `src/Hook.sol` | `Hook` | 77 | `Hook.open` | `bool` | `public` |
| `src/Hook.sol` | `Hook` | 81 | `Hook.allowed` | `mapping(address => bool)` | `public` |
| `src/Hook.sol` | `Hook` | 84 | `Hook.rateLimitWindow` | `uint256` | `public` |
| `src/Hook.sol` | `Hook` | 89 | `Hook.depositLimits` | `mapping(address => uint256)` | `public` |
| `src/Hook.sol` | `Hook` | 93 | `Hook.depositRateLimit` | `mapping(address => Bucket)` | `public` |
| `src/Hook.sol` | `Hook` | 96 | `Hook.withdrawRateLimit` | `mapping(address => Bucket)` | `public` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 47 | `LockedTrancheStrategy.MAX_COOLDOWN_DURATION` | `uint256` | `public, constant` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 50 | `LockedTrancheStrategy.MIN_WITHDRAWAL_WINDOW` | `uint256` | `public, constant` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 58 | `LockedTrancheStrategy.cooldownDuration` | `uint256` | `public` |
| `src/LockedTrancheStrategy.sol` | `LockedTrancheStrategy` | 63 | `LockedTrancheStrategy.withdrawalWindow` | `uint256` | `public` |
| `src/TrancheController.sol` | `TrancheController` | 96 | `TrancheController.MAX_BPS` | `uint256` | `internal, constant` |
| `src/TrancheController.sol` | `TrancheController` | 97 | `TrancheController.SECONDS_PER_YEAR` | `uint256` | `internal, constant` |
| `src/TrancheController.sol` | `TrancheController` | 104 | `TrancheController.ASSET` | `IERC20` | `public, immutable` |
| `src/TrancheController.sol` | `TrancheController` | 107 | `TrancheController.VAULT` | `IVault` | `public, immutable` |
| `src/TrancheController.sol` | `TrancheController` | 115 | `TrancheController.reserveVault` | `IERC4626` | `public` |
| `src/TrancheController.sol` | `TrancheController` | 118 | `TrancheController.reserveDepositInProgress` | `bool` | `public` |
| `src/TrancheController.sol` | `TrancheController` | 125 | `TrancheController.tranchesByPriority` | `address[]` | `public` |
| `src/TrancheController.sol` | `TrancheController` | 128 | `TrancheController.tranches` | `mapping(address => Tranche)` | `public` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 23 | `TrancheFactory.EMERGENCY_ADMIN` | `address` | `public, immutable` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 24 | `TrancheFactory.GOVERNANCE` | `address` | `public, immutable` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 26 | `TrancheFactory.management` | `address` | `public` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 27 | `TrancheFactory.performanceFeeRecipient` | `address` | `public` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 28 | `TrancheFactory.keeper` | `address` | `public` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 30 | `TrancheFactory.isDeployedTranche` | `mapping(address => bool)` | `public` |
| `src/TrancheFactory.sol` | `TrancheFactory` | 31 | `TrancheFactory.isDeployedLockedTranche` | `mapping(address => bool)` | `public` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 44 | `TrancheStrategy.CONTROLLER` | `ITrancheController` | `public, immutable` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 47 | `TrancheStrategy.GOVERNANCE` | `address` | `public, immutable` |
| `src/TrancheStrategy.sol` | `TrancheStrategy` | 54 | `TrancheStrategy.hook` | `IHook` | `public` |
| `src/libraries/VaultV3WithdrawLimit.sol` | `VaultV3WithdrawLimit` | 15 | `VaultV3WithdrawLimit.MAX_BPS` | `uint256` | `internal, constant` |
| `src/periphery/Authorized.sol` | `Authorized` | 20 | `Authorized.AUTHORIZER` | `IAuthorizer` | `public, immutable` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 49 | `Authorizer.PENDING_GOVERNANCE_ROLE` | `bytes32` | `public, constant` |
| `src/periphery/Authorizer.sol` | `Authorizer` | 50 | `Authorizer.PENDING_DEFAULT_ADMIN_ROLE` | `bytes32` | `public, constant` |
| `src/periphery/Keeper.sol` | `Keeper` | 12 | `Keeper.CONTROLLER` | `ITrancheController` | `public, immutable` |
| `src/periphery/Roles.sol` | `Roles` | 14 | `Roles.GOVERNANCE_ROLE` | `bytes32` | `public, constant` |
| `src/periphery/Roles.sol` | `Roles` | 15 | `Roles.MANAGEMENT_ROLE` | `bytes32` | `public, constant` |
| `src/periphery/Roles.sol` | `Roles` | 16 | `Roles.KEEPER_ROLE` | `bytes32` | `public, constant` |
| `src/periphery/Roles.sol` | `Roles` | 17 | `Roles.EMERGENCY_ROLE` | `bytes32` | `public, constant` |

## Per-Contract Counts

| Contract | State Variables |
|---|---:|
| `Hook` | 7 |
| `LockedTrancheStrategy` | 4 |
| `TrancheController` | 8 |
| `TrancheFactory` | 7 |
| `TrancheStrategy` | 3 |
| `IHook` | 0 |
| `IReserveVault` | 0 |
| `ITrancheController` | 0 |
| `ILockedTrancheStrategy` | 0 |
| `ITrancheStrategy` | 0 |
| `VaultV3WithdrawLimit` | 1 |
| `Authorized` | 1 |
| `Authorizer` | 2 |
| `EmergencyAdmin` | 0 |
| `Keeper` | 1 |
| `Roles` | 4 |
