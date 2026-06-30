# Event Completeness Niche Review

Mode: core
Scope: production contracts under `src/` and `src/periphery/`; tests, mocks, and library internals excluded except inherited event semantics where relevant.
Inputs read: `setter_list.md`, `emit_list.md`, `function_list.md`; `event_definitions.md` was not present, so event definitions and emit sites were taken from `emit_list.md` and verified against source.

## STEP 1 - Event Coverage Matrix

Enumerated targets:
1. `TrancheController.registerTranche`
2. `TrancheController.registerTrancheAt`
3. `TrancheController._registerTrancheAt`
4. `TrancheController.setReserveVault`
5. `TrancheController.setTrancheTargetBps`
6. `TrancheController.setTrancheExcessShareBps`
7. `TrancheController.unfreeze`
8. `TrancheController.fundReserve`
9. `TrancheController.withdrawReserve`
10. `TrancheController.depositFromTranche`
11. `TrancheController.withdrawFromTranche`
12. `TrancheController.realizeExcess`
13. `TrancheController.settle`
14. `TrancheController._drawReserveToMain`
15. `TrancheStrategy.setHook`
16. `TrancheStrategy._deployFunds`
17. `TrancheStrategy._freeFunds`
18. `TrancheStrategy._harvestAndReport`
19. `TrancheStrategy._postDepositHook`
20. `TrancheStrategy._postWithdrawHook`
21. `LockedTrancheStrategy.constructor`
22. `LockedTrancheStrategy.setCooldownDuration`
23. `LockedTrancheStrategy.setWithdrawalWindow`
24. `LockedTrancheStrategy.startCooldown`
25. `LockedTrancheStrategy.cancelCooldown`
26. `LockedTrancheStrategy._postWithdrawHook`
27. `Hook.setDepositLimit`
28. `Hook.setRateLimitWindow`
29. `Hook.setDepositRateLimit`
30. `Hook.setWithdrawRateLimit`
31. `Hook.setOpen`
32. `Hook.setAllowed`
33. `Hook.post_deposit`
34. `Hook.post_withdraw`
35. `Hook._consume`
36. `TrancheFactory.newTrancheStrategy`
37. `TrancheFactory.newLockedTrancheStrategy`
38. `TrancheFactory.setAddresses`
39. `TrancheFactory._configureStrategy`
40. `Authorizer.grantRole`
41. `Authorizer._grantTwoStepRole`
42. `Authorizer.setRoleAdmin`
43. `EmergencyAdmin.pauseVault`
44. `EmergencyAdmin.shutdownVault`
45. `EmergencyAdmin.shutdownStrategy`
46. `EmergencyAdmin.emergencyWithdraw`
47. `EmergencyAdmin.zeroMaxDebtForStrategy`
48. `Keeper.settleAndReport`

Processing markers:
1. DONE - external wrapper; state change occurs in `_registerTrancheAt`; emits `TrancheRegistered`.
2. DONE - external wrapper; state change occurs in `_registerTrancheAt`; emits `TrancheRegistered`.
3. DONE - writes `tranches` and `tranchesByPriority`; emits `TrancheRegistered(tranche, index, ratePerSecondWad, excessShareBps)`. Safe.
4. DONE - writes `reserveVault`; emits `ReserveVaultSet(newReserveVault)` after write. Safe.
5. DONE - accrues baseline/lastAccrual then writes `targetRatePerSecondWad`; emits new converted rate, but not accrued baseline. Administrative config is covered; accrual side effect is expected and queryable. Safe.
6. DONE - writes `excessShareBps`; emits `TrancheExcessShareSet`. Safe.
7. DONE - clears `frozen`, resets `lastAccrual`; emits `TrancheFrozenSet(false)`. Safe.
8. DONE - pulls assets, deposits to reserve vault; emits `ReserveFunded(funder, amount)`. Safe; downstream ERC20/ERC4626 events provide transfer/share detail.
9. DONE - transfers reserve vault shares; emits `ReserveSwept(receiver, shares)`. Parameter is shares, not assets, matching code comments. Safe.
10. DONE - accrues and increases caller tranche baseline; no local controller event. Covered indirectly by tranche deposit/Yearn vault flow, but local accounting delta is silent. Safe with caveat.
11. DONE - accrues and decreases caller tranche baseline, redeems vault shares, transfers received assets; no local controller event. Covered indirectly by tranche withdraw/Yearn vault flow, but final `received` can differ from `_amount` and is not locally emitted. Safe with caveat.
12. DONE - moves nonzero `pendingExcess` into baseline; emits `ExcessRealized(tranche, amount)` after write. Zero path emits nothing. Safe.
13. DONE - accrues all tranches, applies PnL waterfall, emits aggregate `Settled(pnl)` and loss branch events. Profit branch silently clears `frozen` and adds per-tranche `pendingExcess`. Gap: EVT-2.
14. DONE - internal reserve draw toggles `reserveDepositInProgress`, redeems reserve, deposits to vault; no local event. Covered by enclosing `settle` plus downstream ERC4626 events, but draw amount is not directly emitted. Safe with caveat.
15. DONE - writes `hook`; emits `SetHook(newHook)` after write. Safe.
16. DONE - internal deploy hook calls controller deposit; downstream coverage through controller/vault. Safe.
17. DONE - internal free hook calls controller withdrawal; downstream coverage through controller/vault. Safe with caveat from target 11.
18. DONE - calls `CONTROLLER.realizeExcess`; controller emits when nonzero. Safe.
19. DONE - delegates metering to `Hook.post_deposit`; no strategy event. High-frequency hook; safe.
20. DONE - delegates metering to `Hook.post_withdraw`; no strategy event. High-frequency hook; safe.
21. DONE - writes initial cooldown config; emits `CooldownDurationUpdated` and `WithdrawalWindowUpdated`. Safe.
22. DONE - writes `cooldownDuration`; emits `CooldownDurationUpdated`. Safe.
23. DONE - writes `withdrawalWindow`; emits `WithdrawalWindowUpdated`. Safe.
24. DONE - writes caller cooldown bucket; emits `CooldownStarted(user, shares, cooldownEnd, windowEnd)` after write. Safe.
25. DONE - deletes caller cooldown bucket; emits `CooldownCancelled(user)`. Safe.
26. DONE - decrements/deletes cooldown bucket during withdrawal; no cooldown-consumption event. Covered by withdrawal events and queryable cooldown status; safe for high-frequency lifecycle.
27. DONE - writes `depositLimits[target]`; emits `DepositLimitSet`. Safe.
28. DONE - writes `rateLimitWindow`; emits `RateLimitWindowSet`. Safe.
29. DONE - writes deposit bucket `rateLimit`; emits `DepositRateLimitSet`. Safe.
30. DONE - writes withdraw bucket `rateLimit`; emits `WithdrawRateLimitSet`. Safe.
31. DONE - writes `open`; emits `OpenSet`. Safe.
32. DONE - writes `allowed[allowee]`; emits `AllowedSet`. Safe.
33. DONE - consumes deposit bucket except reserve bypass; no event. High-frequency hook state; safe.
34. DONE - consumes withdraw bucket; no event. High-frequency hook state; safe.
35. DONE - internal bucket update used only by hook surfaces; no event. Safe.
36. DONE - deploys/configures strategy, records mapping; emits `NewTrancheStrategy` after configuration and mapping write. Safe.
37. DONE - deploys/configures locked strategy, records mapping; emits `NewLockedTrancheStrategy` after configuration and mapping write. Safe.
38. DONE - rotates future deployment `management`, `performanceFeeRecipient`, and `keeper`; no local event. Gap: EVT-1.
39. DONE - internal calls inherited strategy setters, which emit tokenized-strategy config events on the newly deployed strategy. Factory emits final deployment event. Safe.
40. DONE - grants regular/pending roles via OpenZeppelin events or finalizes core handoff through `_grantTwoStepRole`. Safe.
41. DONE - emits inherited `RoleGranted`/`RoleRevoked` through OZ grant/revoke paths. Safe.
42. DONE - emits inherited `RoleAdminChanged` through OZ `_setRoleAdmin`. Safe.
43. DONE - forwards target `setPaused(true)`; no local initiating event. Gap: EVT-3.
44. DONE - forwards target `shutdown_vault()`; no local initiating event. Gap: EVT-3.
45. DONE - forwards target `shutdownStrategy()`; no local initiating event. Gap: EVT-3.
46. DONE - forwards target `emergencyWithdraw(amount)`; no local initiating event. Gap: EVT-3.
47. DONE - forwards target `update_max_debt_for_strategy(strategy, 0)`; no local initiating event. Gap: EVT-3.
48. DONE - calls controller settlement and strategy reports; emits `SettledAndReported(caller, trancheCount)` after downstream calls. Safe.

Coverage matrix:

| Function | Contract | Modifies State? | Has Event? | Event Params Match State Changes? | Gap? |
|---|---|---:|---:|---|---|
| `registerTranche` | TrancheController | Yes | Yes | Wrapper to `_registerTrancheAt`; emitted params match final tranche config. | No |
| `registerTrancheAt` | TrancheController | Yes | Yes | Wrapper to `_registerTrancheAt`; emitted priority is insertion index. | No |
| `_registerTrancheAt` | TrancheController | Yes | Yes | Emits tranche, priority, converted rate, excess share after writes. | No |
| `setReserveVault` | TrancheController | Yes | Yes | Emits new reserve vault after storage write. | No |
| `setTrancheTargetBps` | TrancheController | Yes | Yes | Emits final per-second rate; accrual side effect not emitted separately. | No |
| `setTrancheExcessShareBps` | TrancheController | Yes | Yes | Emits final BPS. | No |
| `unfreeze` | TrancheController | Yes | Yes | Emits tranche and `false` after write. | No |
| `fundReserve` | TrancheController | External effect | Yes | Emits funder and asset amount. | No |
| `withdrawReserve` | TrancheController | External effect | Yes | Emits receiver and share amount; name/comment make shares clear. | No |
| `depositFromTranche` | TrancheController | Yes | No local | Tranche/Yearn events cover user flow, not controller baseline. | Caveat |
| `withdrawFromTranche` | TrancheController | Yes | No local | Tranche/Yearn events cover user flow, not controller baseline/received. | Caveat |
| `realizeExcess` | TrancheController | Yes | Conditional | Emits nonzero realized excess after write. | No |
| `settle` | TrancheController | Yes | Partial | Aggregate PnL and loss events emitted; profit unfreeze/pending excess not fully emitted. | Yes |
| `_drawReserveToMain` | TrancheController | Yes | No local | Internal only; downstream reserve/main vault events exist. | Caveat |
| `setHook` | TrancheStrategy | Yes | Yes | Emits new hook after write. | No |
| `_deployFunds` | TrancheStrategy | External effect | No local | Delegated to controller/vault flow. | No |
| `_freeFunds` | TrancheStrategy | External effect | No local | Delegated to controller/vault flow. | No |
| `_harvestAndReport` | TrancheStrategy | External effect | Delegated | Controller emits `ExcessRealized` when nonzero; Yearn report emits inherited events. | No |
| `_postDepositHook` | TrancheStrategy | External effect | Delegated | Hook bucket state silent by design. | No |
| `_postWithdrawHook` | TrancheStrategy | External effect | Delegated | Hook bucket state silent by design. | No |
| `constructor` | LockedTrancheStrategy | Yes | Yes | Emits initial cooldown/window values. | No |
| `setCooldownDuration` | LockedTrancheStrategy | Yes | Yes | Emits final duration. | No |
| `setWithdrawalWindow` | LockedTrancheStrategy | Yes | Yes | Emits final window. | No |
| `startCooldown` | LockedTrancheStrategy | Yes | Yes | Emits user, shares, cooldown end, window end. | No |
| `cancelCooldown` | LockedTrancheStrategy | Yes | Yes | Emits user after delete. | No |
| `_postWithdrawHook` | LockedTrancheStrategy | Yes | No local | Withdrawal burn events plus cooldown view cover state; no standalone consumption event. | Caveat |
| `setDepositLimit` | Hook | Yes | Yes | Emits target and final limit. | No |
| `setRateLimitWindow` | Hook | Yes | Yes | Emits final window. | No |
| `setDepositRateLimit` | Hook | Yes | Yes | Emits target and final rate. | No |
| `setWithdrawRateLimit` | Hook | Yes | Yes | Emits target and final rate. | No |
| `setOpen` | Hook | Yes | Yes | Emits final boolean. | No |
| `setAllowed` | Hook | Yes | Yes | Emits allowee and final boolean. | No |
| `post_deposit` | Hook | Yes | No | High-frequency bucket consumption; no event. | Caveat |
| `post_withdraw` | Hook | Yes | No | High-frequency bucket consumption; no event. | Caveat |
| `_consume` | Hook | Yes | No | Internal helper only. | No |
| `newTrancheStrategy` | TrancheFactory | Yes | Yes | Emits deployed tranche and constructor config. | No |
| `newLockedTrancheStrategy` | TrancheFactory | Yes | Yes | Emits deployed tranche and constructor config. | No |
| `setAddresses` | TrancheFactory | Yes | No | No event for changed future deployment roles. | Yes |
| `_configureStrategy` | TrancheFactory | External effect | Inherited target events | Strategy setters emit config events. | No |
| `grantRole` | Authorizer | Yes | Inherited | OZ events cover role grants/revokes. | No |
| `_grantTwoStepRole` | Authorizer | Yes | Inherited | OZ events cover live/pending role mutation. | No |
| `setRoleAdmin` | Authorizer | Yes | Inherited | OZ `RoleAdminChanged`. | No |
| `pauseVault` | EmergencyAdmin | External effect | Target only | Target event likely, no local caller/action event. | Yes |
| `shutdownVault` | EmergencyAdmin | External effect | Target only | Target event likely, no local caller/action event. | Yes |
| `shutdownStrategy` | EmergencyAdmin | External effect | Target only | Target event likely, no local caller/action event. | Yes |
| `emergencyWithdraw` | EmergencyAdmin | External effect | Target only | Target event may omit initiating admin/action context. | Yes |
| `zeroMaxDebtForStrategy` | EmergencyAdmin | External effect | Target only | Target event likely, no local caller/action event. | Yes |
| `settleAndReport` | Keeper | External effect | Yes | Emits caller and tranche count after downstream settle/reports. | No |

Coverage gate: 48 enumerated, 48 processed.

## STEP 2 - Parameter Accuracy

Enumerated event-emitting targets:
1. `TrancheRegistered`
2. `ReserveVaultSet`
3. `TrancheTargetRateSet`
4. `TrancheExcessShareSet`
5. `TrancheFrozenSet`
6. `TrancheLoss`
7. `ReserveFunded`
8. `ReserveSwept`
9. `Settled`
10. `ExcessRealized`
11. `SetHook`
12. `CooldownDurationUpdated`
13. `WithdrawalWindowUpdated`
14. `CooldownStarted`
15. `CooldownCancelled`
16. `DepositLimitSet`
17. `RateLimitWindowSet`
18. `DepositRateLimitSet`
19. `WithdrawRateLimitSet`
20. `OpenSet`
21. `AllowedSet`
22. `NewTrancheStrategy`
23. `NewLockedTrancheStrategy`
24. OZ `RoleGranted` / `RoleRevoked` / `RoleAdminChanged`
25. `SettledAndReported`

Processing markers:
1. DONE - parameters include registered tranche, inserted priority, final per-second rate, final excess share. Priority shifts of lower-priority tranches are not individually emitted; safe because ordering is queryable and the insertion event provides the changed index.
2. DONE - final reserve vault address emitted after validation and write.
3. DONE - final stored rate emitted after `_accrue` and rate write. Does not emit input BPS; stored WAD rate is the authoritative state.
4. DONE - final BPS emitted after write.
5. DONE - loss branch emits `true`; manual unfreeze emits `false`. Profit branch does not emit `false`; EVT-2.
6. DONE - emits combined pending/baseline loss absorbed by tranche. Correct final absorbed amount.
7. DONE - emits caller and requested asset amount after reserve deposit. ERC4626 shares are not included; event name is asset funding.
8. DONE - emits receiver and `_shares`, not underlying assets. The function transfers shares, so parameter is accurate.
9. DONE - emits aggregate signed PnL after waterfall. It is intentionally not per-tranche.
10. DONE - emits caller tranche and moved amount after `pendingExcess` is cleared and baseline increased.
11. DONE - emits new hook after storage write.
12. DONE - emits new cooldown duration after write.
13. DONE - emits new withdrawal window after write.
14. DONE - emits user, shares, and computed final timestamps after write. Indexed `user` supports filtering.
15. DONE - emits user after deletion. No old shares/timestamps; acceptable due view-before-action and low monitoring need.
16. DONE - emits target and final limit.
17. DONE - emits final global window.
18. DONE - emits target and final deposit rate.
19. DONE - emits target and final withdraw rate.
20. DONE - emits final open boolean.
21. DONE - emits allowee and final boolean.
22. DONE - emits new tranche, asset, controller, hook, governance. Does not include management/fee recipient/keeper used by `_configureStrategy`; inherited strategy config events cover these fields.
23. DONE - emits new tranche, asset, controller, hook, governance, cooldown duration, withdrawal window. Inherited config events cover management/fee recipient/keeper.
24. DONE - inherited OpenZeppelin events have canonical role/account/sender/admin parameters.
25. DONE - emits caller and tranche count after all calls. Does not include individual tranche addresses; controller and strategy events provide detail.

Coverage gate: 25 enumerated, 25 processed.

## STEP 3 - Findings

### [EVT-1] `TrancheFactory.setAddresses` silently rotates future deployment authorities

Severity: Low
Confidence: High
Source: `src/TrancheFactory.sol:89-95`

`setAddresses(address _management, address _performanceFeeRecipient, address _keeper)` updates all three mutable factory-level addresses used by subsequent `newTrancheStrategy` and `newLockedTrancheStrategy` deployments, but the function emits no local event. These fields determine the pending management, fee recipient, and keeper assigned in `_configureStrategy`, so an off-chain registry or governance monitor cannot reconstruct when future deployment authorities changed from factory logs.

Impact: monitoring and indexing gap for privileged deployment configuration. The issue does not directly change already deployed tranches and does not bypass the `msg.sender == management` check, so the security impact is limited to observability and delayed detection.

Recommendation: add an event such as `AddressesSet(address indexed management, address indexed performanceFeeRecipient, address indexed keeper)` and emit it after the three writes. Consider including previous values if governance monitoring needs diff-style alerts.

### [EVT-2] Profitable settlement silently unfreezes tranches and records per-tranche pending excess without per-tranche events

Severity: Low
Confidence: High
Source: `src/TrancheController.sol:497-515`, `src/TrancheController.sol:562`

During profitable `settle()`, the controller loops over every tranche, clears `tranche.frozen` when set, and adds each tranche's excess share to `pendingExcess`. The function emits only aggregate `Settled(pnl)`. The explicit `unfreeze(address)` path emits `TrancheFrozenSet(tranche, false)`, and the loss path emits `TrancheFrozenSet(tranche, true)` plus `TrancheLoss`, but the automatic profitable unfreeze path does not emit the same state transition.

Impact: off-chain monitors that track frozen status from events can remain stale after profitable settlement restores accrual. Indexers also cannot derive per-tranche `pendingExcess` allocations from logs without replaying the full tranche list and BPS configuration.

Recommendation: in the profit branch, emit `TrancheFrozenSet(trancheAddress, false)` when a frozen tranche is cleared. Consider adding a per-tranche `ExcessAllocated(address indexed tranche, uint256 amount)` event when `share > 0`, or explicitly document that `Settled(pnl)` requires state reads/replay for per-tranche allocations.

### [EVT-3] EmergencyAdmin privileged forwards have no local action events

Severity: Low
Confidence: Medium
Source: `src/periphery/EmergencyAdmin.sol:34-59`

`EmergencyAdmin` is the protocol's central emergency entry point, but all five privileged actions only forward to Yearn vault/strategy targets and emit no local event from the initiating contract:

- `pauseVault(address _target)`
- `shutdownVault(address _vault)`
- `shutdownStrategy(address _strategy)`
- `emergencyWithdraw(address _strategy, uint256 _amount)`
- `zeroMaxDebtForStrategy(address _vault, address _strategy)`

The target contracts are expected to emit events such as `UpdatePaused`, `Shutdown`, `StrategyShutdown`, or `UpdatedMaxDebtForStrategy`, but those logs are target-scoped and may not include the `EmergencyAdmin` caller intent, the protocol role path, or all action parameters in a uniform schema.

Impact: incident response and alerting systems must monitor every possible target contract and infer that the yTranche EmergencyAdmin initiated the action. This increases the chance of missed or delayed emergency-operation alerts, especially for `emergencyWithdraw` where target event semantics were not verified in local source.

Recommendation: add local events such as `VaultPaused(target, caller)`, `VaultShutdown(vault, caller)`, `StrategyShutdown(strategy, caller)`, `EmergencyWithdraw(strategy, amount, caller)`, and `MaxDebtZeroed(vault, strategy, caller)` and emit them after successful target calls.

## STEP 4 - Cross-Contract Event Gaps

Enumerated cross-contract flows:
1. Tranche deposit path: `TrancheStrategy._deployFunds` -> `TrancheController.depositFromTranche` -> Yearn vault deposit
2. Tranche withdrawal path: `TrancheStrategy._freeFunds` -> `TrancheController.withdrawFromTranche` -> Yearn vault redeem
3. Report path: `TrancheStrategy._harvestAndReport` -> `TrancheController.realizeExcess`
4. Settlement and report batching: `Keeper.settleAndReport` -> controller `settle` -> each tranche `report`
5. Hook metering: Yearn vault/tranche hooks -> `Hook.post_deposit` / `Hook.post_withdraw`
6. Factory deployment: factory -> strategy constructor -> inherited tokenized-strategy config setters
7. Emergency forwards: `EmergencyAdmin` -> Yearn vault/strategy targets
8. Reserve loss draw: `TrancheController.settle` -> reserve vault redeem -> main vault deposit

Processing markers:
1. DONE - user-level deposit emits inherited ERC4626/strategy/vault events; controller baseline increase is silent but the initiating strategy is `msg.sender` and the deposit flow is reconstructable. SAFE caveat.
2. DONE - user-level withdraw emits inherited events; controller baseline debit and final received amount are silent locally. SAFE caveat because loss passthrough is reflected in withdrawal output and vault events.
3. DONE - nonzero excess realization emits `ExcessRealized` in controller and inherited report events from strategy. SAFE.
4. DONE - keeper emits batch summary after downstream calls; controller emits settlement events. Gap only for auto-unfreeze/pending excess inside controller, captured in EVT-2.
5. DONE - rate-limit bucket consumption is silent, but emitting every hook consumption would add high-frequency gas/log cost; limits are queryable and setter events cover configuration. SAFE.
6. DONE - factory deployment events identify tranche/config; inherited strategy setter events identify keeper/emergency/pending-management. Gap only for pre-deployment mutable factory addresses, captured in EVT-1.
7. DONE - target events likely exist for most Yearn actions, but no local uniform EmergencyAdmin event. EVT-3.
8. DONE - reserve/main vault ERC4626 events reveal asset movement; aggregate `Settled(pnl)` reveals settlement trigger. No standalone reserve draw amount event; SAFE caveat.

Coverage gate: 8 enumerated, 8 processed.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| EVT-1 | `src/TrancheFactory.sol:89-95` | Future deployment authorities are updated without emitting any factory event. | Live | Low | Authorized management calls `setAddresses`. | Off-chain monitors cannot reconstruct factory authority changes from logs. |
| EVT-2 | `src/TrancheController.sol:497-515` | Profit settlement mutates tranche `frozen`/`pendingExcess` state while emitting only aggregate `Settled`. | Live | Low | Keeper calls profitable `settle()` after one or more tranches are frozen or have excess share. | Event-derived tranche status/allocation can be stale or incomplete. |
| EVT-3 | `src/periphery/EmergencyAdmin.sol:34-59` | Central emergency forwards rely on target events and emit no local action event. | Live | Low | Authorized emergency/management role calls a forwarding function. | Incident monitors must infer initiating protocol action across target logs. |

## SAFE Coverage Reviews

- SAFE: `TrancheController` admin setters generally emit final state after writes. `ReserveVaultSet`, `TrancheTargetRateSet`, `TrancheExcessShareSet`, `TrancheFrozenSet(false)`, `ReserveFunded`, and `ReserveSwept` parameters match their corresponding storage/external-effect semantics.
- SAFE: `TrancheController.depositFromTranche` and `withdrawFromTranche` do not emit local accounting events, but they are restricted to registered tranche strategies and are normally reached through inherited strategy deposit/withdraw flows that emit ERC4626/share-transfer style events. This is an observability caveat, not a standalone reportable issue in core mode.
- SAFE: `Hook` setter events are complete and parameter-accurate. The silent bucket consumption in `post_deposit`/`post_withdraw` is a deliberate high-frequency metering path; configuration is evented and current bucket state is publicly queryable.
- SAFE: `LockedTrancheStrategy` emits lifecycle events for cooldown creation and cancellation. The withdrawal-time decrement/delete in `_postWithdrawHook` is not separately evented, but it coincides with a withdrawal/burn path and current cooldown status is externally readable.
- SAFE: `Authorizer` uses OpenZeppelin AccessControl event paths for regular role grants, two-step core-role finalization, revokes, and admin changes. No local duplicate event is necessary.
- SAFE: `Keeper.settleAndReport` emits a summary event after downstream controller settlement and tranche reports complete. Missing per-tranche settlement allocation detail is attributed to `TrancheController.settle`, not the keeper wrapper.

DONE: 3 event coverage gaps found across 48 functions analyzed.
