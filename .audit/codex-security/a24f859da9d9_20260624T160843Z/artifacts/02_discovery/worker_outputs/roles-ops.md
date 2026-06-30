# Finding Discovery Worker Output: roles-ops

Scan id: `a24f859da9d9_20260624T160843Z`
Target: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Worker-owned rows/files: `src/periphery/Roles.sol`, `src/periphery/Authorized.sol`, `src/periphery/Authorizer.sol`, `src/periphery/EmergencyAdmin.sol`, `src/periphery/Keeper.sol`
Coverage rows addressed: `RW-006` Authorizer roles, `RW-007` Emergency operations

Per subtask instruction, this worker did not write shared `work_ledger.jsonl`, `raw_candidates.jsonl`, or per-candidate ledgers. Candidate evidence is returned here for parent aggregation.

## Full-file receipts

Read in full:

- `src/periphery/Roles.sol` lines 1-18
- `src/periphery/Authorized.sol` lines 1-38
- `src/periphery/Authorizer.sol` lines 1-168
- `src/periphery/EmergencyAdmin.sol` lines 1-60
- `src/periphery/Keeper.sol` lines 1-30

Supporting context read:

- Per-scan threat model lines covering governance/default-admin/management/keeper/emergency trust boundaries and emergency target assumptions.
- `artifacts/03_coverage/repository_coverage_ledger.md` rows `RW-006` and `RW-007`.
- `src/periphery/interfaces/IAuthorizer.sol` lines 1-14.
- `lib/openzeppelin-contracts/contracts/access/AccessControl.sol` lines 1-248, especially inherited `grantRole` and `revokeRole`.
- `lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol` lines 1-64.
- `lib/yearn-vaults-v3/contracts/interfaces/IVault.sol` lines 1-262 and `Roles.sol` lines 1-20.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol` emergency/keeper setter snippets around `requireEmergencyAuthorized`, `shutdownStrategy`, `setPaused`, `emergencyWithdraw`, `setKeeper`, and `setEmergencyAdmin`.
- `script/Deploy.s.sol` lines 1-94.
- Focused tests: `src/test/Authorizer.t.sol` lines 1-314, `src/test/EmergencyAdmin.t.sol` lines 1-142, `src/test/Keeper.t.sol` lines 1-62, and relevant setup wiring lines.

## Candidates

### ROLE-001: Pending core-role holder can revoke the live core role and permanently brick governance or default-admin authority

Instance key: `access-control:src/periphery/Authorizer.sol:64`
Ledger row: `RW-006`
Taxonomy: `CWE-284`, `CWE-269`
Validation recommended: yes

Affected locations:

- `src/periphery/Authorizer.sol:64-67` `root_control`: `PENDING_GOVERNANCE_ROLE` is admin for `GOVERNANCE_ROLE`, and `PENDING_DEFAULT_ADMIN_ROLE` is admin for `DEFAULT_ADMIN_ROLE`.
- `src/periphery/Authorizer.sol:93-109` `entrypoint/wrapper`: custom `grantRole` special-cases core-role claims and pending-role single-holder setup, but there is no matching `revokeRole` override for core live roles.
- `src/periphery/Authorizer.sol:114-127` `root_control/recovery_control`: `_grantTwoStepRole` requires `getRoleMemberCount(role) == 1`; once a pending holder revokes the only live holder, later recovery through `grantRole(GOVERNANCE_ROLE, ...)` or `grantRole(DEFAULT_ADMIN_ROLE, ...)` reverts with `bad core role count`.
- `src/periphery/Authorizer.sol:129-138` `closest_control`: `setRoleAdmin` is default-admin only and locks the core role-admin graph, so it cannot recover a zero-holder core role.
- `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162` `sink`: inherited `revokeRole` lets any holder of `getRoleAdmin(role)` revoke `role` from `account`.
- `lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol:60-62` `sink`: inherited enumerable `_revokeRole` removes the account from the tracked member set, making the core role count zero.

Attacker source or privileged boundary:

- A holder of `PENDING_GOVERNANCE_ROLE` or `PENDING_DEFAULT_ADMIN_ROLE` after being nominated by the current governance/default-admin holder, or after that pending key is compromised during a handoff.

Broken control or sink:

- The two-step handoff design treats pending roles as claim-only roles, but the constructor makes the pending role the full AccessControl admin of the live core role. Since `Authorizer` disables `renounceRole` but does not override `revokeRole`, a pending holder can call inherited `revokeRole(liveCoreRole, currentLiveHolder)` without granting a replacement.

Impact:

- For `GOVERNANCE_ROLE`, the pending holder can reduce governance membership to zero. Governance-only ytranche controls such as tranche registration/configuration and reserve governance actions become unreachable, and governance no longer satisfies `isAuthorized` superuser checks.
- For `DEFAULT_ADMIN_ROLE`, the pending holder can reduce default-admin membership to zero. Role membership and role-admin management become unrecoverable through the public API, including future management membership changes.
- The bricked state is not self-healing: `_grantTwoStepRole` requires exactly one live member before it can grant a replacement.

Closest controls and why incomplete:

- `renounceRole` is disabled at `src/periphery/Authorizer.sol:140-143`, but inherited `revokeRole` remains live.
- Pending roles are single-holder on grant at `src/periphery/Authorizer.sol:103-106`, but this only limits how many pending holders exist; it does not prevent the pending holder from revoking the live role.
- `_grantTwoStepRole` enforces single live holder before and after a normal claim at `src/periphery/Authorizer.sol:114-127`, but that same precondition makes recovery impossible after the inherited revoke path creates a zero-holder core role.
- `setRoleAdmin` locks the core role-admin graph at `src/periphery/Authorizer.sol:129-138`, which prevents an admin-graph rewrite but also cannot restore a missing core role.

Candidate-local validation evidence:

- Static proof is direct from inherited AccessControl semantics. `AccessControl.revokeRole` checks only that `msg.sender` has `getRoleAdmin(role)` and then calls `_revokeRole` (`AccessControl.sol:160-162`). `Authorizer` sets the live core role admins to the pending roles (`Authorizer.sol:64-67`) and never overrides `revokeRole`. Once revoked, `AccessControlEnumerable` removes the member (`AccessControlEnumerable.sol:60-62`), and `Authorizer._grantTwoStepRole` rejects future grants unless the live role count is exactly one (`Authorizer.sol:116`).
- Existing tests cover direct grant rejection and disabled renounce (`src/test/Authorizer.t.sol:124-145`) but do not cover pending-holder `revokeRole` against the live core role.
- Proof gap: no dynamic Foundry regression was added or run by this worker because the subtask allowed only the private output artifact to be written.

Attack-path facts:

1. Current governance calls `grantRole(PENDING_GOVERNANCE_ROLE, attacker)` or current default admin calls `grantRole(PENDING_DEFAULT_ADMIN_ROLE, attacker)`.
2. The pending holder calls inherited `revokeRole(GOVERNANCE_ROLE, oldGovernance)` or `revokeRole(DEFAULT_ADMIN_ROLE, oldDefaultAdmin)`.
3. The live core role member set becomes empty.
4. Any attempted recovery through `grantRole(GOVERNANCE_ROLE, newGov)` or `grantRole(DEFAULT_ADMIN_ROLE, newAdmin)` enters `_grantTwoStepRole` and reverts because `getRoleMemberCount(role) == 0`, not 1.

### ROLE-002: Pending core-role holder can redirect a claim to an arbitrary account and keep the pending role

Instance key: `access-control:src/periphery/Authorizer.sol:114`
Ledger row: `RW-006`
Taxonomy: `CWE-284`, `CWE-269`
Validation recommended: yes

Affected locations:

- `src/periphery/Authorizer.sol:64-67` `root_control`: pending roles are configured as admins for the corresponding live core roles.
- `src/periphery/Authorizer.sol:93-100` `entrypoint/wrapper`: `grantRole(GOVERNANCE_ROLE, account)` and `grantRole(DEFAULT_ADMIN_ROLE, account)` both delegate to `_grantTwoStepRole` with arbitrary `account`.
- `src/periphery/Authorizer.sol:114-123` `root_control/sink`: `_grantTwoStepRole` grants the live role to `account`, then revokes the pending role from `account`, not from `msg.sender`, and does not require `account == msg.sender` or `hasRole(pendingRole, account)`.
- `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:145-146` `sink`: inherited `super.grantRole` checks whether `msg.sender` has the admin role; it does not require the grantee `account` to hold the admin/pending role.
- `src/test/Authorizer.t.sol:14-35` and `src/test/Authorizer.t.sol:58-79` `closest_test_control`: tests cover normal self-claim for governance/default admin but not redirected claims where pending holder grants the live role to a third party.

Attacker source or privileged boundary:

- A holder of `PENDING_GOVERNANCE_ROLE` or `PENDING_DEFAULT_ADMIN_ROLE` during a two-step handoff.

Broken control or sink:

- The claim path is not bound to the nominated pending account. A pending holder can choose any nonzero `account` as the new live governance/default-admin holder. If that chosen account is not the pending holder, the actual pending holder is not cleared and keeps the admin role for later live-role replacement.

Impact:

- The nominated pending holder can redirect governance/default-admin authority to an arbitrary third-party address that the current live holder did not nominate as pending.
- If `account != msg.sender`, the pending holder remains in `PENDING_GOVERNANCE_ROLE` or `PENDING_DEFAULT_ADMIN_ROLE`, leaving a latent ability to replace the live core holder again until the new live holder notices and explicitly revokes the stale pending role.
- For governance, this can expand runtime superuser authority over all `isAuthorized`-gated ytranche operations. For default admin, this can redirect role membership and role-admin control.

Closest controls and why incomplete:

- `_grantTwoStepRole` blocks zero-address and no-op self-claims at `src/periphery/Authorizer.sol:115-120`, but it does not bind `account` to the pending caller.
- `_grantTwoStepRole` asserts the live role is single-holder after the transfer at `src/periphery/Authorizer.sol:125-126`, but a single live holder can still be the wrong account, and the stale pending holder can remain.
- Pending roles are single-holder when granted at `src/periphery/Authorizer.sol:103-106`, but the single pending holder can use the live-role admin power for arbitrary grantees.

Candidate-local validation evidence:

- Static proof is direct from call semantics. A pending holder satisfies `super.grantRole(role, account)` because AccessControl checks `msg.sender` for the admin role (`AccessControl.sol:145-146`). `_grantTwoStepRole` then clears the pending role from `account` (`Authorizer.sol:122`), so when `account` is a third party, the pending caller remains pending and can repeat the operation.
- Existing tests assert normal self-claim clears pending (`src/test/Authorizer.t.sol:29-35`, `src/test/Authorizer.t.sol:75-79`) and that stray non-pending callers cannot claim (`src/test/Authorizer.t.sol:24-28`, `src/test/Authorizer.t.sol:71-73`). They do not cover pending caller -> third-party grantee.
- Proof gap: no dynamic Foundry regression was added or run by this worker because the subtask allowed only the private output artifact to be written.

Attack-path facts:

1. Current governance/default admin nominates `attacker` as pending.
2. `attacker` calls `grantRole(GOVERNANCE_ROLE, accomplice)` or `grantRole(DEFAULT_ADMIN_ROLE, accomplice)`.
3. AccessControl permits the call because `attacker` holds the pending admin role.
4. `_grantTwoStepRole` installs `accomplice` as the only live core-role holder and revokes the pending role from `accomplice`, which is a no-op if `accomplice` was not pending.
5. `attacker` remains pending and can later replace `accomplice` or any subsequent live holder through the same path until explicitly revoked by the live holder.

## No-candidate / coverage dispositions

### RW-006: Authorizer roles

Disposition: candidates found (`ROLE-001`, `ROLE-002`).

Additional role-scope checks that did not produce separate candidates:

- `Roles.sol` only defines deterministic role identifiers (`GOVERNANCE_ROLE`, `MANAGEMENT_ROLE`, `KEEPER_ROLE`, `EMERGENCY_ROLE`) at lines 13-18.
- `Authorized.sol` rejects a zero authorizer at lines 22-24 and delegates `isAuthorized`/`hasRole` checks to the immutable `AUTHORIZER` at lines 27-36.
- `Authorizer.isAuthorized` deliberately makes governance the runtime superuser at lines 75-78, matching the threat model.
- Management administers keeper and emergency roles by constructor wiring at `Authorizer.sol:69-72`; tests show management can grant/revoke keeper and emergency (`src/test/Authorizer.t.sol:260-284`) while management, emergency, and keeper do not imply one another (`src/test/Authorizer.t.sol:217-258`).
- Default admin controls non-core role admins and core role-admin rewrites are blocked at `Authorizer.sol:129-138`; tests cover default-admin-only `setRoleAdmin` and locked core rewrites (`src/test/Authorizer.t.sol:156-198`).

### RW-007: Emergency operations

Disposition: no standalone candidate from this worker-owned file set.

Evidence and closure:

- Every `EmergencyAdmin` external action is locally role-gated: `pauseVault` requires `EMERGENCY_ROLE` (`EmergencyAdmin.sol:34-35`), `shutdownVault` requires `MANAGEMENT_ROLE` (`EmergencyAdmin.sol:40-41`), `shutdownStrategy` requires `MANAGEMENT_ROLE` (`EmergencyAdmin.sol:45-46`), `emergencyWithdraw` requires `EMERGENCY_ROLE` (`EmergencyAdmin.sol:51-52`), and `zeroMaxDebtForStrategy` requires `EMERGENCY_ROLE` (`EmergencyAdmin.sol:57-58`).
- `Authorized.isAuthorized` delegates the gate to `AUTHORIZER.isAuthorized(role, msg.sender)` (`Authorized.sol:27-30`), and `Authorizer.isAuthorized` only permits the strict role holder or governance superuser (`Authorizer.sol:75-78`).
- The sinks are halt/debt-limit operations on Yearn interfaces: `IVault.update_max_debt_for_strategy`, `IVault.setPaused`, and `IVault.shutdown_vault` are the target functions exposed in the Yearn vault interface (`IVault.sol:156-174`), and TokenizedStrategy requires `management` or `emergencyAdmin` for `shutdownStrategy`, `setPaused(true)`, and `emergencyWithdraw` in the inspected implementation snippets.
- The contract is target-agnostic, but effect still depends on external target permissions or target-specific emergency-admin configuration. Deployment/setup evidence grants the helper only the intended vault roles and installs it as the tranches' emergency admin: deploy script creates `EmergencyAdmin` at `script/Deploy.s.sol:41`, sets each tranche emergency admin at lines 62, 67, and 72, and instructs operators to grant vault `EMERGENCY_MANAGER | MAX_DEBT_MANAGER` at lines 90-92. Test setup mirrors the same vault role grant and tranche emergency-admin installation.
- Tests show unprivileged callers revert on every emergency entrypoint (`src/test/EmergencyAdmin.t.sol:114-127`), emergency role cannot call management-gated shutdowns (`src/test/EmergencyAdmin.t.sol:129-135`), and governance acts only through the explicit superuser rule (`src/test/EmergencyAdmin.t.sol:137-140`).

Residual risk / proof gap:

- The helper intentionally accepts arbitrary `_target`, `_vault`, and `_strategy` addresses. If operators grant this same `EmergencyAdmin` contract external Yearn roles on unrelated vaults or set it as emergency admin for unrelated strategies, ytranche `EMERGENCY_ROLE`/`MANAGEMENT_ROLE` holders could halt those unrelated targets. I treat that as an operational configuration precondition, not a standalone first-party code candidate, because the reviewed code has no untrusted source that can bypass the local role gates or the external Yearn permission checks.

### Keeper helper

Disposition: no standalone candidate from this worker-owned file set.

Evidence:

- `Keeper` requires a nonzero controller at construction (`Keeper.sol:14-16`).
- `settleAndReport` is gated by `isAuthorized(KEEPER_ROLE)` (`Keeper.sol:19`) before calling `CONTROLLER.settle()` and reporting every controller-priority tranche (`Keeper.sol:20-26`).
- Tests show unprivileged callers revert (`src/test/Keeper.t.sol:25-29`), keeper-role holders can call the helper (`src/test/Keeper.t.sol:31-38`), and the helper reports all configured tranches (`src/test/Keeper.t.sol:40-61`). Economic correctness of `settle`/`report` remains owned by the controller/strategy rows, not this helper row.
