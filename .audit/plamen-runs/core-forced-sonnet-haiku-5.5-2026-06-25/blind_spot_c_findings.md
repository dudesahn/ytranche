# Blind Spot Scanner C Findings

Scope: Role Lifecycle, Capability Exposure, and Reachability.

Mode: core. Network/MCP unavailable; analysis used direct local artifacts and source only.

## Chain Summary

| Chain | Entry / Actor | Capability Boundary | Accounting / Reachability Effect | Conclusion |
|---|---|---|---|---|
| C-1 | Former strategy `GOVERNANCE` after Authorizer governance handoff | `TrancheStrategy.setHook()` checks immutable `GOVERNANCE`, not `Authorizer.GOVERNANCE_ROLE` | Old governance can still rotate the hook for deployed tranches; new Authorizer governance cannot unless it is also the immutable address | Live issue, Medium |
| C-2 | `KEEPER_ROLE` holder | `TrancheController.settle()` is directly keeper-gated; `Keeper.settleAndReport()` is only an optional helper | Keeper can create a settle/report gap where settled profit is pending but excluded from tranche NAV | Live issue, High, overlaps INV-002 |
| C-3 | Any Yearn main-vault depositor choosing `receiver = controller` | Hook direct-deposit gate bypasses all non-controller receivers, but does not require sender/controller call provenance | Third party can route main-vault shares to controller and alter controller balance-based PnL/accounting state | Live issue, Medium, overlaps INV-004 |
| C-4 | Arbitrary caller to `Hook.post_deposit/post_withdraw` | Buckets are keyed by `msg.sender` | Public callers can only consume their own bucket, not the vault or registered tranche buckets | SAFE |
| C-5 | `DEFAULT_ADMIN_ROLE`, `GOVERNANCE_ROLE`, `MANAGEMENT_ROLE` | Authorizer two-step core-role lifecycle and admin chain | Core handoffs are single-holder and role-admin changes cannot rewrite core admin roles | SAFE for shared Authorizer boundary |
| C-6 | `EMERGENCY_ROLE` / `MANAGEMENT_ROLE` through `EmergencyAdmin` | Authorized emergency calls forward arbitrary targets | Local code intentionally delegates target validity to Yearn-side permissions; no local accounting mutation or role escalation found | SAFE with operational caveat |
| C-7 | Locked-tranche users and management | Cooldown config and records | Cooldown does not expose a role-escalation path; stale/config-change semantics are policy/lifecycle issues already inventoried | SAFE for authority boundary |

### Finding [BSC-001]: Immutable strategy governance survives Authorizer governance handoff and retains hook-rotation power

**Severity**: Medium

**Location**: `src/TrancheStrategy.sol:46-80`, `src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`, `src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`, `src/periphery/Authorized.sol:27-36`

**Description**: Deployed tranche strategies do not consult the shared `Authorizer` for hook rotation. Each strategy stores an immutable `GOVERNANCE` address and `setHook()` requires `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:46-80`). The factory also stores an immutable `GOVERNANCE` and passes it into every new base or locked tranche (`src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`). Separately, the shared `Authorizer` implements two-step governance handoff for `GOVERNANCE_ROLE` and the rest of the system's `isAuthorized` checks defer to `AUTHORIZER.isAuthorized(...)` (`src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`, `src/periphery/Authorized.sol:27-36`).

After a governance handoff in `Authorizer`, the old governance address can remain the only account able to rotate hooks on already deployed tranches, while the new `GOVERNANCE_ROLE` holder cannot rotate those hooks through the shared authority. Hook rotation is security-sensitive because the hook supplies deposit caps, withdrawal caps, and post-flow metering for every tranche (`src/TrancheStrategy.sol:109-158`), and the hook's own policy state is management/governance-controlled (`src/Hook.sol:118-167`, `src/Hook.sol:176-189`, `src/Hook.sol:227-259`).

**Impact**: A retired governance signer can retain live policy-control over deployed tranches by setting a permissive, blocking, or otherwise incompatible hook. This can bypass intended rate-limit/aggregate-cap policy, block deposits or exits through reverting caps/hooks, or leave the new governance unable to perform emergency hook rotation. Because exploitation requires a former governance key or governance-process mismatch, this is an authority-lifecycle issue rather than an untrusted-user exploit.

**Evidence**:
- Strategy hook authority is immutable and address-based: `GOVERNANCE` is immutable and `setHook()` requires `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:46-80`).
- Factory makes that immutable address the authority for all future strategies (`src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`).
- Authorizer governance is separately transferable through pending/live roles (`src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`).
- Shared `Authorized` contracts use the Authorizer path, not a fixed address (`src/periphery/Authorized.sol:27-36`).

**Recommendation**: Gate `setHook()` through the shared `Authorizer` or through a governance executor address that is guaranteed not to change during Authorizer handoffs. If immutable address-based governance is intentional, document it as a separate authority root and include an explicit migration/rotation procedure before any governance handoff.

### Finding [BSC-002]: Keeper can separate settlement from tranche reports and expose settled-profit timing extraction

**Severity**: High

**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:482-518`, `src/periphery/Keeper.sol:19-29`, `src/TrancheStrategy.sol:101-106`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1420`

**Description**: The keeper boundary exposes both an atomic helper and the raw settlement primitive. `TrancheController.settle()` is directly callable by any account authorized for `KEEPER_ROLE` (`src/TrancheController.sol:482-518`). The periphery `Keeper.settleAndReport()` performs `CONTROLLER.settle()` and then calls each tranche's `report()` (`src/periphery/Keeper.sol:19-29`), but it is not the only reachable settlement path. Pending excess created by a profitable settlement stays outside tranche live NAV until the tranche's report calls `realizeExcess()` (`src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`). Yearn TokenizedStrategy `report()` is itself a keeper/management-controlled function (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1420`).

This means a keeper can call `settle()` alone, leaving allocated profit in `pendingExcess` while tranche share pricing still uses live assets that exclude that pending value. This is the same value-transfer window recorded as INV-002, but the role-lifecycle root is that the semi-trusted keeper role owns the timing boundary between waterfall settlement and report realization.

**Impact**: A keeper, or an actor coordinating with keeper timing, can create a window where new deposits mint against NAV that omits settled profit and later share in that profit once reports execute. If supply has reset to zero, this can also create first-depositor capture of stale pending excess. Impact is bounded by pending excess, deposit caps/rate limits, tranche supply state, and keeper/report timing, but the boundary is economically material.

**Evidence**:
- Direct settlement is keeper-gated and publicly reachable through the controller (`src/TrancheController.sol:482-518`).
- Positive settlement records profit into `pendingExcess` rather than live NAV (`src/TrancheController.sol:497-515`).
- `realizeExcess()` moves pending excess into baseline only when called by the tranche during report (`src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`).
- The helper proves the intended atomic sequence but does not force it for all keeper settlement (`src/periphery/Keeper.sol:19-29`).

**Recommendation**: Either make settlement and reporting atomic for keepers, restrict raw `settle()` to governance/emergency flows, or pause/meter deposits between settlement and required tranche reports. At minimum, document standalone `settle()` as an economically privileged timing action.

### Finding [BSC-003]: Main-vault hook controller-receiver bypass is reachable by third-party direct deposits

**Severity**: Medium

**Location**: `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-356`, `src/TrancheController.sol:482-518`

**Description**: The hook's direct main-vault deposit gate allows any deposit whose receiver is the controller, except for rate-limit/deposit-limit checks. `available_deposit_limit()` skips the closed/allow-list gate when `_receiver == address(CONTROLLER)` (`src/Hook.sol:196-208`). The post-deposit hook only bypasses rate-limit consumption for reserve deposits when `msg.sender == address(VAULT)`, sender and receiver are the controller, and `reserveDepositInProgress()` is true; otherwise it consumes the vault bucket (`src/Hook.sol:227-244`). There is no requirement that the sender be the controller for the allow-list bypass.

Because controller accounting is balance-based, Yearn vault shares sent to the controller increase `VAULT.balanceOf(address(this))`, which feeds `vaultAssets()` and then `totalClaims()`/settlement PnL (`src/TrancheController.sol:328-356`, `src/TrancheController.sol:482-518`). A third party can therefore deposit directly into the Yearn main vault with receiver set to the controller and cause those shares to be treated as controller backing/profit.

**Impact**: The depositor donates assets rather than stealing directly, but the path bypasses the intended direct-deposit receiver gate, consumes the main-vault bucket, and can perturb settlement ordering and freeze/unfreeze/accounting state. This overlaps INV-004 and is included here because the reachable hook boundary is the enabling capability.

**Evidence**:
- Closed-vault gate is skipped for controller receivers (`src/Hook.sol:202-208`).
- Reserve bypass is narrower and sender-aware, but ordinary controller-receiver deposits still only consume the caller bucket (`src/Hook.sol:235-244`).
- Controller main-vault NAV uses its vault-share balance (`src/TrancheController.sol:328-330`).
- Settlement compares that NAV against tranche claims and records any positive PnL as pending excess (`src/TrancheController.sol:482-518`).

**Recommendation**: For controller-receiver deposits, require reserve-in-progress or a controller-originated sender path before bypassing direct-deposit gating. If third-party donations are intentionally allowed, separate them from waterfall PnL accounting or add an explicit donation flow.

## SAFE Coverage Reviews

### SAFE: Shared Authorizer core-role lifecycle is bounded and single-holder

The shared `Authorizer` constructor grants one default admin, one governance holder, and management, then sets pending-governance and pending-default-admin admin relationships for two-step handoffs (`src/periphery/Authorizer.sol:52-72`). `grantRole()` routes `GOVERNANCE_ROLE` and `DEFAULT_ADMIN_ROLE` through `_grantTwoStepRole()` (`src/periphery/Authorizer.sol:93-100`), pending core roles are single-holder (`src/periphery/Authorizer.sol:103-108`), and the handoff path revokes the pending role and previous live holder while asserting a single remaining live holder (`src/periphery/Authorizer.sol:114-127`). `setRoleAdmin()` is strict-default-admin gated and refuses to rewrite core or pending-core admin roles (`src/periphery/Authorizer.sol:129-137`). `renounceRole()` is disabled (`src/periphery/Authorizer.sol:140-143`). Within the shared Authorizer boundary, I found no path for management, keeper, or emergency roles to escalate into default admin or governance.

### SAFE: Governance superuser behavior is explicit for `isAuthorized` users

`Authorizer.isAuthorized(role, account)` returns true for either the specific role or `GOVERNANCE_ROLE` (`src/periphery/Authorizer.sol:75-78`), and `Authorized.isAuthorized` applies that check to caller-gated functions (`src/periphery/Authorized.sol:27-30`). This makes governance a runtime superuser for controller, hook, keeper helper, and emergency forwarding functions that inherit `Authorized`. That is a trust-model decision, not an accidental bypass. Strict role checks remain available through `hasRole` (`src/periphery/Authorized.sol:33-36`), though the reviewed production contracts mostly use the superuser form.

### SAFE: Public hook post-functions do not let an arbitrary caller consume another target's bucket

`Hook.post_deposit()` and `Hook.post_withdraw()` are intentionally public, but both consume `depositRateLimit[msg.sender]` or `withdrawRateLimit[msg.sender]` (`src/Hook.sol:222-244`, `src/Hook.sol:246-259`). The view caps for tranche and main-vault flows read buckets keyed by the tranche address or `address(VAULT)` (`src/Hook.sol:176-189`, `src/Hook.sol:211-219`). A random caller cannot set `msg.sender` to the vault or a tranche, so direct calls cannot consume those configured buckets. The only exception is self-consumption of the caller's own configured bucket, which does not affect other targets.

### SAFE: Hook bucket keying matches local strategy call paths

Tranche strategy post-deposit and post-withdraw hooks call `hook.post_deposit(...)` and `hook.post_withdraw(...)` from inside the strategy contract (`src/TrancheStrategy.sol:109-124`), so `msg.sender` at the hook is the tranche address. The hook's tranche caps are also keyed by the tranche address (`src/Hook.sol:176-189`). For main-vault hooks, the hook code expects the Yearn vault to be `msg.sender` and keys main-vault ingress/withdraw buckets by `address(VAULT)` (`src/Hook.sol:196-219`, `src/Hook.sol:227-259`). I did not find a local path where a user-controlled forwarder can consume the vault or tranche bucket.

### SAFE: Emergency forwarding has no local role escalation, but target scoping is delegated externally

`EmergencyAdmin.pauseVault`, `emergencyWithdraw`, and `zeroMaxDebtForStrategy` are gated by `EMERGENCY_ROLE`, while `shutdownVault` and `shutdownStrategy` are gated by `MANAGEMENT_ROLE` (`src/periphery/EmergencyAdmin.sol:34-59`). The functions accept arbitrary target addresses, but the contract comments state these calls only land if this contract holds the relevant Yearn-side permissions or is configured as strategy emergency admin (`src/periphery/EmergencyAdmin.sol:21-26`). The local code does not mutate ytranche accounting state or grant roles during these forwards. The residual risk is operational: do not grant this EmergencyAdmin broad Yearn permissions over unrelated vaults/strategies unless that broad halt authority is intended.

### SAFE: Controller tranche-only asset-routing boundary is narrow

Controller asset-routing and excess realization functions are restricted to registered tranche callers via `onlyTranche()` (`src/TrancheController.sol:86-89`). Registration itself is governance-gated (`src/TrancheController.sol:164-185`), rejects zero addresses and duplicate registrations, and records membership before adding the tranche to the priority array (`src/TrancheController.sol:188-214`). `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` all rely on `onlyTranche()` (`src/TrancheController.sol:391-457`). I found no unregistered-user path to directly debit/credit a tranche's baseline or realize pending excess.

### SAFE: Locked cooldown does not add role escalation or public accounting mutation

Cooldown configuration is inherited Yearn strategy-management gated through `onlyManagement` (`src/LockedTrancheStrategy.sol:107-118`, `lib/tokenized-strategy/src/BaseStrategy.sol:50-56`). Users can only start a cooldown for shares they currently own (`src/LockedTrancheStrategy.sol:156-169`), cancel their own record (`src/LockedTrancheStrategy.sol:172-176`), and redeem availability is bounded by both hook withdraw cap and matured cooled-share value (`src/LockedTrancheStrategy.sol:130-145`). Transfer locking prevents moving active cooled shares beyond the non-cooled balance (`src/LockedTrancheStrategy.sol:213-232`). Existing inventory covers stale policy/event issues, but I found no role-boundary bypass in the cooldown lifecycle.

