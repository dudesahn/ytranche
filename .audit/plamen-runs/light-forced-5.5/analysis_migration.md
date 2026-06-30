# Migration analysis for ytranche

[MCP: TIMEOUT] Network/MCP unavailable; analysis is from local code and tests only.

Scope reviewed: `src/TrancheController.sol`, `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`, `src/Hook.sol`, `src/TrancheFactory.sol`, `src/periphery/Authorizer.sol`, and targeted tests in `src/test/`.

## Finding [MG-1]: Governance handoff does not migrate tranche hook authority

**Verdict**: CONFIRMED  
**Step Execution**: checkmark1,checkmark4f,checkmark5,checkmark6 | x4(no V1/V2 token split in scoped code)  
**Severity**: High  
**Location**: `src/TrancheStrategy.sol:46-47`, `src/TrancheStrategy.sol:60-80`, `src/TrancheFactory.sol:23-25`, `src/TrancheFactory.sol:50-76`, `src/periphery/Authorizer.sol:52-78`, `src/periphery/Authorizer.sol:93-127`

**Token Transition**:
- Old: current live `GOVERNANCE_ROLE` holder in `Authorizer`
- New: pending/live governance after a two-step handoff
- Mismatch Point: tranche `setHook()` is gated by immutable `GOVERNANCE`, not by `Authorizer`

**Description**: The system’s documented control plane migrates governance through `Authorizer`, but every tranche stores a separate immutable `GOVERNANCE` address and uses that address directly for `setHook()`. After a governance rotation, the new governor gains controller/hook/emergency authority through `Authorizer`, but cannot rotate tranche hooks. The retired governor keeps permanent hook-rotation power over every already-deployed tranche. The factory repeats the same mistake for future deployments by passing its own immutable `GOVERNANCE` into each new tranche.

**Impact**: A governance migration is incomplete. The protocol can believe an old governance key has been retired while that key still controls the user-facing policy contract for each tranche. A stale key can point a tranche at a malicious or incompatible hook and freeze deposits/withdrawals, bypass intended gating, or desynchronize tranche policy from the canonical controller/vault setup. Because the factory also hardcodes the old governance address, the issue persists across new tranche deployments after a handoff.

**Evidence**:
- `Authorizer` implements the intended live governance handoff via pending roles and `grantRole()` claim flow.
- `TrancheStrategy` instead checks `require(msg.sender == GOVERNANCE, "!governance")` in `setHook()`.
- `GOVERNANCE` is immutable and set once in the constructor.
- `TrancheFactory.newTrancheStrategy()` and `newLockedTrancheStrategy()` pass the factory’s immutable `GOVERNANCE` into each new tranche.

**Impact/Likelihood reasoning**:
- Impact is high because the hook is on the hot path for tranche deposits and withdrawals, and a stale privileged key remains active after an intended revocation event.
- Likelihood is medium: governance rotations are normal operational events, and this split-brain only appears during/after those migrations.

**Suggested remediation**:
- Replace tranche-local immutable governance with `Authorizer`-backed authorization, or at minimum add a governed `setGovernance`/`setHookAuthority` migration step for already-deployed tranches.
- Remove the factory’s separate immutable governance source so future deployments inherit the current shared authority model instead of a stale address.

## Finding [MG-2]: Factory operator migration is split from `Authorizer`, so future tranches can inherit stale management/keeper config

**Verdict**: CONFIRMED  
**Step Execution**: checkmark4f,checkmark6 | x1(no token-era change), x5(no external token mismatch)  
**Severity**: Medium  
**Location**: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:89-101`, `src/periphery/Authorizer.sol:52-72`

**Token Transition**:
- Old: factory-local `management` / `keeper` configuration
- New: post-migration operator set in `Authorizer`
- Mismatch Point: factory deployment defaults are not sourced from `Authorizer`

**Description**: The protocol’s runtime permissions are centralized in `Authorizer`, but the factory keeps a separate mutable `management` and `keeper` state and gates `setAddresses()` with `require(msg.sender == management)`. Rotating `MANAGEMENT_ROLE` in `Authorizer` does not rotate the factory manager. Future tranches deployed through the factory continue to receive whatever stale `management`, `keeper`, and fee-recipient values are stored in the factory until that separate state is migrated.

**Impact**: Operational migrations are easy to complete only partially. After a management handoff, the old factory manager may still control deployment defaults, and newly deployed tranches can come up with stale pending-management / keeper wiring. Governance still decides whether to register such a tranche, so this is weaker than [MG-1], but it is still a real privileged transition boundary that can silently poison future deployments during an ops migration.

**Evidence**:
- `Authorizer` gives `MANAGEMENT_ROLE` operational authority for live protocol config.
- `TrancheFactory` does not consult `Authorizer`; it uses its own `management` slot for `setAddresses()`.
- `_configureStrategy()` pushes the factory’s current `keeper`, `EMERGENCY_ADMIN`, and `management` into each new strategy.

**Impact/Likelihood reasoning**:
- Impact is medium because it affects future deployment canonicality rather than live tranche accounting.
- Likelihood is medium: management rotations are routine, and there is no onchain coupling enforcing that the factory migrates in lockstep.

**Suggested remediation**:
- Source factory admin from `Authorizer`, or add an explicit migration checklist and invariant test ensuring factory config is updated whenever operational roles move.
- Consider emitting and testing a “deployment config snapshot” so governance can detect stale factory state before registering a new tranche.

## No-issue notes

1. **No proxy/storage-layout migration surface in scoped contracts**  
   I did not find proxy, `initialize`, `reinitialize`, or storage-version upgrade logic in the in-scope production contracts. Most transition risk here is explicit address rotation and role handoff, not classic upgrade-layout corruption.

2. **Reserve vault rotation has an explicit anti-stranding gate**  
   `TrancheController.setReserveVault()` refuses to change the reserve while the controller still holds shares in the old reserve vault (`reserve not empty`), and `withdrawReserve()` provides a direct sweep path for those shares. The migration is manual and governance-trusted, but the controller does not silently strand old reserve shares behind a stale vault pointer. See `src/TrancheController.sol:216-229`, `280-289`, and `src/test/Tranche.t.sol:135-160`.

3. **Tranche deprecation preserves user exit path**  
   The documented “retire by zeroing target/excess” flow appears internally consistent: the tranche stays registered, stops earning new target/excess, and holders can still withdraw baseline assets. `src/test/Registry.t.sol:91-120` covers the locked-tranche case with cooldown and exit after deprecation.

4. **I did not find a user-created state that permanently blocks the scoped migration paths**  
   Reserve migration is blocked only by controller-owned reserve shares, which governance can sweep. Tranche insertion/deprecation does not require per-user iteration. Cooldown state is per-user and affects exits, but it does not block governance from changing tranche ordering, target rates, or excess-share configuration.
