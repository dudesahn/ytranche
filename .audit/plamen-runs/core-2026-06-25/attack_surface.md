# Attack Surface

## Scope Summary

- In-scope contracts: `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, `Hook`, `TrancheFactory`, `Authorizer`, `EmergencyAdmin`, `Keeper`
- Primary state machine: tranche deposits/withdrawals route through `TrancheController`, while profit/loss only moves during `settle()` and tranche `report()`/`realizeExcess()` (`src/TrancheController.sol:391-457`, `src/TrancheController.sol:482-586`, `src/TrancheStrategy.sol:101-106`)
- Focused risk areas from code shape:
  - waterfall accounting split across `settle()` and `realizeExcess()`
  - Yearn V3 withdraw-limit mirroring and queue-loss assumptions
  - reserve ERC4626 draw/redeposit path
  - cooldown share lifecycle in `LockedTrancheStrategy`
  - hook bucket keying by `msg.sender`
  - governance/management/keeper/emergency/default-admin boundary overlap

## External Dependencies

| Dependency | Local Touchpoints | Nature | Verification Status | Downstream Implication |
|----------|-------------------|--------|---------------------|------------------------|
| Underlying ERC20 asset | `TrancheController.ASSET`, reserve funding, tranche routing (`src/TrancheController.sol:99`, `src/TrancheController.sol:271-277`, `src/TrancheController.sol:400-436`) | underlying accounting asset; transfer-return-value token | UNVERIFIED | Transfer semantics are assumed SafeERC20-compatible; fee-on-transfer/rebasing/non-standard return behavior cannot be ruled out from local code alone. |
| Yearn V3 main vault (`IVault`) | controller deposit/redeem/NAV, hook main-vault caps, emergency admin (`src/TrancheController.sol:103`, `src/TrancheController.sol:329-335`, `src/Hook.sol:60`, `src/Hook.sol:196-219`, `src/periphery/EmergencyAdmin.sol:34-59`) | ERC4626-like receipt token plus queue-based multi-strategy vault | UNVERIFIED | Waterfall solvency, withdraw capacity, shutdown semantics, hook ordering, and `convertToAssets/maxRedeem/previewWithdraw` behavior are treated as trustworthy inputs. Findings involving queue losses or paused/shutdown behavior cannot be fully refuted from local code. |
| Yearn strategy queue behind the main vault (`IStrategy`) | withdraw-limit mirror library (`src/libraries/VaultV3WithdrawLimit.sol:17-98`) | external receipt-token strategies with independent withdraw constraints | UNVERIFIED | `Hook.available_withdraw_limit()` inherits all queue ordering, activation, unrealized loss, and `maxRedeem` assumptions; mismatch vs production Yearn revision can skew tranche exit caps. |
| Optional reserve vault (`IERC4626` / `IReserveVault`) | reserve funding, reserve accounting, reserve draw into main vault (`src/TrancheController.sol:220-289`, `src/TrancheController.sol:339-346`, `src/TrancheController.sol:574-586`) | same-asset ERC4626 receipt token | UNVERIFIED | Reserve coverage depends on same-asset behavior plus `previewWithdraw/maxRedeem/redeem/convertToAssets` rounding and liveness. If reserve semantics differ, loss absorption order remains local but realized reserve support can shrink or revert. |
| Tokenized Strategy / BaseHooks / BaseHealthCheck | tranche user-facing deposit/mint/withdraw/redeem/report/role surfaces (`src/TrancheStrategy.sol:30-158`, `src/LockedTrancheStrategy.sol:130-232`, `src/TrancheFactory.sol:97-100`) | inherited ERC4626 share token, management handoff, keeper/emergency plumbing | UNVERIFIED | Critical user entry points, share accounting, report timing, transfer hooks, and inherited event surfaces are out of scope locally; local contracts assume those internals call overrides in the expected order. |
| OpenZeppelin access/token helpers | `SafeERC20`, `IERC4626`, `AccessControlEnumerable` (`src/TrancheController.sol:4-6`, `src/periphery/Authorizer.sol:4-6`) | library / standards dependency | VERIFIED BY INTERFACE ONLY | Core behavior is standard, but only interface/library usage is locally visible; no repo-specific risk unless assumptions are misapplied. |

## Interaction Points

| Surface | Caller | Callee | Side Effects | State Coupling |
|--------|--------|--------|--------------|----------------|
| Tranche deposit route | inherited tranche deposit/mint | `TrancheStrategy._deployFunds()` -> `TrancheController.depositFromTranche()` -> `VAULT.deposit()` (`src/TrancheStrategy.sol:89-90`, `src/TrancheController.sol:391-402`) | baseline accrual/write, underlying transfer, main-vault share mint | couples tranche baseline to external vault shares and hook deposit buckets |
| Tranche withdraw route | inherited tranche withdraw/redeem | `TrancheStrategy._freeFunds()` -> `TrancheController.withdrawFromTranche()` -> `VAULT.redeem()` (`src/TrancheStrategy.sol:93-94`, `src/TrancheController.sol:413-436`) | baseline debit before external redeem, asset transfer back to strategy | couples user exits to Yearn deliverable assets and preview math |
| Profit realization route | keeper / inherited report | `Keeper.settleAndReport()` -> `settle()` -> tranche `report()` -> `realizeExcess()` (`src/periphery/Keeper.sol:19-28`, `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`) | moves pending excess into baseline only during report | `[ELEVATE]` ordering-sensitive split state machine between controller and inherited strategy reports |
| Reserve funding | permissionless funder | `fundReserve()` -> reserve `deposit()` (`src/TrancheController.sol:271-277`) | controller accumulates reserve-vault shares | reserve is externalized capital but only used later during settlement |
| Reserve draw path | keeper settle loss path | `_drawReserveToMain()` -> reserve `redeem()` -> main-vault `deposit()` (`src/TrancheController.sol:523-528`, `src/TrancheController.sol:574-586`) | toggles `reserveDepositInProgress`, consumes reserve shares, mints main-vault shares | `[ELEVATE]` settlement depends on two external ERC4626 surfaces and a temporary hook bypass flag |
| Hook deposit gating | main vault or tranche strategy | `available_deposit_limit()` / `post_deposit()` (`src/Hook.sol:196-244`) | enforces/runs per-target rate buckets keyed by `msg.sender` | `[ELEVATE]` correctness depends on caller identity matching intended bucket semantics |
| Hook withdraw gating | main vault or tranche strategy | `available_withdraw_limit()` / `post_withdraw()` (`src/Hook.sol:211-259`) | mirrors queue-based max withdraw, consumes withdraw buckets | couples all exits to library assumptions about Yearn queue behavior |
| Cooldown lifecycle | locked tranche holder | `startCooldown()` / withdraw path / transfer path (`src/LockedTrancheStrategy.sol:156-176`, `src/LockedTrancheStrategy.sol:196-232`) | writes one overwriteable bucket, burns down shares on withdrawal, blocks transfers | `[ELEVATE]` time-windowed share state is separate from controller NAV state |
| Emergency surface | emergency/management | external vault or strategy (`src/periphery/EmergencyAdmin.sol:34-59`) | pauses/shuts down/withdraws/zeros max debt on arbitrary named targets | authority effect depends on off-contract Yearn role assignments |
| Factory deployment | permissionless caller | deploys new tranche strategy then configures inherited roles (`src/TrancheFactory.sol:50-87`, `src/TrancheFactory.sol:97-100`) | marks deployment flags and seeds keeper/emergency/pending management | creates non-canonical tranche instances until governance registers them |

## Token Nature And Return-Value Notes

| Token / Share Type | Where Used | Nature | Return-Value / Behavior Assumption |
|-------------------|------------|--------|------------------------------------|
| Underlying asset | controller, reserve funding, tranche strategy | canonical asset shared by all tranches | SafeERC20 treats missing/boolean returns as standard-compatible; no local normalization for transfer-tax/rebasing tokens |
| Main-vault shares | held by controller | Yearn V3 vault receipt token | NAV derived by `convertToAssets(balanceOf(controller))`; withdraw capacity derived by `maxRedeem` and `previewWithdraw` |
| Reserve-vault shares | held by controller | optional ERC4626 receipt token | reserve asset value derived by `convertToAssets(balanceOf(controller))`; draw path assumes share-exact redeem prevents rounding-induced revert |
| Tranche shares | held by users | inherited TokenizedStrategy share token | locked-tranche cooldown records shares, then converts via `convertToAssets()` at exit time; cooled shares remain economically active before burn |

## Side Effects And State Coupling

### Waterfall Accounting

- `settle()` first accrues each tranche, then measures `vaultAssets()` against `baselineAssets + pendingExcess` (`src/TrancheController.sol:488-496`)
- Profit path writes only `pendingExcess`, not live NAV (`src/TrancheController.sol:497-519`)
- `TrancheStrategy._harvestAndReport()` realizes excess only when inherited strategy reporting runs (`src/TrancheStrategy.sol:101-106`)
- Downstream implication: profit visibility is intentionally delayed across two components; stale or skipped reporting leaves controller and strategy-level economic views temporarily divergent.

### Loss And Freeze Semantics

- Loss path draws reserve first, then debits junior-to-senior `pendingExcess` before `baselineAssets` (`src/TrancheController.sol:519-559`)
- Any absorbed loss freezes future target accrual until manual `unfreeze()` or profitable settle (`src/TrancheController.sol:256-264`, `src/TrancheController.sol:505-507`, `src/TrancheController.sol:552-557`)
- Downstream implication: freeze state is accounting-critical and management can clear it independent of profit realization timing.

### Yearn Withdraw-Limit Mirroring

- Tranche withdraw caps use `CONTROLLER.vaultMaxWithdraw()` (`src/Hook.sol:183-189`)
- Main-vault direct withdraw caps use `VaultV3WithdrawLimit.maxWithdraw()` over the strategy queue (`src/Hook.sol:211-219`, `src/libraries/VaultV3WithdrawLimit.sol:17-98`)
- Downstream implication: the protocol has two different Yearn withdraw-cap views, both dependent on external queue semantics.

### Hook Bucket Keying

- `post_deposit()` and `post_withdraw()` consume buckets at `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` (`src/Hook.sol:227-259`)
- For tranche-local flows, `msg.sender` is the tranche; for main-vault flows, `msg.sender` is the vault
- `[ELEVATE]` Any unexpected intermediate caller or inherited hook-order difference shifts which bucket is consumed without touching controller state.

### Cooldown Share Lifecycle

- `startCooldown()` overwrites prior bucket with current share amount (`src/LockedTrancheStrategy.sol:156-169`)
- `availableWithdrawLimit()` gates by time window and current `convertToAssets(cooldown.shares)` (`src/LockedTrancheStrategy.sol:130-145`)
- `_postWithdrawHook()` partially or fully burns the bucket after withdrawal (`src/LockedTrancheStrategy.sol:196-210`)
- `_preTransferHook()` blocks transfer of shares currently reserved by cooldown (`src/LockedTrancheStrategy.sol:214-231`)
- `[ELEVATE]` Cooldown state is share-denominated while controller accounting is asset-denominated, so any share-price movement during cooldown changes withdrawable assets without changing cooldown share count.

## Token Flow Matrix

| Flow | Source | Intermediate | Destination | Token / Unit | Local State Writes | External Preconditions |
|------|--------|--------------|-------------|--------------|--------------------|------------------------|
| Tranche deposit | user -> inherited tranche | tranche -> controller | Yearn main vault | underlying assets; minted tranche shares and main-vault shares | tranche baseline accrues then increases; hook deposit bucket consumed | tranche open/allowlist in inherited code, hook deposit cap, controller registration, Yearn deposit availability |
| Tranche withdrawal | Yearn main vault | controller | tranche -> user | underlying assets; burned tranche shares; redeemed main-vault shares | tranche baseline accrues then decreases; hook withdraw bucket consumed; locked cooldown bucket may decrement | main-vault redeemability, hook withdraw cap, queue losses/rounding, cooldown maturity for locked variant |
| Settlement profit | main-vault NAV delta | controller | per-tranche `pendingExcess` | accounting-only asset units | `pendingExcess += share`; frozen flags cleared | keeper call timing, accurate external `vaultAssets()` |
| Excess realization | tranche report | controller | tranche baseline | accounting-only asset units | `pendingExcess = 0`, `baselineAssets += realized` | inherited strategy `report()` must run after/with settle to expose profit |
| Settlement loss | reserve vault then junior tranches | controller | main vault / tranche ledgers | reserve shares -> underlying -> main-vault shares; accounting-only loss units | reserve shares burn externally; `pendingExcess` and `baselineAssets` decrease; frozen flags set | reserve redeemability, Yearn deposit hook bypass during reserve redeposit |
| Reserve funding | external funder | controller | reserve vault | underlying -> reserve shares | controller holds more reserve shares | reserve vault must exist and accept deposits |
| Governance reserve sweep | controller | none | governance-chosen receiver | reserve-vault shares | controller reserve-share balance decreases | receiver trust; sweep transfers shares, not assets |

## Entry Points With Shared-State Consequences

### Permissionless / User-Accessible

- `TrancheFactory.newTrancheStrategy()` and `newLockedTrancheStrategy()` deploy tranche instances and write deployment registry flags (`src/TrancheFactory.sol:50-87`)
- `TrancheController.fundReserve()` transfers user assets into external reserve state held by the controller (`src/TrancheController.sol:271-277`)
- `LockedTrancheStrategy.startCooldown()` and `cancelCooldown()` mutate user cooldown state (`src/LockedTrancheStrategy.sol:156-176`)
- inherited tranche deposit/mint/withdraw/redeem flows mutate controller baselines and hook buckets through overrides (`src/TrancheStrategy.sol:89-123`)

### Privileged

- governance controls tranche registration, reserve-vault rotation, tranche economic params, reserve-share sweep, and tranche hook rotation (`src/TrancheController.sol:164-250`, `src/TrancheStrategy.sol:77-83`)
- management controls hook policy, manual unfreeze, locked-tranche timing params, and some shutdown actions (`src/Hook.sol:118-166`, `src/TrancheController.sol:256-264`, `src/LockedTrancheStrategy.sol:107-119`, `src/periphery/EmergencyAdmin.sol:40-45`)
- keeper controls settlement cadence and settle+report ordering (`src/TrancheController.sol:482-563`, `src/periphery/Keeper.sol:19-28`)
- emergency controls pause/emergency-withdraw/max-debt-zero on arbitrary named external targets (`src/periphery/EmergencyAdmin.sol:34-59`)
- default admin controls role membership and non-core admin-role rewiring (`src/periphery/Authorizer.sol:93-143`)

## Authority Boundaries

- `Authorizer.isAuthorized()` grants governance a superuser bypass for every `isAuthorized(role)` gate (`src/periphery/Authorizer.sol:75-78`)
- `TrancheStrategy.setHook()` does not consult `Authorizer`; it is gated by the immutable `GOVERNANCE` address supplied at deployment (`src/TrancheStrategy.sol:46-47`, `src/TrancheStrategy.sol:77-83`)
- `TrancheFactory.setAddresses()` is gated only by the factory-local `management` address, not `Authorizer` (`src/TrancheFactory.sol:26`, `src/TrancheFactory.sol:89-95`)
- `EmergencyAdmin` can target arbitrary vault/strategy addresses, but effect depends on external role assignments on those addresses (`src/periphery/EmergencyAdmin.sol:18-25`, `src/periphery/EmergencyAdmin.sol:34-59`)
- `[ELEVATE]` There are multiple independent authority planes: immutable governance on deployed tranches, centralized `Authorizer` roles for controller/hook/emergency helpers, and factory-local management for future deployments.

## Unverified Dependency Notes

- UNVERIFIED dependencies: underlying ERC20 semantics, Yearn V3 main vault behavior, Yearn strategy queue behavior, reserve ERC4626 behavior, inherited TokenizedStrategy/BaseHooks internals
- Adversarial assumption for downstream phases:
  - external dependency behavior cannot be used to refute an otherwise plausible finding unless corroborated by local code or configuration
  - queue-loss, shutdown, hook-order, and non-standard token behaviors should be treated as contested rather than disproven if a hypothesis depends on them
