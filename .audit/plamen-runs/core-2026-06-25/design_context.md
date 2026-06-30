# Design Context

## Protocol Summary

ytranche wraps one Yearn V3 vault with multiple ERC4626-style tranche strategies. Users face `TrancheStrategy` or `LockedTrancheStrategy`; those strategies do not own the economics. The `TrancheController` is the accounting source of truth for principal, target accrual, pending excess profit, reserve support, loss allocation, and frozen/unfrozen accrual state. Deposits route tranche assets into the controller and then into the shared Yearn vault; withdrawals redeem Yearn vault shares back through the controller to the tranche.

The controller tracks each registered tranche by priority. Seniority only matters during settlement. `settle()` accrues each tranche's baseline forward at its target rate, compares total tranche claims against main-vault NAV, then:

- on profit, records each tranche's `excessShareBps` slice as `pendingExcess`;
- on loss, pulls the reserve first, then writes down junior tranches before senior tranches, consuming `pendingExcess` before `baselineAssets`.

Profit is intentionally split across two phases. `settle()` books `pendingExcess`, but tranche NAV does not include that profit until the tranche later calls `report()`, which invokes `realizeExcess()` and moves pending excess into `baselineAssets`. That ordering is the core economic seam of the system.

`Hook` is not an accounting module. It is a shared policy layer used both by tranche strategies and by the Yearn main vault. It enforces deposit ceilings, rolling deposit/withdraw rate limits, and direct main-vault deposit gating. Exit solvency is not enforced by `Hook`; withdrawals are still allowed when a tranche is undercovered, subject only to rate limits and Yearn deliverable liquidity.

`LockedTrancheStrategy` adds one cooldown bucket per user. Cooling shares stay economically active while waiting, can be overwritten by a new cooldown, and are consumed only when shares are actually burned on withdrawal.

## Key Invariants

1. Registered tranches are the only addresses allowed to mutate controller accounting. User-facing strategy flows cross into the controller only through `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess`.

2. Live tranche NAV is `baselineAssets + accrued target` unless the tranche is frozen. `pendingExcess` is excluded from live NAV until a later tranche `report()`.

3. Profit and loss use different backing views by design. `settle()` measures PnL against `vaultAssets()` only, while `trancheCoverage()` uses `backingAssets()` and therefore includes reserve assets. The reserve is a settlement backstop, not a user withdrawal source.

4. Loss absorption order is fixed: reserve first, then tranches from most junior to most senior, and within each tranche `pendingExcess` is consumed before `baselineAssets`.

5. Any tranche that absorbs loss becomes frozen and stops target accrual until either management manually unfreezes it or a later strictly profitable settlement auto-unfreezes it.

6. A tranche withdrawal debits controller baseline by the claimed amount before measuring what the Yearn vault actually returns. If the Yearn vault delivers less than requested, that shortfall is pushed through to the withdrawing tranche/user immediately rather than socialized through settlement.

7. Hook deposit and withdraw buckets are keyed by `msg.sender`, not by an explicit tranche argument. Correct metering therefore depends on the call path: tranche post-hooks must call as the tranche, and Yearn hook callbacks must call as the main vault.

8. Locked cooldown shares remain part of the holder's economic balance. Cooldown only constrains transferability and withdrawal timing; it does not remove shares from controller accrual or settlement participation.

9. The reserve vault must be same-asset ERC4626 and is assumed redeemable enough for settlement draws. The controller uses share-exact redemption for reserve drains to avoid asset-exact ERC4626 rounding failures.

10. Canonical tranche status is governance registration in the controller, not factory deployment. The factory can deploy lookalike strategies permissionlessly, but only registered tranches can touch controller accounting.

## Operational Implications

- Keeper ordering matters. The intended path is `settle()` first, then tranche `report()` calls. If reports lag after settlement, `pendingExcess` remains excluded from live NAV even though it already counts toward total system claims and can still be written down by a later loss.

- Repeated profit can persist in the main vault when total `excessShareBps` is below `10_000`. That remainder is not assigned to any tranche baseline or pending bucket and will appear again as positive PnL on later settlements until something else changes.

- A profitable settlement silently clears `frozen` flags without resetting `lastAccrual`; subsequent accrual restarts from the old checkpoint only when the tranche is touched again. Operationally, the unfrozen state change and the next accrual write are decoupled.

- Exit UX depends on Yearn liquidity, not tranche coverage. Even an undercovered tranche may still withdraw if `Hook.withdrawCap()` and `vaultMaxWithdraw()` allow it, while the reserve remains unavailable for direct user redemptions.

- `VaultV3WithdrawLimit` locally mirrors Yearn V3 queue logic for the main-vault hook path. If upstream Yearn queue, loss, `maxRedeem`, or rounding semantics drift from the mirrored library, hook-side withdraw availability can diverge from actual Yearn behavior.

- Reserve draws bypass main-vault deposit gating by toggling `reserveDepositInProgress`. This exception is narrow and call-path-sensitive; if the Yearn vault hook semantics differ from the assumed sender/receiver pattern, reserve replenishment into the main vault can be blocked or metered incorrectly.

- Cooldown buckets are overwrite-in-place. Starting a new cooldown discards the prior window rather than adding to it. Users and integrators cannot assume additive queues.

- Governance has two distinct control planes: the shared `Authorizer` superuser path for most controller/hook/emergency operations, and the immutable `GOVERNANCE` address on each tranche strategy for hook rotation. Losing alignment between those planes can create surprising partial control.

- EmergencyAdmin is only a dispatcher. Its powers are real only if external Yearn vault/strategy roles have been granted to that contract.

## Trust Assumptions

| Subject | Trust Level | Assumption | Source |
| --- | --- | --- | --- |
| Yearn V3 main vault | `SEMI_TRUSTED(bounds: convertToAssets, previewWithdraw, maxRedeem, redeem, deposit, pause, and queue semantics match the controller and hook mirror assumptions)` | Controller NAV, tranche withdrawal delivery, and hook-side main-vault withdrawal limits all assume stable Yearn V3 semantics. | code: `TrancheController.vaultAssets`, `withdrawFromTranche`; `Hook.available_withdraw_limit`; `VaultV3WithdrawLimit` |
| `VaultV3WithdrawLimit` mirror | `PRECONDITION` | The local mirror of Yearn `_max_withdraw` must stay semantically aligned with the deployed Yearn vault version, including unrealized-loss rounding and strategy queue behavior. | code: `src/libraries/VaultV3WithdrawLimit.sol`; inferred |
| Reserve ERC4626 vault | `SEMI_TRUSTED(bounds: same asset, honest ERC4626 accounting, redeemability during settlement, no hostile callback behavior)` | The controller validates only same-asset identity and empty old reserve balance on rotation. Settlement assumes reserve shares can be redeemed into usable underlying with standard ERC4626 rounding. | docs + code: README reserve description; `setReserveVault`, `fundReserve`, `_drawReserveToMain` |
| Registered tranche strategies | `SEMI_TRUSTED(bounds: they call controller and hook through the intended inherited Yearn paths and do not mutate asset routing semantics)` | Registration authorizes a strategy address to mutate controller accounting. The controller does not verify factory provenance or code hash. | code: `onlyTranche`, `registerTrancheAt`; inferred |
| Permissionless factory deployments | `UNTRUSTED` | Factory output is not canonical by itself. Anyone can deploy a tranche or locked tranche pointing at arbitrary controller/hook pairs. | docs + code: README registration notes; `TrancheFactory.newTrancheStrategy`, `newLockedTrancheStrategy` |
| Governance role holder | `FULLY_TRUSTED` | Governance can register tranches, choose reserve vaults, set tranche economics, withdraw reserve shares, and satisfy most `isAuthorized` checks globally. | docs + code: README roles; `Authorizer.isAuthorized`; controller governance setters |
| Default admin role holder | `FULLY_TRUSTED` | Default admin controls role membership and can rewire non-core role-admin relationships, so compromise can indirectly reshape management, keeper, and emergency authority. | docs + code: README roles; `Authorizer.setRoleAdmin`, `grantRole` |
| Management role holder | `SEMI_TRUSTED(bounds: operational policy, not direct tranche accounting ownership)` | Management can set hook limits/gates, cooldown parameters, and unfreeze tranches; it also administers keeper and emergency membership. It should be treated as an operationally powerful actor even without direct governance setters. | docs + code: README roles; `Hook` setters; `unfreeze`; `Authorizer` constructor |
| Keeper role holder | `SEMI_TRUSTED(bounds: may choose settlement timing and whether helper-based reporting runs immediately after settlement)` | Keeper cannot arbitrarily rewrite balances, but timing of settlement and report execution materially affects realized profit visibility and freeze/unfreeze transitions. | docs + code: README settlement; `TrancheController.settle`; `Keeper.settleAndReport` reference in docs |
| Emergency role / EmergencyAdmin | `SEMI_TRUSTED(bounds: only effective to the extent external Yearn roles are granted)` | Emergency actions can pause targets, pull funds from strategies, and zero max debt, but only if the external Yearn vault/strategy permission model recognizes `EmergencyAdmin`. | docs + code: README emergency section; `EmergencyAdmin.sol`; inferred |
| Hook caller identity | `PRECONDITION` | Bucket accounting assumes Yearn vault callbacks arrive with `msg.sender == VAULT` and tranche post-hooks arrive with `msg.sender == tranche`. Mis-keyed callers break rate-limit isolation. | code: `Hook.post_deposit`, `post_withdraw`; inferred |
| Underlying asset | `PRECONDITION` | The system assumes a conventional ERC20 without fee-on-transfer or rebasing behavior severe enough to break deposit, reserve funding, or redemption accounting. | code: balance-delta based redemption and raw transfer usage; inferred |

## Fork Ancestry Assessment

This codebase is not a monolithic fork of an existing tranche protocol. It is a bespoke tranche-accounting layer assembled around Yearn primitives:

- `TrancheStrategy` and `LockedTrancheStrategy` inherit Yearn Tokenized Strategy periphery bases (`BaseHooks`, `BaseHealthCheck`) and therefore adopt Yearn-style ERC4626/share-token behavior rather than implementing a custom vault from scratch.
- `TrancheController` and `Hook` are local orchestration contracts that sit around a Yearn V3 vault, not modifications of the Yearn vault itself.
- `VaultV3WithdrawLimit` is an explicit local mirror of Yearn V3 internal withdrawal-limit logic, which is the strongest direct ancestry signal and the main semantic drift risk.
- Access control is custom-local (`Authorizer`, `Authorized`, `EmergencyAdmin`) but built on OpenZeppelin `AccessControlEnumerable`.
- Git history in this repo shows a short local build/fix sequence rather than preserved upstream fork history, so ancestry is better described as "Yearn-composed integration with local tranche accounting" than as a fork with traceable upstream commits.

Net assessment: the highest inherited-risk surface is not the local controller math alone, but the coupling between local tranche accounting and upstream Yearn vault/tokenized-strategy semantics, especially around withdraw limits, reporting, shutdown, and external role wiring.
