# Design Context

## Protocol Purpose

ytranche is a generic tranche layer over a shared Yearn V3 vault. Users deposit into ERC4626-like `TrancheStrategy` or `LockedTrancheStrategy` instances, while `TrancheController` owns the economic ledger and routes all tranche capital into one Yearn V3 main vault. Tranches are not hard-coded as senior/junior/equity classes; each registered strategy is assigned a priority, target accrual rate, and excess-profit share. Priority index `0` is most senior, and later indices are more junior.

The controller is the source of truth for tranche NAV, waterfall accounting, reserve support, and solvency. Strategies expose user-facing vault shares and call the controller for deposits, withdrawals, `liveAssets()`, and excess realization during `report()`. The `Hook` is policy plumbing for deposit limits, rolling deposit and withdrawal rate limits, Yearn main-vault direct-deposit gating, and withdrawal caps. `LockedTrancheStrategy` adds a one-bucket-per-user cooldown before withdrawal.

## Key Invariants

- Registered tranche uniqueness: a tranche address can move from unregistered to registered only once. There is no unregister path; wind-down is by setting target and excess share to zero.
- Priority waterfall: `tranchesByPriority` is senior-first. Profit allocation loops senior-to-junior by excess share; loss absorption loops junior-to-senior after reserve draw.
- Excess-share bound: aggregate `excessShareBps` across registered tranches must be `<= 10_000`, preventing settlement profit allocation above 100%.
- Live NAV formula: if not frozen, `liveAssets = baselineAssets + baselineAssets * targetRatePerSecondWad * dt / 1e18`; if frozen, live NAV is exactly `baselineAssets`.
- Claims formula: `totalClaims = sum(liveAssets(tranche) + pendingExcess(tranche))`. Settlement measures Yearn main-vault NAV against this number, not against reserve assets.
- Profit settlement: positive PnL adds `excess * excessShareBps / 10_000` into each tranche's `pendingExcess`. Pending excess is excluded from live NAV until the tranche calls `realizeExcess()` during strategy `report()`.
- Loss settlement: negative PnL draws the same-asset reserve first, deposits received reserve assets into the main vault, then debits each tranche's `pendingExcess` before `baselineAssets` in reverse priority. Any absorbed loss freezes that tranche.
- Deposits: tranche deposits accrue the caller's baseline, add the exact deposited amount to `baselineAssets`, transfer assets from the tranche, and deposit into the Yearn main vault.
- Withdrawals: tranche withdrawals accrue the caller's baseline, cap the requested debit to `baselineAssets`, reduce baseline by that claim amount, redeem from the Yearn main vault, and transfer only the assets actually received. The reserve is not a redemption source.
- Hook buckets: rolling deposit and withdraw buckets are keyed by `msg.sender`. For strategy flows, `msg.sender` should be the tranche; for main-vault hook flows, it should be the vault. Reserve draws bypass main-vault deposit bucket consumption only while `reserveDepositInProgress` is true.
- Locked cooldown: each user has one cooldown record `(cooldownEnd, windowEnd, shares)`. `startCooldown()` overwrites the prior record; matured withdrawals are capped by both hook withdraw cap and cooled-share asset value; burned shares reduce or delete the cooldown bucket; transfers cannot move active cooled shares.

## Operational Implications

The accounting model is claim-ledger first, asset-realization second. `baselineAssets`, `pendingExcess`, `lastAccrual`, `frozen`, `targetRatePerSecondWad`, and `excessShareBps` are the essential state tuple for every tranche, and the controller computes user-facing NAV from this tuple rather than from a direct pro-rata share of the Yearn vault. Because `pendingExcess` is part of settlement claims but not part of live strategy NAV until `report()`, the ordering of `settle()` and tranche `report()` determines when profit enters Yearn TokenizedStrategy accounting and unlocks.

The formula `pnl = vaultAssets() - sum(baselineAssets + pendingExcess)` means the reserve is a backstop for loss absorption but is not counted as main-vault PnL before a loss path draws it. This separates solvency support from normal NAV reporting: reserve assets can protect tranche claims during settlement, but they do not increase tranche live assets and cannot fund user withdrawals directly.

The data structure `tranchesByPriority` is economically sensitive because it controls both seniority and loss order. Insertions shift existing tranches down the ladder without changing their balances, so governance priority changes are material accounting events even when no funds move. The lack of removal means stale or deprecated tranches can remain in loops and must be neutralized by configuration.

Hook limits are keyed by contract address, not by end user, so rate-limit correctness depends on every call path entering the hook with the expected `msg.sender`. Tranche deposits and withdrawals consume tranche buckets; direct Yearn vault activity consumes the vault bucket. This design makes bucket signatures compact but puts weight on correct hook wiring and governance-controlled hook rotation.

The Yearn V3 withdraw-limit mirror implies that exit capacity is an estimate of deliverable main-vault assets under Yearn queue semantics, `maxRedeem`, strategy loss rounding, pause state, and the caller's max-loss tolerance. If the mirror diverges from the deployed VaultV3 behavior, hook-reported withdraw capacity can be too high or too low.

## Trust Model

The protocol assumes governance and role administration are trusted. `Authorizer.isAuthorized(role, account)` passes if the account holds the requested role or holds `GOVERNANCE_ROLE`, so governance is a runtime superuser for contracts using the `isAuthorized` modifier. Strict role checks require `hasRole`, but the scoped operational contracts primarily use `isAuthorized`. `DEFAULT_ADMIN_ROLE` controls role membership and can update non-core role admin relationships; governance and default admin begin as the same address but can diverge through two-step handoffs.

Management is a trusted operator for policy configuration, cooldown parameters, unfreezing tranches, and some emergency shutdown flows. Keepers are bounded but timing-sensitive because `settle()` is the only waterfall transition and `Keeper.settleAndReport()` immediately follows settlement with tranche reports. Emergency operators are bounded halt actors, but emergency calls name arbitrary vault or strategy targets and rely on the `EmergencyAdmin` contract holding the corresponding Yearn-side permissions.

Users are untrusted. They can use inherited strategy deposit/withdraw flows, start and cancel cooldowns, fund the reserve if approved, and permissionlessly deploy tranche strategy instances through the factory. Factory deployment only records that an instance was created by the factory; economic participation still requires governance registration in the controller.

## Trust Assumption Table

| Actor | Trust Level | Assumption | Source |
|---|---|---|---|
| Users / tranche holders | Untrusted | May deposit, withdraw, redeem, start/cancel cooldowns, fund reserve, and interact with inherited ERC4626 flows; must not be able to cross registered-tranche or cooldown bounds. | README; `entry-points.md`; inferred from `TrancheStrategy`, `LockedTrancheStrategy`, `TrancheController.fundReserve()` |
| Governance | Trusted superuser | Correctly registers and orders tranches, sets target rates and excess shares, rotates hooks, sets reserve vault, sweeps reserve shares, and can satisfy any `isAuthorized` role check. | README; `Authorizer.isAuthorized()`; `TrancheController` governance functions; `TrancheStrategy.setHook()` |
| Default Admin | Trusted role root | Controls role membership, pending handoffs, and non-core role-admin plumbing without abusing role assignment or admin changes. | README; `Authorizer.grantRole()`; `Authorizer.setRoleAdmin()` |
| Management | Trusted operator | Sets hook limits, direct-deposit gates, cooldown parameters, unfreezes tranches, and performs management-gated shutdowns in line with protocol intent. | README; `Hook`; `LockedTrancheStrategy`; `TrancheController.unfreeze()`; `EmergencyAdmin` |
| Keeper | Bounded timing-sensitive operator | Calls `settle()` and optionally `settleAndReport()` at appropriate times; cannot change configuration but can affect when PnL and pending excess are realized. | README; `TrancheController.settle()`; `Keeper.settleAndReport()` |
| Emergency operator | Bounded halt operator | Uses pause, emergency withdraw, and max-debt-zero actions only for intended targets and only during incidents. Effects also require external Yearn permissions. | README; `EmergencyAdmin`; inferred from Yearn role comments |
| Tranche strategy contracts | Trusted registered internal boundary | Only registered tranche addresses may call controller asset-routing and `realizeExcess()` hooks. Registered addresses are assumed to be canonical intended strategies. | `TrancheController.onlyTranche`; `TrancheController.registerTrancheAt()` |
| Hook contract | Trusted policy dependency | Correctly reports and consumes deposit/withdraw caps and is wired as expected into strategies and the main vault. Governance hook rotation is assumed safe. | README; `Hook`; `TrancheStrategy.setHook()` |
| Yearn V3 main vault | External trusted dependency | `convertToAssets`, `deposit`, `redeem`, `previewWithdraw`, `maxRedeem`, pause state, withdrawal queue, strategy debt, and unrealized-loss semantics match the controller and hook assumptions. | README; `x-ray.md`; `TrancheController`; `VaultV3WithdrawLimit` |
| Reserve ERC4626 vault | External trusted dependency | Uses the same asset, standard ERC4626 conversion/redeem behavior, and remains redeemable during settlement reserve draws. | README; `TrancheController.setReserveVault()`; `TrancheController._drawReserveToMain()` |
| Underlying asset | External dependency | Behaves compatibly with SafeERC20 and ERC4626 accounting; fee-on-transfer or rebasing behavior is not explicitly normalized except by balance-delta checks on redeem paths. | `x-ray.md`; inferred from `TrancheController` asset transfers |

## External Dependencies

- Yearn V3 main vault: receives all tranche deposits, provides NAV via `convertToAssets(balanceOf(controller))`, bounds withdrawals through `maxRedeem`, and executes redeems. Hook withdrawal caps mirror VaultV3 queue/loss behavior.
- Yearn TokenizedStrategy / BaseHooks / BaseHealthCheck: supplies inherited ERC4626 user flows, report mechanics, deposit gating, transfer hooks, and shutdown behavior for tranche strategies.
- Optional same-asset ERC4626 reserve vault: holds reserve shares for the controller. Anyone can fund it, governance can sweep shares, and settlement can redeem reserve shares into the main vault during losses.
- OpenZeppelin AccessControl / AccessControlEnumerable and SafeERC20: provide role primitives and token transfer wrappers.

## Documentation Sources Reviewed

- `.audit/plamen/docs.md`
- `.audit/plamen/scope.txt`
- `README.md`
- `x-ray/x-ray.md`
- `x-ray/entry-points.md`
- `x-ray/invariants.md`
- Scoped source comments and access-control patterns in `src/TrancheController.sol`, `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`, `src/Hook.sol`, `src/libraries/VaultV3WithdrawLimit.sol`, and `src/periphery/*`.
