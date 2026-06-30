# Semi-Trusted Roles Breadth Analysis

## Scope and Method

Focus area: `semi_trusted_roles` for in-scope EVM production contracts only.

Methodology followed: `/Users/dudesahn/.codex/plamen/agents/skills/evm/semi-trusted-roles/SKILL.md`.

Artifacts read: `recon_summary.md`, `attack_surface.md`, `design_context.md`, `contract_inventory.md`, `function_list.md`, `state_variables.md`, `build_status.md`, docs summary, and scope notes. I did not read other `analysis_*.md` files.

Tooling note: the methodology requests Slither enumeration for privileged functions, but `slither` is not installed in this environment (`zsh: command not found: slither`). I validated role enumeration with the prior `function_list.md` artifact plus a direct `rg` scan for `isAuthorized`, `hasRole`, `onlyManagement`, `msg.sender ==`, and privileged setters over in-scope `src/` production files.

Validation run: `forge test --no-auto-detect --match-test 'test_inv_excessPending_untilReport|test_inv_autoUnfreeze_onProfitableSettle|test_reserveVault_migration' -vv` passed 3 tests. The first test confirms pending excess is excluded from live NAV between `settle()` and tranche `report()`.

## Role Permission Inventory

| Role / actor | Permission surface | Code evidence |
|---|---|---|
| Governance, via `isAuthorized(GOVERNANCE_ROLE)` or immutable `GOVERNANCE` | Register and priority-insert tranches, set reserve vault, set target rates, set excess shares, sweep reserve shares, rotate tranche hook | `src/TrancheController.sol:164`, `src/TrancheController.sol:181`, `src/TrancheController.sol:220`, `src/TrancheController.sol:234`, `src/TrancheController.sol:245`, `src/TrancheController.sol:284`, `src/TrancheStrategy.sol:77` |
| Management, via `isAuthorized(MANAGEMENT_ROLE)` / inherited `onlyManagement` / factory `management` | Unfreeze tranches, set hook limits/gates, set cooldown duration/window, shutdown vaults/strategies through `EmergencyAdmin`, update factory config for future deployments | `src/TrancheController.sol:256`, `src/Hook.sol:118`, `src/Hook.sol:125`, `src/Hook.sol:134`, `src/Hook.sol:143`, `src/Hook.sol:156`, `src/Hook.sol:163`, `src/LockedTrancheStrategy.sol:107`, `src/LockedTrancheStrategy.sol:114`, `src/periphery/EmergencyAdmin.sol:40`, `src/periphery/EmergencyAdmin.sol:45`, `src/TrancheFactory.sol:89` |
| Keeper, via `isAuthorized(KEEPER_ROLE)` | Call standalone controller `settle()` or batch `settleAndReport()` over all tranches | `src/TrancheController.sol:482`, `src/periphery/Keeper.sol:19` |
| Emergency operator, via `isAuthorized(EMERGENCY_ROLE)` | Pause arbitrary vault/strategy-like target, call strategy emergency withdraw, set a vault strategy max debt to zero | `src/periphery/EmergencyAdmin.sol:34`, `src/periphery/EmergencyAdmin.sol:51`, `src/periphery/EmergencyAdmin.sol:57` |
| Default admin | Grant/revoke roles and change non-core role admins; governance and default admin begin equal but can diverge | `src/periphery/Authorizer.sol:52`, `src/periphery/Authorizer.sol:71`, `src/periphery/Authorizer.sol:93`, `src/periphery/Authorizer.sol:130` |

Important boundary: `Authorizer.isAuthorized(role, account)` passes if `account` has the requested role or has `GOVERNANCE_ROLE`, so governance is a runtime superuser for all contracts using `isAuthorized` (`src/periphery/Authorizer.sol:75`).

## [STR-1] Keeper can leave settled excess outside live NAV, enabling depositors to dilute pre-settlement tranche holders

**Finding**: CONFIRMED

**Severity**: High

**Role**: `KEEPER_ROLE`

**Affected locations**:
- `src/TrancheController.sol:482` - keeper-gated standalone `settle()`
- `src/periphery/Keeper.sol:19` - optional batching helper calls `settle()` then `report()` for every tranche
- `src/TrancheController.sol:497` - profit path records tranche shares of profit as `pendingExcess`
- `src/TrancheController.sol:447` - only the tranche `report()` path realizes `pendingExcess` into baseline
- `src/TrancheStrategy.sol:101` - `_harvestAndReport()` realizes pending excess during Yearn report
- `src/TrancheStrategy.sol:97` - strategy live NAV uses `CONTROLLER.liveAssets(address(this))`, which excludes pending excess

**Issue**:
`settle()` is directly callable by any authorized keeper and can be executed without the `Keeper.settleAndReport()` helper. On a profitable settlement, controller records profit into `pendingExcess` but intentionally excludes it from `liveAssets()` until the tranche reports. During this gap, new deposits mint shares against a lower strategy NAV, then later share pro rata in the pending excess once `report()` realizes it.

The repository test `test_inv_excessPending_untilReport` documents the behavior: after `_settle()`, B has pending excess while live NAV remains flat; after `_reportTranches()`, pending is cleared and live NAV rises. This is safe only if settlement and report are treated as an atomic economic operation or if deposits are blocked between them.

**Attack scenario B / parameter-sequence abuse**:
1. The Yearn main vault has profit relative to tranche claims.
2. Keeper calls `TrancheController.settle()` directly instead of `Keeper.settleAndReport()`.
3. Profit is assigned to `pendingExcess` for one or more tranches, but those amounts are excluded from strategy `totalAssets`.
4. The keeper, an affiliated user, or any mempool observer deposits into the tranche before `report()`.
5. The tranche later reports and realizes the pending excess into baseline.
6. New shares minted after settlement but before report capture part of value economically earned before their deposit.

**Maximum damage**:
Up to the affected tranche's pending excess can be redistributed from pre-settlement holders to post-settlement depositors, bounded by deposit caps/rate limits and available capital. With large enough cap headroom, a large post-settle deposit can take a substantial fraction of the next report's realized profit.

**Timing vectors**:
- Keeper can choose standalone `settle()` rather than the atomic helper.
- Users can monitor settlement and deposit before report.
- Keeper can delay report after settlement to create a predictable stale-rate window.

**Parameter vectors**:
- No direct malicious parameter is needed. The abuse is in sequencing: `settle()` without immediate `report()`.

**Omission vectors**:
- Keeper omission of `report()` leaves pending excess in a state that is included in future `totalClaims()` but excluded from user-facing live NAV.

**User exploit vectors**:
- Scenario D/G applies: users can observe a keeper settlement and enter at a stale same-chain rate before the discrete report update.
- This does not require privileged access once a keeper opens the gap.

**Mitigations present**:
- `Keeper.settleAndReport()` offers an intended atomic helper.
- `settle()` includes pending excess in `totalClaims()`, preventing double distribution on repeated settles.

**Mitigations missing / recommendation**:
- Make profit settlement and tranche reporting atomic for externally authorized keepers, or restrict direct `settle()` to a trusted governance/admin path.
- Alternatively, block deposits into tranches with nonzero `pendingExcess` until `report()` completes, or include pending excess in deposit share pricing while still locking profit in report accounting.

## [STR-2] Management can manually unfreeze loss-hit tranches without solvency/profit recovery, restarting unfunded accrual

**Finding**: CONFIRMED

**Severity**: Medium

**Role**: `MANAGEMENT_ROLE`

**Affected locations**:
- `src/TrancheController.sol:256` - `unfreeze(address)` is management-gated
- `src/TrancheController.sol:260` - clears `frozen` unconditionally
- `src/TrancheController.sol:261` - resets `lastAccrual`
- `src/TrancheController.sol:545` - losses debit baseline
- `src/TrancheController.sol:555` - any absorbed loss freezes tranche accrual
- `src/TrancheController.sol:505` - profitable settlement auto-unfreezes frozen tranches
- `src/TrancheController.sol:593` - frozen tranche live NAV is exactly baseline; unfrozen tranche accrues target over time

**Issue**:
Loss settlement freezes any tranche that absorbed pending or baseline loss. The profit path has a natural recovery condition: only a strictly profitable settlement auto-unfreezes frozen tranches. Separately, management can call `unfreeze(_tranche)` at any time with no check that the system has recovered, that the tranche is fully covered, or that a profitable settlement occurred.

Once unfrozen, a tranche resumes target accrual from its reduced baseline. If the main vault has not actually recovered, that accrual is an unfunded claim against shared vault assets. The tranche can expose the inflated live NAV to users before the next loss settlement, and subsequent settlement pushes the resulting shortfall through the junior-to-senior loss waterfall.

**Attack scenario A / timing abuse**:
1. A loss settlement freezes one or more tranches after debiting pending/baseline.
2. Management calls `unfreeze()` before the main vault has recovered enough to support resumed target accrual.
3. Time passes; `_liveAssetsView()` increases the tranche claim by target accrual.
4. Holders of the unfrozen tranche withdraw or wait for the next settlement.
5. The added claim is funded by shared main-vault assets or later recognized as a loss against lower-priority tranches first.

**Maximum damage**:
The maximum value at risk is the unfunded target accrual accumulated after premature unfreeze, plus any withdrawals executed before a correcting settlement. Damage is bounded by configured target rates, elapsed time, tranche baseline, hook withdraw caps, and Yearn vault deliverable liquidity.

**Timing vectors**:
- Management can choose when to restart accrual after loss.
- The role can time unfreeze before withdrawals or before/after keeper settlement.

**Parameter vectors**:
- The only parameter is `_tranche`; management can choose which loss-hit tranche resumes accrual first.

**Omission vectors**:
- If management does not unfreeze, affected tranche holders stop target accrual until profitable auto-unfreeze. That is an intended safety mode after losses.

**User exploit vectors**:
- Users holding a prematurely unfrozen tranche can withdraw during the unfunded accrual window before keeper settlement re-prices the system.
- Users can also watch for `TrancheFrozenSet(false)` and position around resumed accrual.

**Mitigations present**:
- Only management or governance-superuser can call `unfreeze()`.
- Auto-unfreeze already exists on profitable settlement.

**Mitigations missing / recommendation**:
- Gate manual `unfreeze()` on a solvency/coverage condition, e.g. tranche coverage equals claim after accrual or recent profitable settlement.
- Consider removing manual unfreeze for loss-hit tranches, or make it governance/timelock-only with explicit evented rationale.

## [STR-3] Reserve vault rotation can be griefed by unsolicited old reserve-share transfers

**Finding**: CONFIRMED

**Severity**: Medium

**Actor direction**: user exploiting admin preconditions

**Affected locations**:
- `src/TrancheController.sol:220` - governance-gated `setReserveVault`
- `src/TrancheController.sol:224` - old reserve vault must be empty before rotation
- `src/TrancheController.sol:225` - precondition checks `reserveVault.balanceOf(address(this)) == 0`
- `src/TrancheController.sol:284` - governance can sweep reserve shares with `withdrawReserve`
- `src/TrancheController.sol:286` - sweep transfers reserve shares, not underlying

**Issue**:
Changing or clearing the reserve vault requires the controller's share balance in the current reserve vault to be exactly zero. ERC4626 shares are ERC20-like in the assumed interface and can generally be transferred directly. An external holder of the old reserve share token can transfer even a dust share amount to the controller before `setReserveVault()` executes, causing the empty-reserve precondition to revert.

Governance can recover by calling `withdrawReserve()` again, but if `withdrawReserve()` and `setReserveVault()` are separate transactions, an attacker can repeatedly front-run the rotation with dust share transfers. There is no atomic sweep-and-set path and no ability to ignore/burn unsolicited old shares.

**Attack scenario E / admin precondition grief**:
1. Governance sweeps all old reserve shares out of the controller.
2. Governance submits `setReserveVault(newVault)`.
3. A user front-runs by transferring one old reserve share unit to the controller.
4. `setReserveVault()` reverts on `reserveVault.balanceOf(address(this)) == 0`.
5. Governance must sweep again; the user can repeat while holding shares.

**Maximum damage**:
DoS of reserve migration/clearing while the attacker can source old reserve shares and front-run admin transactions. This can delay migration away from a degraded reserve vault and keep loss-backstop configuration stuck during an incident.

**Timing vectors**:
- User can target the public mempool window between sweep and reserve rotation.

**Parameter vectors**:
- No privileged parameter. The attacker uses ERC20 transfer semantics on the old reserve share token.

**Omission vectors**:
- If governance avoids migration, the old reserve remains configured. If the old reserve is paused, unsafe, or deprecated, settlement reserve behavior remains coupled to it.

**User exploit vectors**:
- Users do not profit directly unless they benefit from keeping the old reserve configuration, but they can grief a critical admin operation.

**Mitigations present**:
- Governance can call `withdrawReserve()` to remove unsolicited shares.
- The asset check on the new reserve protects against wrong-asset vaults.

**Mitigations missing / recommendation**:
- Add an atomic `sweepAndSetReserveVault(newVault, receiver)` governance function.
- Alternatively allow `setReserveVault()` to sweep any remaining old shares to a configured receiver before switching.

## Refuted / Bounded Role Concerns

**Hook post hooks are not directly griefable across buckets**: `post_deposit()` and `post_withdraw()` are externally callable, but bucket consumption is keyed by `msg.sender`; an untrusted caller can only consume its own bucket, not a tranche or the main vault bucket (`src/Hook.sol:222`, `src/Hook.sol:243`, `src/Hook.sol:258`). This is bounded unless a privileged actor rotates a tranche to a malicious hook.

**Emergency admin arbitrary targets are broad but documented**: `EmergencyAdmin` accepts arbitrary target addresses for pause/shutdown/emergency actions, but effects require the EmergencyAdmin contract to hold the corresponding Yearn-side permissions, as described in code comments (`src/periphery/EmergencyAdmin.sol:21`). This remains high operational risk on key compromise, but I did not classify it as a standalone code bug without production permission mapping.

**Role revocation exists**: non-core keeper/emergency roles are administered by `MANAGEMENT_ROLE`, and role removal uses `revokeRole` through OpenZeppelin AccessControl while `renounceRole` is disabled (`src/periphery/Authorizer.sol:69`, `src/periphery/Authorizer.sol:140`). I did not find an irrevocable semi-trusted role.

## Admin / Privileged Function Griefability Table

| Function | Preconditions | External/user-manipulable state? | Grief impact |
|---|---|---|---|
| `TrancheController.setReserveVault` | new vault asset matches `ASSET`; old reserve share balance is zero | YES - users can transfer old reserve shares to controller | Medium DoS of reserve migration. Finding [STR-3] |
| `TrancheController.registerTrancheAt` | unregistered tranche; index in range; total excess shares <= 10000 | Partly - existing config only, not user manipulated | No concrete user grief found |
| `TrancheController.setTrancheTargetBps` | tranche registered | No | No user grief found |
| `TrancheController.setTrancheExcessShareBps` | tranche registered; total excess shares <= 10000 | No | No user grief found |
| `TrancheController.withdrawReserve` | `_shares > 0`, receiver nonzero | Reserve share balance can be affected by donations, but extra balance does not block sweep | No blocking grief found |
| `TrancheController.unfreeze` | tranche registered | No direct user precondition | Role-abuse issue [STR-2], not user grief |
| `Hook` management setters | nonzero target for limit setters; nonzero window | No | No user grief found |
| `LockedTrancheStrategy` cooldown setters | duration <= 30 days; window >= 1 day | Existing cooldown records are user state but setter itself is not blocked | No revert grief found; parameter changes can affect user UX |
| `Keeper.settleAndReport` | every tranche report succeeds | YES - inherited strategy/report conditions or hook/external vault state may affect report | Potential system liveness risk, but no concrete local user grief proven in this pass |
| `EmergencyAdmin` functions | external target must accept call and recognize EmergencyAdmin authority | YES - target state/permissions external | Operational risk; no local user grief proven |

Enumeration completeness check:
- `rg` role-restricted/config count: 27 privileged or role-relevant functions/sites across in-scope production source.
- Functions analyzed in role inventory/table: 27.
- Slither count: unavailable because `slither` is not installed.

## Step Execution

**Step Execution**: 1 complete, 2 complete, 3 complete, 4 complete, 5 complete, 6 complete, 6b complete with Slither unavailable fallback.

| Step | Status | Notes |
|---|---|---|
| 1. Inventory Role Permissions | Complete | Governance, management, keeper, emergency, default admin, hook/tranche internal role boundaries inventoried. |
| 2. Analyze Within-Scope Abuse | Complete | Focused on settlement/report ordering, unfreeze authority, reserve rotation, hook limits, emergency controls. |
| 3. Model Attack Scenarios A/B/C | Complete | STR-1 models sequence/timing; STR-2 models timing/key compromise; STR-3 models user-side admin grief. |
| 4. Assess Mitigations | Complete | Existing role checks, atomic helper, auto-unfreeze, reserve sweep, and missing hard preconditions documented. |
| 5. Model User-Side Exploitation | Complete | Users can exploit stale pending-excess windows and grief reserve migration with old reserve shares. |
| 6. Precondition Griefability Check | Complete | Keeper/report and reserve-vault preconditions reviewed; reserve migration grief confirmed. |
| 6b. Admin Function Griefability | Complete with fallback | Slither unavailable; used function inventory plus direct role/modifier scan. |

## Residual Risk Notes

- Production role membership and Yearn-side permissions were not available locally. Emergency and management blast radius depends heavily on which multisigs/contracts actually hold Yearn `EMERGENCY_MANAGER`, `MAX_DEBT_MANAGER`, strategy keeper, and management authorities.
- Inherited Yearn TokenizedStrategy report restrictions and BaseHealthCheck gates were not exhaustively re-derived from `lib/`; I used them only where necessary to understand local call paths.
- Hook bucket keying appears locally intentional, but a deployment miswiring the main vault hook or rotating tranche hooks can invalidate the expected `msg.sender` buckets.
