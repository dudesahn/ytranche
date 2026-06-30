# Entry Points

State-changing entry points in scoped production contracts. Inherited Yearn TokenizedStrategy ERC4626 functions are user-facing and are included as a flow row because they reach tranche hooks.

| Contract | Function | File:Line | Access | Classification |
|---|---:|---|---|---|
| `TrancheController` | `registerTranche` | `src/TrancheController.sol:164` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `registerTrancheAt` | `src/TrancheController.sol:181` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `setReserveVault` | `src/TrancheController.sol:220` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `setTrancheTargetBps` | `src/TrancheController.sol:234` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `setTrancheExcessShareBps` | `src/TrancheController.sol:245` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `unfreeze` | `src/TrancheController.sol:256` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `TrancheController` | `fundReserve` | `src/TrancheController.sol:271` | any asset holder with approval | Public (Unrestricted) |
| `TrancheController` | `withdrawReserve` | `src/TrancheController.sol:284` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| `TrancheController` | `depositFromTranche` | `src/TrancheController.sol:391` | registered tranche only | Contract-Only |
| `TrancheController` | `withdrawFromTranche` | `src/TrancheController.sol:413` | registered tranche only | Contract-Only |
| `TrancheController` | `realizeExcess` | `src/TrancheController.sol:447` | registered tranche only | Contract-Only |
| `TrancheController` | `settle` | `src/TrancheController.sol:482` | `isAuthorized(KEEPER_ROLE)` | Role-Restricted |
| `TrancheStrategy` | `setHook` | `src/TrancheStrategy.sol:77` | immutable `GOVERNANCE` address | Review Required |
| `TrancheStrategy` | inherited `deposit/mint/withdraw/redeem/report` | inherited via Yearn TokenizedStrategy | users/keepers/management depending function | Public / Role-Restricted |
| `LockedTrancheStrategy` | `setCooldownDuration` | `src/LockedTrancheStrategy.sol:107` | inherited `onlyManagement` | Role-Restricted |
| `LockedTrancheStrategy` | `setWithdrawalWindow` | `src/LockedTrancheStrategy.sol:114` | inherited `onlyManagement` | Role-Restricted |
| `LockedTrancheStrategy` | `startCooldown` | `src/LockedTrancheStrategy.sol:156` | shareholder with balance | Public (Unrestricted) |
| `LockedTrancheStrategy` | `cancelCooldown` | `src/LockedTrancheStrategy.sol:173` | user with active cooldown | Public (Unrestricted) |
| `Hook` | `setDepositLimit` | `src/Hook.sol:118` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `setRateLimitWindow` | `src/Hook.sol:125` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `setDepositRateLimit` | `src/Hook.sol:134` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `setWithdrawRateLimit` | `src/Hook.sol:143` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `setOpen` | `src/Hook.sol:156` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `setAllowed` | `src/Hook.sol:163` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `Hook` | `post_deposit` | `src/Hook.sol:227` | callable by anyone; bucket keyed by `msg.sender` | Review Required |
| `Hook` | `post_withdraw` | `src/Hook.sol:249` | callable by anyone; bucket keyed by `msg.sender` | Review Required |
| `Authorizer` | `grantRole` | `src/periphery/Authorizer.sol:93` | AccessControl admin chain | Review Required |
| `Authorizer` | `setRoleAdmin` | `src/periphery/Authorizer.sol:130` | strict default admin | Admin-Only |
| `Authorizer` | `renounceRole` | `src/periphery/Authorizer.sol:142` | always reverts | Admin-Only |
| `EmergencyAdmin` | `pauseVault` | `src/periphery/EmergencyAdmin.sol:34` | `isAuthorized(EMERGENCY_ROLE)` | Role-Restricted |
| `EmergencyAdmin` | `shutdownVault` | `src/periphery/EmergencyAdmin.sol:40` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `EmergencyAdmin` | `shutdownStrategy` | `src/periphery/EmergencyAdmin.sol:45` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| `EmergencyAdmin` | `emergencyWithdraw` | `src/periphery/EmergencyAdmin.sol:51` | `isAuthorized(EMERGENCY_ROLE)` | Role-Restricted |
| `EmergencyAdmin` | `zeroMaxDebtForStrategy` | `src/periphery/EmergencyAdmin.sol:57` | `isAuthorized(EMERGENCY_ROLE)` | Role-Restricted |
| `Keeper` | `settleAndReport` | `src/periphery/Keeper.sol:19` | `isAuthorized(KEEPER_ROLE)` | Role-Restricted |
| `TrancheFactory` | `newTrancheStrategy` | `src/TrancheFactory.sol:50` | anyone | Public (Unrestricted) |
| `TrancheFactory` | `newLockedTrancheStrategy` | `src/TrancheFactory.sol:64` | anyone | Public (Unrestricted) |
| `TrancheFactory` | `setAddresses` | `src/TrancheFactory.sol:89` | current factory `management` | Admin-Only |

Primary unrestricted surfaces are user ERC4626 flows, reserve funding, cooldown start/cancel, and factory deployments. Primary review-required surfaces are `Authorizer.grantRole`, immutable tranche `setHook`, and hook post-flow functions that trust `msg.sender` keying rather than explicit caller allowlists.
