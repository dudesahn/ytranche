# Event and Emit List - Recon Agent 3B

Scope: in-scope Solidity under `src/`, excluding tests/dependencies/generated output.

## Declared Events and Emit Sites
| Contract | Event | Emitting Function(s) | Evidence |
|---|---|---|---|
| `TrancheFactory` | `NewTrancheStrategy` | `newTrancheStrategy` | declared `src/TrancheFactory.sol:10-12`, emitted `:60` |
| `TrancheFactory` | `NewLockedTrancheStrategy` | `newLockedTrancheStrategy` | declared `src/TrancheFactory.sol:13-21`, emitted `:83-85` |
| `TrancheController` | `ReserveVaultSet` | `setReserveVault` | declared `src/TrancheController.sol:42`, emitted `:229` |
| `TrancheController` | `TrancheRegistered` | `_registerTrancheAt` via `registerTranche` / `registerTrancheAt` | declared `src/TrancheController.sol:43-45`, emitted `:213` |
| `TrancheController` | `TrancheTargetRateSet` | `setTrancheTargetBps` | declared `src/TrancheController.sol:46`, emitted `:241` |
| `TrancheController` | `TrancheExcessShareSet` | `setTrancheExcessShareBps` | declared `src/TrancheController.sol:47`, emitted `:252` |
| `TrancheController` | `TrancheFrozenSet` | `unfreeze`, loss branch in `settle` | declared `src/TrancheController.sol:48`, emitted `:263`, `:556` |
| `TrancheController` | `TrancheLoss` | loss branch in `settle` | declared `src/TrancheController.sol:49`, emitted `:557` |
| `TrancheController` | `ReserveFunded` | `fundReserve` | declared `src/TrancheController.sol:50`, emitted `:277` |
| `TrancheController` | `ReserveSwept` | `withdrawReserve` | declared `src/TrancheController.sol:51`, emitted `:288` |
| `TrancheController` | `Settled` | `settle` | declared `src/TrancheController.sol:52`, emitted `:562` |
| `TrancheController` | `ExcessRealized` | `realizeExcess` | declared `src/TrancheController.sol:53`, emitted `:457` |
| `Keeper` | `SettledAndReported` | `settleAndReport` | declared `src/periphery/Keeper.sol:10`, emitted `:28` |
| `LockedTrancheStrategy` | `CooldownDurationUpdated` | constructor, `setCooldownDuration` | declared `src/LockedTrancheStrategy.sol:37`, emitted `:99`, `:111` |
| `LockedTrancheStrategy` | `WithdrawalWindowUpdated` | constructor, `setWithdrawalWindow` | declared `src/LockedTrancheStrategy.sol:38`, emitted `:100`, `:118` |
| `LockedTrancheStrategy` | `CooldownStarted` | `startCooldown` | declared `src/LockedTrancheStrategy.sol:39`, emitted `:169` |
| `LockedTrancheStrategy` | `CooldownCancelled` | `cancelCooldown` | declared `src/LockedTrancheStrategy.sol:40`, emitted `:176` |
| `Hook` | `RateLimitWindowSet` | `setRateLimitWindow` | declared `src/Hook.sol:35`, emitted `:129` |
| `Hook` | `DepositLimitSet` | `setDepositLimit` | declared `src/Hook.sol:36`, emitted `:122` |
| `Hook` | `DepositRateLimitSet` | `setDepositRateLimit` | declared `src/Hook.sol:37`, emitted `:138` |
| `Hook` | `WithdrawRateLimitSet` | `setWithdrawRateLimit` | declared `src/Hook.sol:38`, emitted `:147` |
| `Hook` | `OpenSet` | `setOpen` | declared `src/Hook.sol:40`, emitted `:159` |
| `Hook` | `AllowedSet` | `setAllowed` | declared `src/Hook.sol:41`, emitted `:166` |
| `TrancheStrategy` | `SetHook` | `setHook` | declared `src/TrancheStrategy.sol:37`, emitted `:82` |
| `Authorizer` | inherited AccessControl events | `grantRole`, `_grantTwoStepRole`, `setRoleAdmin` through OpenZeppelin internals | local code `src/periphery/Authorizer.sol:93-137` |

## State-Changing Functions Without Clear Local Events
| Contract | Function | State / External Effect | Event Gap |
|---|---|---|---|
| `TrancheFactory` | `setAddresses` | Updates `management`, `performanceFeeRecipient`, and `keeper`. | No local event. |
| `TrancheController` | `depositFromTranche` | Accrues and increases tranche baseline, pulls asset, deposits to Yearn vault. | No local event; inherited strategy/vault events may exist. |
| `TrancheController` | `withdrawFromTranche` | Accrues/debits baseline, redeems from Yearn, transfers received assets. | No local event; inherited strategy/vault events may exist. |
| `TrancheController` | `settle` profit branch | Adds `pendingExcess`; clears `frozen` flags. | Emits `Settled`; no per-tranche profit event and no `TrancheFrozenSet(false)` for auto-unfreeze. |
| `TrancheController` | `_drawReserveToMain` | Toggles `reserveDepositInProgress`, redeems reserve, deposits to main vault. | Internal; no direct reserve-draw event. |
| `Hook` | `post_deposit` | Consumes `depositRateLimit[msg.sender]` bucket. | No event for bucket consumption. |
| `Hook` | `post_withdraw` | Consumes `withdrawRateLimit[msg.sender]` bucket. | No event for bucket consumption. |
| `LockedTrancheStrategy` | `_postWithdrawHook` | Reduces/deletes cooldown shares after redeem. | No event for partial/complete cooldown bucket consumption. |
| `EmergencyAdmin` | `pauseVault`, `shutdownVault`, `shutdownStrategy`, `emergencyWithdraw`, `zeroMaxDebtForStrategy` | External Yearn target mutations. | No local events; target events assumed. |

## Event Coverage Notes
- Total locally declared events in scoped production code: 24, excluding inherited OpenZeppelin/Yearn events.
- Event volume exceeds the optional `EVENT_CORRECTNESS` threshold; emit parameter accuracy and monitoring completeness should be reviewed.
- `MISSING_EVENT` flag is set due to `TrancheFactory.setAddresses` and several state-changing helper paths with no local event.
