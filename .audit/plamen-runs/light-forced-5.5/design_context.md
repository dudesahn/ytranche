# Design Context

## Protocol Summary

ytranche is a generic tranche layer for a shared Yearn V3 main vault. Users deposit into ERC4626-like tranche strategy tokens, while `TrancheController` owns the economic ledger for all registered tranches: priority order, target accrual, baseline assets, pending excess, losses, optional reserve support, and solvency views. The README describes A/B/E as a current configuration, not hard-coded protocol classes; any registered strategy address becomes a tranche with a priority, target rate, and excess-profit share.

The capital path is: user -> `TrancheStrategy` or `LockedTrancheStrategy` -> `TrancheController` -> Yearn V3 main vault. Strategy shares are the user-facing accounting surface, but the strategy's `totalAssets` comes from `CONTROLLER.liveAssets(address(this))`. Deposits route through `depositFromTranche`, which accrues the tranche, increases `baselineAssets`, pulls assets from the tranche, and deposits them into the main vault. Withdrawals route through `withdrawFromTranche`, which accrues the tranche, debits baseline up to the tranche's claim, redeems Yearn vault shares, and transfers exactly the assets received back to the tranche.

`settle()` is keeper-gated and is the only place the tranche waterfall moves. It accrues all registered tranches, computes PnL as `vaultAssets()` minus the sum of each tranche's `baselineAssets + pendingExcess`, and then takes either a profit path or loss path. Profit is allocated by `excessShareBps` into `pendingExcess` and does not enter live tranche NAV until the tranche calls `realizeExcess()` during `report()`. Loss first draws the optional same-asset ERC4626 reserve into the main vault, then absorbs remaining loss junior-to-senior, consuming `pendingExcess` before `baselineAssets` and freezing any tranche that absorbed loss.

The reserve is a settlement backstop only. It can be funded by anyone, must be an ERC4626 vault over the same underlying asset when configured, and is not used as a redemption liquidity source for user exits. Reserve draw uses ERC4626 preview/max-redeem logic, redeems reserve shares, deposits received assets into the main Yearn vault, and temporarily sets `reserveDepositInProgress` so the hook bypasses normal main-vault deposit limits for that internal support deposit.

`Hook` is policy plumbing rather than tranche economics. It is intended to be wired into the Yearn V3 main vault as deposit and withdraw hook and is also called by each tranche strategy. It enforces aggregate deposit ceilings, rolling deposit/withdraw rate buckets, main-vault direct deposit gating through `open` and `allowed`, and withdrawal caps based on the controller's deliverable main-vault liquidity. The hook keys bucket consumption by `msg.sender`, so correctness depends on Yearn vault and tranche strategy call paths reaching the intended bucket address.

`LockedTrancheStrategy` extends the base tranche with one cooldown bucket per user. `startCooldown(shares)` overwrites any prior record and records `(cooldownEnd, windowEnd, shares)`. Withdraw capacity is the minimum of hook capacity and matured, still-in-window cooled shares. Burned shares reduce or delete the cooldown bucket, and transfers are blocked when they would move shares reserved in an active cooldown. Cooldown duration can be disabled by setting it to zero, and shutdown bypasses cooldown gating.

Access control is centralized in `Authorizer`. `GOVERNANCE_ROLE` is a runtime superuser for all checks using `isAuthorized(role)`, while `hasRole(role)` is strict. Governance and default admin start as the same address but use separate two-step handoffs and can diverge. Management administers keeper and emergency role membership. `TrancheFactory` deployment is permissionless and records whether it deployed a base or locked tranche, but factory deployment status does not prove canonical controller/hook binding; controller registration remains governance-gated.

## Key Invariants

1. Only registered tranches may call controller asset-routing and excess-realization functions. `TrancheController.onlyTranche` gates `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` on `tranches[msg.sender].registered`.

2. A tranche is registered once and remains in the priority list. Registration rejects zero addresses, duplicate registrations, and out-of-range insertions; there is no removal path. Wind-down is operationally represented by setting target and excess share to zero and allowing holders to exit.

3. Total excess-profit allocation across registered tranches must not exceed `MAX_BPS`. Both tranche registration and excess-share updates check the total excluding the target tranche before writing.

4. Live tranche NAV is baseline plus target accrual since `lastAccrual`, unless the tranche is frozen. Frozen tranches return baseline only and resume accrual only when management unfreezes them or a profitable settle clears the frozen flag.

5. Tranche deposits should increase `baselineAssets` by the exact amount routed into the main vault. The controller accrues first, increments baseline, transfers assets from the tranche, and deposits the same amount to the Yearn V3 vault.

6. Tranche withdrawals debit baseline by the claim amount requested, capped to baseline, then return only what the main vault actually delivered. Any Yearn redemption shortfall is borne on the withdrawing path subject to the inherited strategy max-loss flow; reserve assets are not tapped for redemptions.

7. Settlement PnL is measured only against main-vault NAV, not reserve-inclusive backing. Reserve is drawn after a negative PnL is observed, then remaining loss is applied through the tranche waterfall.

8. Profit assigned during settlement remains `pendingExcess` until the tranche's `report()` calls `realizeExcess()`. This prevents chunky settlement profit from entering live NAV immediately and lets inherited Yearn strategy profit locking handle realization.

9. Losses consume reserve first, then tranche claims junior-to-senior, and within each tranche consume pending excess before baseline. Any tranche that absorbs loss is frozen.

10. User-facing exits are bounded by the hook's tranche withdraw cap and main-vault deliverability. `Hook.withdrawCap(tranche)` mins the tranche bucket with `CONTROLLER.vaultMaxWithdraw()`, while the Yearn main-vault withdraw hook mirrors VaultV3 queue/loss logic through `VaultV3WithdrawLimit.maxWithdraw`.

11. The Yearn V3 withdraw-limit mirror assumes the vault passes the resolved strategy queue that VaultV3 will actually use. The library replays idle funds, strategy current debt, each strategy's `maxRedeem`, and unrealized-loss rounding over the supplied queue.

12. Reserve-vault rotation assumes no old reserve shares remain in the controller and any new reserve vault reports the same underlying asset. The code validates `asset()` equality and old reserve empty balance, but ERC4626 conversion, redeemability, pause, and rounding behavior remain external assumptions.

13. Hook deposit caps combine tranche-local aggregate/rate capacity with main-vault aggregate/rate capacity. Main-vault direct deposits are gated by `open` or `allowed`, but controller-routed tranche deposits are always admitted at the main-vault hook level because end users are gated at the tranche strategy layer.

14. Rolling hook buckets cannot exceed their configured rate limit during a window. A zero rate limit allows zero flow, so operational setup must explicitly configure desired capacity.

15. Locked cooldown records are single-bucket, overwriteable user state. Matured capacity exists only after `cooldownEnd` and through `windowEnd`; post-withdraw share burns reduce/delete the bucket, and pre-transfer checks protect active cooled shares.

16. Governance is a broad runtime authority wherever contracts use `isAuthorized`, including governance, management, keeper, and emergency-gated surfaces. Strict role separation only applies where code uses `hasRole`, which the scoped production contracts mainly expose through the shared `Authorized` modifier but do not use for the core controller/hook paths.

## Operational Implications

Settlement and reporting are coupled but not atomic unless operators use `Keeper.settleAndReport()`. A keeper can call `TrancheController.settle()` directly, leaving profit in `pendingExcess` until each tranche later reports. Audit attention should stay on sequences where settle, user deposits/withdrawals, and report calls interleave.

Loss settlement depends on external valuation from `VAULT.convertToAssets(VAULT.balanceOf(controller))`. Shutdown, queue changes, strategy losses, pause state, and Yearn vault conversion behavior directly affect PnL measurement and redemption capacity.

Reserve support can fail or under-deliver if the reserve ERC4626 vault is paused, illiquid, has unusual rounding, applies non-standard conversion behavior, or returns less than previewed/max-redeem assumptions imply. Because reserve is not a redemption source, users withdrawing during stress may still realize vault losses before a later keeper settlement draws reserve support.

Hook configuration is fail-closed for rate and deposit limits: default zero limits mean no capacity. Management must configure per-tranche and main-vault deposit limits, deposit rate limits, and withdraw rate limits. Misconfigured bucket keys or missing main-vault hook wiring would change the intended throughput and gating model.

The hook's bucket keying by `msg.sender` makes integration correctness important. Tranche strategy post hooks consume the tranche address bucket, while Yearn main-vault hooks consume the vault address bucket. Any alternative caller path, hook replacement, or direct main-vault integration must preserve that assumption.

Locked tranche users can overwrite a prior cooldown with a new one. Cooled shares remain economically exposed to controller accounting while waiting, including losses, freezes, and profit realization timing. Transfers of active cooled shares are blocked, but disabling cooldown or strategy shutdown bypasses the lock-gating behavior.

Factory deployment is not equivalent to system membership. Anyone can deploy strategies through `TrancheFactory` using arbitrary nonzero controller and hook addresses; downstream integrations must verify controller registration and canonical controller/hook bindings rather than relying on `isDeployedTranche` alone.

Emergency actions are pass-through calls to Yearn vaults and strategies. Their actual effect depends on the emergency contract holding the required Yearn roles or being configured as strategy emergency admin. `EmergencyAdmin` can name arbitrary targets, so operational controls and role grants define the effective blast radius.

Governance and default-admin compromise are high-impact. Governance satisfies all `isAuthorized` role gates, can register or reconfigure tranches, rotate reserve vaults, sweep reserve shares, and indirectly pass management/keeper/emergency gates. Default admin controls role membership and non-core role-admin relationships.

## Trust Assumption Table

| # | Actor | Trust Level | Assumption | Source |
|---:|---|---|---|---|
| 1 | Users | Untrusted | Users may deposit, mint, withdraw, redeem, start/cancel cooldowns, fund reserve, and deploy factory tranches; protocol safety should not depend on honest user behavior. | `README.md` System Shape/Tranche Strategies/Settlement; `x-ray/x-ray.md` Actors; `TrancheFactory.sol` |
| 2 | Governance | Trusted superuser | Governance satisfies any `isAuthorized` gate, registers/inserts tranches, sets target/excess shares, sets reserve vault, withdraws reserve shares, and can rotate tranche hooks through the immutable governance address on each strategy. | `Authorizer.sol`; `Authorized.sol`; `TrancheController.sol`; `TrancheStrategy.sol` |
| 3 | Default Admin | Trusted role root | Default admin controls role membership and can change non-core role-admin relationships; governance/default-admin begin as the same address but may diverge through two-step handoffs. | `Authorizer.sol`; `README.md` Authorizer |
| 4 | Management | Trusted operator | Management configures hook limits/gates, can unfreeze tranches, sets locked cooldown parameters, administers keeper/emergency role membership, and can call management-gated emergency shutdown actions. | `Hook.sol`; `LockedTrancheStrategy.sol`; `TrancheController.sol`; `Authorizer.sol`; `EmergencyAdmin.sol` |
| 5 | Keeper | Bounded operator | Keeper is expected to call settlement and optionally batch reports; timing affects when PnL is assigned and when pending excess becomes realized strategy profit. | `TrancheController.sol`; `Keeper.sol`; `README.md` Settlement |
| 6 | Emergency Role Holder | Bounded emergency operator | Emergency role can pause vault/strategy targets, call strategy emergency withdraw, and zero vault strategy debt where the emergency contract has the needed external Yearn permissions. | `EmergencyAdmin.sol`; `README.md` Emergency Admin |
| 7 | Yearn V3 Main Vault | External dependency | The main vault must provide consistent `convertToAssets`, `deposit`, `redeem`, `maxRedeem`, pause, strategy queue, current debt, and withdrawal hook semantics. | `TrancheController.sol`; `Hook.sol`; `VaultV3WithdrawLimit.sol`; `x-ray/invariants.md` X-3/X-4 |
| 8 | Yearn Vault Strategies In Queue | External dependency | Queue strategies' `maxRedeem`, `convertToAssets`, share balances, and current debt must align with VaultV3 loss accounting for the withdraw-limit mirror to be accurate. | `VaultV3WithdrawLimit.sol`; `x-ray/x-ray.md` Withdraw-limit mirror |
| 9 | Reserve ERC4626 Vault | External dependency | Reserve vault must be same-asset and must behave like a standard, redeemable ERC4626 vault during settlement support; conversion and rounding behavior are not internally normalized beyond received-asset measurement. | `TrancheController.sol`; `README.md` Settlement |
| 10 | Hook Contract | Trusted policy component | Hook must be correctly configured and wired to both tranche strategies and the Yearn main vault; bucket keying assumes callers are the intended tranche or vault address. | `Hook.sol`; `TrancheStrategy.sol`; `IHook.sol` |
| 11 | TrancheController | Trusted core accounting component | Controller is the authoritative ledger for tranche NAV, waterfall order, reserve support, and PnL. Strategies and hook defer to it for economics and registration checks. | `TrancheController.sol`; `README.md` TrancheController |
| 12 | TrancheFactory | Permissionless helper | Factory deployment status only proves the factory deployed an instance and configured Yearn strategy addresses; it does not prove canonical controller/hook membership. | `TrancheFactory.sol`; `x-ray/invariants.md` I-13 |
| 13 | Underlying Asset | External token dependency | Asset transfers use SafeERC20, but fee-on-transfer or rebasing behavior is not modeled as a supported invariant beyond measuring actual received assets on redemption paths. | `TrancheController.sol`; `x-ray/x-ray.md` Token Assumptions |

## Fork Ancestry

Web search is unavailable in this phase, and network/MCP tools were explicitly disallowed. Fork ancestry below is therefore limited to local code-level indicators and vendored dependency references.

The protocol is built around Yearn V3 architecture rather than a fully standalone vault. `TrancheStrategy` inherits Yearn TokenizedStrategy periphery hooks (`BaseHooks`, `BaseHealthCheck`) and relies on inherited ERC4626-like deposit, mint, withdraw, redeem, report, health-check, management, keeper, emergency-admin, shutdown, and pause surfaces. `LockedTrancheStrategy` uses `TokenizedStrategyLib` for balance, conversion, and shutdown checks.

`TrancheController` imports `IVault` from `@yearn-vaults/interfaces/IVault.sol` and treats the configured main vault as an immutable Yearn V3 multi-strategy vault. Its NAV, deliverability, deposit, and redemption semantics depend on that external vault's `convertToAssets`, `maxRedeem`, `previewWithdraw`, `deposit`, and `redeem` behavior.

`Hook` is designed to be installed directly as the Yearn V3 main vault `deposit_hook` and `withdraw_hook`. Its `available_withdraw_limit` delegates to `VaultV3WithdrawLimit`, a local library whose comments say it mirrors Yearn VaultV3 internal `_max_withdraw` queue logic using the queue that the vault passes to the hook.

The dependency remappings point to `lib/tokenized-strategy`, `lib/tokenized-strategy-periphery`, and `lib/yearn-vaults-v3/contracts`. `foundry.lock` pins `lib/tokenized-strategy` to revision `82806289f967590c4efbf6bc3d237e4e7f0a0966` and `lib/tokenized-strategy-periphery` to revision `c0dfe4a563a45efb72718547e840429b3a6092e6`; no `lib/yearn-vaults-v3` pin appears in the shown lock excerpt.

Several scoped source files retain AGPL-3.0 licensing and Yearn/ytranche author tags. `TrancheController` and `LockedTrancheStrategy` list `@author Yearn`, while `TrancheStrategy`, `Hook`, `Authorizer`, and periphery helpers list `@author ytranche`. This indicates a Yearn-derived integration surface plus authored tranche-specific accounting, hook policy, and access-control layers.
