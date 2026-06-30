# Detected Patterns

Method: Plamen EVM phase-1 local pattern detection, run against `src/**` with `src/test/**` and `lib/**` excluded for the primary flag pass, then confirmed by source inspection to remove comment-only or dependency-only false positives.

## Detected Flags

| Flag | Detection | Evidence |
|---|---|---|
| `TEMPORAL` | Detected | `src/TrancheController.sol`: `Tranche.lastAccrual`, `targetRatePerSecondWad`, `_liveAssetsView`, `_accrue`, `_bpsToPerSecondWad`; `src/Hook.sol`: `rateLimitWindow`, `_rateLimitAvailable`, `_consume`; `src/LockedTrancheStrategy.sol`: `cooldownDuration`, `withdrawalWindow`, `availableWithdrawLimit`, `startCooldown` |
| `ERC4626` | Detected | `src/TrancheController.sol`: `IERC4626 reserveVault`, `setReserveVault`, `_depositIntoReserve`, `reserveAssets`, `_drawFromVault`, `_drawFromReserve`; `src/libraries/VaultV3WithdrawLimit.sol`: `maxWithdraw`; `src/interfaces/IReserveVault.sol` documents same-asset 4626 reserve behavior |
| `BALANCE_DEPENDENT` | Detected | `src/TrancheController.sol`: `vaultAssets()`, `reserveAssets()`, `_withdrawFromVault()` balance-diff accounting with `balanceBefore/received`, `_drawFromReserve()`; `src/libraries/VaultV3WithdrawLimit.sol`: `convertToAssets(_vault.balanceOf(_owner))`, strategy share-to-asset conversions; `src/LockedTrancheStrategy.sol`: `TokenizedStrategy.convertToAssets(cooldown.shares)` |
| `SEMI_TRUSTED_ROLE` | Detected | `src/TrancheController.sol`: governance/management/keeper-gated mutators including `registerTranche*`, `setReserveVault`, `setTrancheTargetBps`, `setTrancheExcessShareBps`, `unfreeze`, `withdrawReserve`, `settle`; `src/Hook.sol`: management-gated deposit/withdraw/rate-limit/open/allow-list setters; `src/periphery/Keeper.sol`: keeper-controlled `settleAndReport`; `src/periphery/EmergencyAdmin.sol`: emergency/management stop functions; `src/periphery/Authorizer.sol`: governance superuser bypass in `isAuthorized` |
| `SHARE_ALLOCATION` | Detected | `src/TrancheController.sol`: `excessShareBps`, `pendingExcess`, profit split across tranches inside `settle()`, reverse-order loss waterfall, `trancheCoverage()`; `src/LockedTrancheStrategy.sol`: cooldown bucket tracks specific cooled share amounts and decrements them on burn in `_postWithdrawHook()` |
| `MONETARY_PARAMETER` | Detected | `src/TrancheController.sol`: `MAX_BPS`, `SECONDS_PER_YEAR`, `targetRatePerSecondWad`, `_bpsToPerSecondWad`, `excessShareBps`; `src/Hook.sol`: `depositLimits`, per-window `rateLimit`, `rateLimitWindow`; `src/LockedTrancheStrategy.sol`: bounded `MAX_COOLDOWN_DURATION` and `MIN_WITHDRAWAL_WINDOW` |
| `NAMED_EXTERNAL_PROTOCOL` | Detected | Yearn V3 integration is explicit in `src/TrancheController.sol`, `src/Hook.sol`, `src/libraries/VaultV3WithdrawLimit.sol`, and `src/periphery/EmergencyAdmin.sol` via `@yearn-vaults/interfaces/IVault.sol`; Yearn tokenized-strategy/periphery bases are explicit in `src/TrancheStrategy.sol` and `src/LockedTrancheStrategy.sol` via `BaseHooks`, `BaseHealthCheck`, and `TokenizedStrategyLib` |
| `HAS_MULTI_CONTRACT` | Detected | Shared accounting and authority invariants span multiple in-scope contracts: `TrancheController.settle()/realizeExcess()/liveAssets()`, `Hook.depositCap()/withdrawCap()/available_withdraw_limit()`, `TrancheStrategy.available*Limit()` and `_harvestAndReport()`, `LockedTrancheStrategy.availableWithdrawLimit()` and cooldown lifecycle, `Keeper.settleAndReport()` |

## Why These Flags Matter For The Requested Focus Areas

### `TEMPORAL`

- `TrancheController` accrues tranche baselines from elapsed time, not discrete epochs. The key path is `lastAccrual -> dt -> baselineAssets * targetRatePerSecondWad`.
- `Hook` enforces rolling-rate windows with mutable `rateLimitWindow`, so settle/deposit/withdraw behavior depends on window rollover timing.
- `LockedTrancheStrategy` uses a two-boundary lifecycle (`cooldownEnd`, `windowEnd`) that directly gates whether cooled shares are withdrawable or stale.

### `ERC4626`

- The reserve is modeled as a same-asset 4626 wrapper, so tranche solvency depends on reserve share conversion behavior and synchronous redeemability assumptions.
- `VaultV3WithdrawLimit` mirrors Yearn V3 queue resolution and unrealized-loss handling rather than asking the vault for a single scalar max; this is a protocol-specific accounting dependency.
- `TrancheController` draws from both the main Yearn vault and the reserve vault using preview/redeem flows, so settle and withdraw correctness depends on both 4626 surfaces behaving as expected.

### `BALANCE_DEPENDENT`

- `vaultAssets()` and `reserveAssets()` are direct live conversions from current share balances, so external vault state changes feed immediately into tranche accounting.
- `_withdrawFromVault()` and `_drawFromReserve()` use pre/post token-balance diffs, which means the controller trusts actual received assets rather than nominal request amounts.
- `LockedTrancheStrategy.availableWithdrawLimit()` converts cooled shares to current asset value at read time, so cooldown redemptions are share-price sensitive.

### `SEMI_TRUSTED_ROLE`

- Governance can reshape waterfall economics (`setTrancheTargetBps`, `setTrancheExcessShareBps`, reserve routing) and can sweep reserve shares with `withdrawReserve`.
- Management controls the hook’s live throughput boundaries and deposit gating, which can materially change user flow availability without touching controller economics.
- Keepers control when settlement runs and, through `Keeper.settleAndReport()`, the exact settle-then-report ordering that realizes pending excess.

### `SHARE_ALLOCATION`

- Profit is not credited pro rata by raw vault ownership alone; it is routed by tranche priority, target accrual first, then `excessShareBps` for post-target excess.
- Losses run in reverse priority order and consume `pendingExcess` before `baselineAssets`, which changes how junior/senior holders share downside.
- In the locked tranche, cooled-share accounting is not an abstract flag: a concrete `shares` bucket is created, overwritten, partially burned, or deleted.

### `NAMED_EXTERNAL_PROTOCOL`

- The code is not just “vault-like”; it explicitly integrates with Yearn V3 vault hooks, Yearn tokenized-strategy delegatecall semantics, and Yearn-style ERC4626 share accounting.
- This creates a protocol-specific hazard surface around queue-based withdrawals, hook ordering, health-check clamping, and management role semantics inherited from Yearn bases.

### `HAS_MULTI_CONTRACT`

- The main economic invariant is spread across `TrancheController`, `Hook`, tranche strategies, and the keeper helper, not contained in a single contract.
- Examples of cross-contract coupling:
  - `Keeper.settleAndReport()` determines when `pendingExcess` becomes realizable through strategy `report()`.
  - `Hook.withdrawCap()` is bounded by `CONTROLLER.vaultMaxWithdraw()`, then `LockedTrancheStrategy.availableWithdrawLimit()` clamps that again by cooled shares.
  - `TrancheStrategy.availableDepositLimit()` and `Hook.depositCap()` both apply independent gates that must remain semantically aligned.

## Requested High-Priority Flags Not Detected In Primary Source Pass

| Flag | Status | Notes |
|---|---|---|
| `STORAGE_LAYOUT` | Not detected | No in-scope `src/**` proxy, upgradeable, diamond, `delegatecall`, `sstore`, `sload`, or inline `assembly {}` pattern. The Yearn base stack uses delegatecall/storage-slot patterns in dependencies, but the local primary-source scan excludes `lib/**`. |
| `MULTI_STEP_OPS` | Not detected | No in-scope public `depositFor/stakeFor/delegateTo/mintFor/withdrawFor/...` surface and no local `approve` + `multicall/batch/aggregate` pattern in `src/**`. |

## Other Flags Reviewed But Not Carried Forward

- `MIGRATION`: grep only hit comments around reserve sweep/migration context; no standalone migration code path or versioned initializer surface in `src/**`.
- `FLASH_LOAN`, `FLASH_LOAN_EXTERNAL`, `ORACLE`, `CROSS_CHAIN`, `CROSS_CHAIN_MSG`, `HAS_SIGNATURES`, `MULTI_TOKEN_STANDARD`, `OUTCOME_CALLBACK`: no qualifying primary-source matches in the in-scope source tree.
