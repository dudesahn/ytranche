# Constraint Variables

## Cross-Contract Variables And Formulas

| Variable / Formula | Contracts | Lines | Why It Matters |
|--------------------|-----------|-------|----------------|
| `baselineAssets` | `TrancheController`, observed by `TrancheStrategy.totalAssets` via `liveAssets()` | `src/TrancheController.sol:74`, `src/TrancheController.sol:316-320`, `src/TrancheController.sol:391-457` | source of tranche NAV, withdrawal debits, settlement claims |
| `pendingExcess` | `TrancheController`, realized during tranche `report()` | `src/TrancheController.sol:67`, `src/TrancheController.sol:324-325`, `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106` | creates settle/report split-state accounting |
| `targetRatePerSecondWad` | `TrancheController` | `src/TrancheController.sol:73`, `src/TrancheController.sol:234-242`, `src/TrancheController.sol:593-603`, `src/TrancheController.sol:618-619` | target accrual formula and freeze interaction |
| `excessShareBps` | `TrancheController` | `src/TrancheController.sol:72`, `src/TrancheController.sol:245-253`, `src/TrancheController.sol:501-514`, `src/TrancheController.sol:608-614` | profit-share allocation across tranches |
| `frozen` | `TrancheController`, operationally relevant to `TrancheStrategy` users | `src/TrancheController.sol:71`, `src/TrancheController.sol:256-264`, `src/TrancheController.sol:505-507`, `src/TrancheController.sol:552-557`, `src/TrancheController.sol:593-597` | halts target accrual after losses |
| `reserveDepositInProgress` | `TrancheController`, `Hook` | `src/TrancheController.sol:112`, `src/TrancheController.sol:581-584`, `src/Hook.sol:196-200`, `src/Hook.sol:235-240` | temporary bypass flag for reserve redeposit through main-vault hooks |
| `depositLimits[target]` | `Hook` | `src/Hook.sol:81`, `src/Hook.sol:118-123`, `src/Hook.sol:298-302` | aggregate ingress ceilings for tranches and main vault |
| `depositRateLimit[target]` | `Hook` | `src/Hook.sol:85`, `src/Hook.sol:134-139`, `src/Hook.sol:243`, `src/Hook.sol:298-302` | rolling ingress throttle keyed by caller |
| `withdrawRateLimit[target]` | `Hook` | `src/Hook.sol:88`, `src/Hook.sol:143-148`, `src/Hook.sol:189`, `src/Hook.sol:216-218`, `src/Hook.sol:258` | rolling egress throttle keyed by caller |
| `rateLimitWindow` | `Hook` | `src/Hook.sol:77`, `src/Hook.sol:110-111`, `src/Hook.sol:125-130`, `src/Hook.sol:267-284` | time basis for all bucket reset logic |
| `cooldownDuration` / `withdrawalWindow` | `LockedTrancheStrategy` | `src/LockedTrancheStrategy.sol:58-63`, `src/LockedTrancheStrategy.sol:107-119`, `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:163-164` | time-gates withdrawability and stale-window behavior |
| `cooldowns[user].shares` | `LockedTrancheStrategy` | `src/LockedTrancheStrategy.sol:69-75`, `src/LockedTrancheStrategy.sol:137-145`, `src/LockedTrancheStrategy.sol:166-169`, `src/LockedTrancheStrategy.sol:202-210`, `src/LockedTrancheStrategy.sol:223-231` | one-bucket cooldown accounting, share-to-asset conversion during exit |

## Shared Formulas

| Formula | Lines | Contracts Touching It | Notes |
|---------|-------|-----------------------|-------|
| `liveAssets = baselineAssets + baselineAssets * rate * dt / WAD` unless frozen | `src/TrancheController.sol:593-603` | controller, tranche strategy | core tranche NAV source |
| `profit share = excess * excessShareBps / MAX_BPS` | `src/TrancheController.sol:497-514` | controller, tranche report | un-realized until report |
| `withdraw sharesToRedeem = min(maxRedeem, previewWithdraw(amount))` | `src/TrancheController.sol:430-436` | controller, external vault | withdrawal loss realization path |
| `reserve draw sharesToRedeem = min(maxRedeem, previewWithdraw(amount))` | `src/TrancheController.sol:574-579` | controller, reserve vault | reserve rounding/liveness assumption |
| `cooldown withdraw cap = min(hook cap, convertToAssets(cooldown.shares))` | `src/LockedTrancheStrategy.sol:130-145` | locked tranche, hook | share price drift changes withdrawable assets during cooldown |

## Flags Supported By This File

- `HAS_MULTI_CONTRACT`: YES
- Reason: controller, hook, strategies, keeper, emergency admin, and authorizer share parameters and timing assumptions that must remain semantically aligned.
