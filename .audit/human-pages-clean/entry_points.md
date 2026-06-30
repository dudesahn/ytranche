# Human Pages Clean-Room Entry Points

Only state-changing production entry points are listed below. Views, interfaces, and library helpers are excluded.

## Public / unrestricted

| Contract | Function | File:Line | Notes |
| --- | --- | --- | --- |
| `TrancheController` | `fundReserve(uint256)` | `src/TrancheController.sol:271` | Pulls underlying from caller into reserve vault. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `deposit(uint256,address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:518` | User entry; capped by tranche/main-vault hook limits. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `mint(uint256,address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:552` | User entry; same surface as deposit. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `withdraw(uint256,address,address[,uint256])` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:598` | User exit; bounded by hook withdraw cap and `maxLoss`. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `redeem(uint256,address,address[,uint256])` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:650` | User exit; same risk surface as withdraw. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `transfer(address,uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2017` | Locked variant forbids transferring cooled shares. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `transferFrom(address,address,uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2105` | Same notes as transfer. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `approve(address,uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2072` | ERC-20 allowance surface. |
| `TrancheStrategy` / `LockedTrancheStrategy` | `permit(...)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2293` | EIP-2612 permit surface. |
| `LockedTrancheStrategy` | `startCooldown(uint256)` | `src/LockedTrancheStrategy.sol:156` | Creates/overwrites one cooldown bucket. |
| `LockedTrancheStrategy` | `cancelCooldown()` | `src/LockedTrancheStrategy.sol:173` | Clears caller cooldown state. |
| `Hook` | `post_deposit(address,address,uint256,uint256)` | `src/Hook.sol:227` | Public, but only consumes caller bucket. |
| `Hook` | `post_withdraw(address,address,address,uint256,uint256)` | `src/Hook.sol:249` | Public, but only consumes caller bucket. |
| `TrancheFactory` | `newTrancheStrategy(address,string,address,address)` | `src/TrancheFactory.sol:50` | Permissionless deployment surface. |
| `TrancheFactory` | `newLockedTrancheStrategy(address,string,address,address,uint256,uint256)` | `src/TrancheFactory.sol:64` | Permissionless deployment surface. |

## Role-restricted

| Contract | Function | File:Line | Access |
| --- | --- | --- | --- |
| `TrancheController` | `registerTranche(address,uint16,uint16)` | `src/TrancheController.sol:164` | governance |
| `TrancheController` | `registerTrancheAt(address,uint16,uint16,uint256)` | `src/TrancheController.sol:181` | governance |
| `TrancheController` | `setReserveVault(address)` | `src/TrancheController.sol:220` | governance |
| `TrancheController` | `setTrancheTargetBps(address,uint16)` | `src/TrancheController.sol:234` | governance |
| `TrancheController` | `setTrancheExcessShareBps(address,uint16)` | `src/TrancheController.sol:245` | governance |
| `TrancheController` | `unfreeze(address)` | `src/TrancheController.sol:256` | management |
| `TrancheController` | `withdrawReserve(uint256,address)` | `src/TrancheController.sol:284` | governance |
| `TrancheController` | `settle()` | `src/TrancheController.sol:482` | keeper |
| `TrancheStrategy` | `setHook(address)` | `src/TrancheStrategy.sol:77` | immutable tranche governance |
| `LockedTrancheStrategy` | `setCooldownDuration(uint256)` | `src/LockedTrancheStrategy.sol:107` | strategy management |
| `LockedTrancheStrategy` | `setWithdrawalWindow(uint256)` | `src/LockedTrancheStrategy.sol:114` | strategy management |
| `Hook` | `setDepositLimit(address,uint256)` | `src/Hook.sol:118` | management |
| `Hook` | `setRateLimitWindow(uint256)` | `src/Hook.sol:125` | management |
| `Hook` | `setDepositRateLimit(address,uint128)` | `src/Hook.sol:134` | management |
| `Hook` | `setWithdrawRateLimit(address,uint128)` | `src/Hook.sol:143` | management |
| `Hook` | `setOpen(bool)` | `src/Hook.sol:156` | management |
| `Hook` | `setAllowed(address,bool)` | `src/Hook.sol:163` | management |
| `Authorizer` | `grantRole(bytes32,address)` | `src/periphery/Authorizer.sol:93` | role admin / pending core role |
| `Authorizer` | `revokeRole(bytes32,address)` | `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160` | role admin |
| `Authorizer` | `setRoleAdmin(bytes32,bytes32)` | `src/periphery/Authorizer.sol:130` | default admin |
| `EmergencyAdmin` | `pauseVault(address)` | `src/periphery/EmergencyAdmin.sol:34` | emergency |
| `EmergencyAdmin` | `shutdownVault(address)` | `src/periphery/EmergencyAdmin.sol:40` | management |
| `EmergencyAdmin` | `shutdownStrategy(address)` | `src/periphery/EmergencyAdmin.sol:45` | management |
| `EmergencyAdmin` | `emergencyWithdraw(address,uint256)` | `src/periphery/EmergencyAdmin.sol:51` | emergency |
| `EmergencyAdmin` | `zeroMaxDebtForStrategy(address,address)` | `src/periphery/EmergencyAdmin.sol:57` | emergency |
| `Keeper` | `settleAndReport()` | `src/periphery/Keeper.sol:19` | keeper |
| `TrancheFactory` | `setAddresses(address,address,address)` | `src/TrancheFactory.sol:89` | factory management |

## Contract-only

| Contract | Function | File:Line | Gate |
| --- | --- | --- | --- |
| `TrancheController` | `depositFromTranche(uint256)` | `src/TrancheController.sol:391` | `onlyTranche` |
| `TrancheController` | `withdrawFromTranche(uint256)` | `src/TrancheController.sol:413` | `onlyTranche` |
| `TrancheController` | `realizeExcess()` | `src/TrancheController.sol:447` | `onlyTranche` |

## Entry points most relevant to the confirmed findings

- `Authorizer.grantRole()` / `_grantTwoStepRole()` for core role handoff drift
- `TrancheStrategy.setHook()` for immutable governance drift
- `TrancheController.withdrawFromTranche()` plus `settle()` for pre-settlement loss exits
- `TrancheController.settle()` plus tranche `report()` for pending-excess capture
- `TrancheFactory.new*()` for unnormalized factory deployments
- `TrancheController.setReserveVault()` plus `_drawReserveToMain()` for reserve-adapter liveness risk
