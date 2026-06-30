# Attack Surface - Recon Agent 3B

Scope: EVM Solidity in `src/`, excluding `lib/`, `out/`, `cache/`, and `src/test/`. Network/MCP unavailable; external dependency behavior is inferred only from local interfaces, imports, README, and x-ray notes.

## System Entry Points

### Permissionless / User-Reachable
| Contract | Entry Point | Surface | Evidence | Elevation |
|---|---|---|---|---|
| `TrancheFactory` | `newTrancheStrategy`, `newLockedTrancheStrategy` | Anyone can deploy strategy instances with caller-supplied asset/controller/hook; factory only records deployments and configures inherited strategy admin fields. Registration remains controller-governance-gated. | `src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-85` | [ELEVATE] Canonicality/registry assumptions; unregistered deployments can look official via factory mappings. |
| `TrancheController` | `fundReserve(uint256)` | Anyone with asset approval can fund the configured reserve vault; assumes reserve vault is nonzero and ERC4626-compatible. | `src/TrancheController.sol:270-277` | [ELEVATE] Same-asset ERC4626 behavior and unsolicited reserve funding effects. |
| `LockedTrancheStrategy` | `startCooldown`, `cancelCooldown` | Shareholder controls one cooldown bucket; new cooldown overwrites the prior bucket. | `src/LockedTrancheStrategy.sol:156-176` | [ELEVATE] Cooldown lifecycle, overwrite semantics, stale window behavior. |
| `TrancheStrategy` / `LockedTrancheStrategy` | inherited Yearn strategy `deposit/mint/withdraw/redeem/report` | User-facing vault flows enter local hooks, controller asset routing, and Yearn TokenizedStrategy accounting. | `src/TrancheStrategy.sol:89-123`, `src/LockedTrancheStrategy.sol:196-231` | [ELEVATE] Inherited behavior is external dependency semantics. |
| `Hook` | `post_deposit`, `post_withdraw` | Callable by any address; rate-limit bucket is keyed by `msg.sender`. Tranche and Yearn vault calls rely on caller identity being the bucket key. | `src/Hook.sol:222-259` | [ELEVATE] Bucket-keying and direct-call bucket pollution/DoS assumptions. |

### Role-Gated / Operator-Reachable
| Role | Contract | Entry Points | Surface | Evidence | Elevation |
|---|---|---|---|---|---|
| Governance | `TrancheController` | `registerTranche`, `registerTrancheAt`, `setReserveVault`, `setTrancheTargetBps`, `setTrancheExcessShareBps`, `withdrawReserve` | Tranche priority/config, monetary parameters, reserve rotation/sweep. | `src/TrancheController.sol:164-185`, `src/TrancheController.sol:220-288` | [ELEVATE] Priority insertion and monetary share/rate correctness. |
| Governance | `TrancheStrategy` | `setHook` | Rotates policy hook for a tranche. Uses immutable `GOVERNANCE`, not shared `Authorizer`. | `src/TrancheStrategy.sol:77-82` | [ELEVATE] Authority boundary differs from `isAuthorized`. |
| Management | `Hook` | `setDepositLimit`, `setRateLimitWindow`, `setDepositRateLimit`, `setWithdrawRateLimit`, `setOpen`, `setAllowed` | Deposit ceilings, rolling bucket windows, direct main-vault deposit gate. | `src/Hook.sol:118-166` | [ELEVATE] Operational misconfig can halt deposits/withdrawals. |
| Management | `TrancheController` | `unfreeze` | Clears frozen flag and resets accrual timestamp. | `src/TrancheController.sol:256-263` | [ELEVATE] Frozen-loss lifecycle and accrual restart timing. |
| Management | `LockedTrancheStrategy` | `setCooldownDuration`, `setWithdrawalWindow` | Cooldown duration/window controls. | `src/LockedTrancheStrategy.sol:107-118` | [ELEVATE] Parameter changes affect user exit timing. |
| Keeper | `TrancheController`, `Keeper` | `settle`, `settleAndReport` | Waterfall PnL accounting and ordered tranche `report()` calls. | `src/TrancheController.sol:482-562`, `src/periphery/Keeper.sol:19-28` | [ELEVATE] Settle/report ordering is core economic state transition. |
| Emergency | `EmergencyAdmin` | `pauseVault`, `emergencyWithdraw`, `zeroMaxDebtForStrategy` | Calls arbitrary caller-supplied Yearn vault/strategy targets. | `src/periphery/EmergencyAdmin.sol:34-58` | [ELEVATE] Target freedom plus external Yearn role preconditions. |
| Management | `EmergencyAdmin` | `shutdownVault`, `shutdownStrategy` | Irreversible halt calls on arbitrary target addresses. | `src/periphery/EmergencyAdmin.sol:40-46` | [ELEVATE] Arbitrary target and operational authority boundary. |
| Default admin / pending holders | `Authorizer` | `grantRole`, `setRoleAdmin`, `renounceRole` | Core handoffs, role memberships, non-core admin rewiring; `renounceRole` disabled. | `src/periphery/Authorizer.sol:93-143` | [ELEVATE] Governance is superuser for `isAuthorized`; default admin controls role topology. |

## External Dependencies
| Dependency | Called By | Functions/Assumptions | Evidence | Elevation |
|---|---|---|---|---|
| Underlying ERC20 `ASSET` | Controller/strategy | `safeTransferFrom`, `safeTransfer`, `forceApprove`; accounting assumes normal non-rebasing/non-fee behavior except redeem paths measure received balance. | `src/TrancheController.sol:273-286`, `src/TrancheController.sol:400-436`, `src/TrancheStrategy.sol:68-69` | [ELEVATE] Fee-on-transfer/rebasing/unsolicited transfer assumptions. |
| Yearn V3 `IVault` main vault | Controller/Hook/EmergencyAdmin | `deposit`, `redeem`, `previewWithdraw`, `maxRedeem`, `convertToAssets`, `balanceOf`, `totalIdle`, `strategies`, `isPaused`, `setPaused`, `shutdown_vault`, `update_max_debt_for_strategy`. | `src/TrancheController.sol:329-335`, `src/TrancheController.sol:400-433`, `src/Hook.sol:196-219`, `src/libraries/VaultV3WithdrawLimit.sol:17-70`, `src/periphery/EmergencyAdmin.sol:34-58` | [ELEVATE] Yearn queue/loss/shutdown semantics and withdraw-limit mirror. |
| Reserve ERC4626 vault | Controller | `asset`, `deposit`, `convertToAssets`, `balanceOf`, `maxRedeem`, `previewWithdraw`, `redeem`; only same asset and empty old reserve are checked. | `src/TrancheController.sol:220-227`, `src/TrancheController.sol:270-286`, `src/TrancheController.sol:339-341`, `src/TrancheController.sol:574-585` | [ELEVATE] Reserve rounding/redeemability/same-asset behavior. |
| Yearn TokenizedStrategy/BaseHooks/BaseHealthCheck | Strategies/Factory/EmergencyAdmin | Inherited ERC4626 flow, `report`, `onlyManagement`, transfer hooks, `balanceOf`, `convertToAssets`, `isShutdown`, admin setters. | `src/TrancheStrategy.sol:30-69`, `src/LockedTrancheStrategy.sol:107-231`, `src/TrancheFactory.sol:97-101` | [ELEVATE] Inherited reentrancy, report, health check, and shutdown semantics. |
| OpenZeppelin AccessControl/Enumerable | Authorizer | Role grant/revoke/member enumeration behavior. | `src/periphery/Authorizer.sol:4-8`, `src/periphery/Authorizer.sol:93-143` | [ELEVATE] Core-role single-holder handoff invariant. |

## Token Flow Matrix
| Flow | Source -> Sink | Accounting / State Change | External Calls | Elevation |
|---|---|---|---|---|
| Tranche deposit | User -> TrancheStrategy -> Controller -> Yearn main vault | Controller accrues caller tranche and increases `baselineAssets` by `_amount`; strategy post-hook consumes tranche bucket. | `ASSET.safeTransferFrom`, `VAULT.deposit`, `hook.post_deposit`. | [ELEVATE] Hook cap/bucket keying and exact-amount transfer assumption. |
| Tranche withdraw/redeem | Yearn main vault -> Controller -> TrancheStrategy -> User | Controller accrues/debits baseline by requested/capped amount, then transfers actual received assets; locked strategy burns cooldown shares after withdraw. | `VAULT.previewWithdraw`, `VAULT.maxRedeem`, `VAULT.redeem`, `ASSET.safeTransfer`, `hook.post_withdraw`. | [ELEVATE] Redeemer bears vault loss; maxLoss comes from inherited strategy flow. |
| Reserve funding | Funder -> Controller -> Reserve ERC4626 | Reserve shares accrue to controller; no local share accounting except reserve vault balance. | `ASSET.safeTransferFrom`, `reserveVault.deposit`. | [ELEVATE] Permissionless donations and reserve vault rounding. |
| Reserve draw on loss settle | Reserve ERC4626 -> Controller -> Yearn main vault | Loss path redeems reserve shares, deposits received assets into main vault under `reserveDepositInProgress` bypass flag. | `reserveVault.maxRedeem`, `previewWithdraw`, `redeem`, `VAULT.deposit`. | [ELEVATE] Flag cleanup/revert behavior; hook bypass during reserve deposit. |
| Reserve sweep | Controller -> receiver | Governance transfers reserve vault shares directly; old reserve must be empty before rotation. | `IERC20(reserveVault).safeTransfer`. | [ELEVATE] Shares, not assets, are swept; receiver handles redeemability. |
| Settle profit | Main vault NAV measured against total claims | Accrues all baselines, computes `pnl`, allocates `pendingExcess` by `excessShareBps`, unfreezes frozen tranches. | `VAULT.convertToAssets`, `VAULT.balanceOf`. | [ELEVATE] Profit can remain in vault if total excess shares < 100%. |
| Settle loss | Reserve first, then junior-to-senior pending/baseline | Reduces `pendingExcess` before `baselineAssets`, freezes affected tranches, emits loss/frozen. | Reserve draw path if reserve exists. | [ELEVATE] Waterfall ordering and freeze semantics. |
| Report realization | Tranche strategy -> Controller | `realizeExcess` moves pending excess into baseline during inherited `report`. | Inherited `report`; controller state write. | [ELEVATE] `settle` then `report` order determines strategy NAV/profit unlock. |

## Unsolicited-Transfer Assumptions
- Underlying sent directly to `TrancheController` is not included in `vaultAssets()` unless routed into the Yearn main vault; local idle balance is only used as a before/after measurement during redeem paths.
- Underlying sent directly to `TrancheStrategy` is governed by inherited TokenizedStrategy semantics; local code pre-approves controller and does not add donation normalization.
- Yearn main vault shares sent directly to `TrancheController` increase `vaultAssets()` because it reads `VAULT.balanceOf(address(this))`; this can alter settlement PnL.
- Reserve vault shares sent directly to `TrancheController` increase `reserveAssets()` because it reads `reserveVault.balanceOf(address(this))`; permissionless share donations can affect loss settlement.
- Factory registry flags only factory-created tranches; controller registration is the canonical economic boundary.

## Side Effects and Ordering
- `Keeper.settleAndReport()` calls `settle()` then loops through current `tranchesByPriority` and calls each tranche `report()`; a revert in any tranche report reverts the whole helper call.
- `settle()` emits `Settled` but profit-path unfreeze does not emit `TrancheFrozenSet(false)`; only manual `unfreeze()` emits false.
- `Hook.post_deposit` and `post_withdraw` mutate bucket state but emit no event for consumption.
- `TrancheController.depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` trust `msg.sender` registration as the tranche boundary.
- `EmergencyAdmin` does no target allow-listing; effectiveness and blast radius depend on external Yearn roles and target behavior.
