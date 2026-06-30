# Blind Spot Scanner C Findings

Role: Phase 4b depth scanner C
Focus: Role Lifecycle, Capability Exposure, Reachability, CHECK 5 untrusted-call-target / guard parameter injection
Mode: core
Language: evm
Method: direct code analysis only. [MCP: TIMEOUT] Network/MCP/RAG unavailable; no MCP retries attempted.

## Summary

No new live findings were identified beyond items already present in `findings_inventory.md`.

Existing inventory items that overlap this scanner's role were not duplicated:

- `INV-003` covers stale immutable tranche governance retaining hook rotation after Authorizer governance handoff.
- `INV-006` covers tranche-local Yearn management drifting outside shared Authorizer control.
- `INV-008` covers emergency wrapper target breadth and observability.
- `INV-010` and `INV-016` cover factory operator configuration gaps.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| BSC-SAFE-001 | `src/periphery/Authorizer.sol:93`, `src/periphery/Authorizer.sol:114`, `src/periphery/Authorizer.sol:140` | Core role handoff is two-step, single-holder, and renounce-disabled for governance/default-admin. | SAFE | Informational | Trusted role admin action | Core role remains single-holder after claim |
| BSC-SAFE-002 | `src/Hook.sol:118`, `src/Hook.sol:134`, `src/Hook.sol:143`, `src/Hook.sol:156`, `src/Hook.sol:163` | Hook policy setters are gated by `MANAGEMENT_ROLE` through Authorizer; no non-admin config write path found. | SAFE | Informational | Management/governance authorization | Policy mappings update only by authorized caller |
| BSC-SAFE-003 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/Hook.sol:249`, `src/Hook.sol:298` | Hook callbacks are public but consume buckets by `msg.sender`, not by untrusted sender/owner/receiver parameters. | SAFE | Informational | Actual caller identity is vault/tranche for intended flows | Untrusted parameters cannot charge/bypass another bucket |
| BSC-SAFE-004 | `src/TrancheController.sol:86`, `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447` | State-changing accounting hooks require `tranches[msg.sender].registered`; user-provided tranche address views do not mutate state. | SAFE | Informational | Governance-registered tranche caller | Controller accounting writes are reachable only by registered tranche addresses |
| BSC-SAFE-005 | `src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:172`, `src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:214` | Cooldown lifecycle is reachable by the share owner and bounded by balance, maturity, expiry, and post-withdraw burn-down. | SAFE | Informational | User owns shares and cooldown is enabled | Cooled shares are reserved or consumed according to local bucket state |
| BSC-SAFE-006 | `src/TrancheFactory.sol:50`, `src/TrancheFactory.sol:64`, `src/TrancheController.sol:164`, `src/TrancheController.sol:181` | Permissionless factory deployment does not by itself authorize controller accounting; separate governance registration is required. | SAFE | Informational | Governance registration after deployment | Factory-created lookalikes cannot mutate controller until registered |

## SAFE Coverage Reviews

### BSC-SAFE-001: Core Authorizer Role Lifecycle

Evidence:

- `Authorizer.grantRole()` diverts `GOVERNANCE_ROLE` and `DEFAULT_ADMIN_ROLE` grants into `_grantTwoStepRole()` (`src/periphery/Authorizer.sol:93-100`).
- `_grantTwoStepRole()` requires one existing live holder, rejects zero address and no-op claims, grants through AccessControl's pending-role admin path, revokes the pending role, revokes the previous live holder, and asserts exactly one live holder remains (`src/periphery/Authorizer.sol:114-126`).
- Pending governance/default-admin roles are made single-holder before normal grant (`src/periphery/Authorizer.sol:103-108`).
- Role renouncing is disabled (`src/periphery/Authorizer.sol:140-143`).

Assessment: SAFE for missing core-role lifecycle cleanup in the shared Authorizer itself. This does not refute `INV-003` or `INV-006`, because those are cross-plane lifecycle issues in deployed tranche immutables and Yearn-local management, not failures of the Authorizer handoff primitive.

### BSC-SAFE-002: Hook Capability Exposure

Evidence:

- Management/governance authorization gates `setDepositLimit`, `setRateLimitWindow`, `setDepositRateLimit`, `setWithdrawRateLimit`, `setOpen`, and `setAllowed` (`src/Hook.sol:118-166`).
- The `isAuthorized` modifier delegates to `AUTHORIZER.isAuthorized(role, msg.sender)` (`src/periphery/Authorized.sol:27-30`), and governance is a superuser for these checks (`src/periphery/Authorizer.sol:75-78`).
- Non-admin callers can invoke Hook view/callback surfaces, but those surfaces do not write policy configuration (`src/Hook.sol:176-258`).

Assessment: SAFE for non-admin capability exposure through Hook config. Residual operational risk remains role-holder trust: management/governance can still misconfigure caps, allowlists, or limits by design.

### BSC-SAFE-003: CHECK 5 Untrusted Call Target / Guard Parameter Injection

Evidence:

- Yearn main-vault deposit hook passes `msg.sender` and `recipient` as parameters, while the Hook receives the actual vault as `msg.sender` (`lib/yearn-vaults-v3/contracts/VaultV3.vy:687-689`).
- Yearn main-vault withdraw hook checks `available_withdraw_limit(owner, max_loss, _strategies)` before burn and calls `post_withdraw(sender, receiver, owner, requested_assets, shares)` afterward (`lib/yearn-vaults-v3/contracts/VaultV3.vy:768-773`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:928-929`).
- Tranche-local post hooks forward user/receiver/owner as parameters, but the Hook's consumed bucket is keyed by the calling tranche contract (`src/TrancheStrategy.sol:111-123`, `src/Hook.sol:243`, `src/Hook.sol:258`).
- The reserve bridge bypass requires both actual caller `msg.sender == address(VAULT)` and the controller sender/receiver tuple while `reserveDepositInProgress()` is true (`src/Hook.sol:196-199`, `src/Hook.sol:235-240`).
- Deposit limit target reads are based on the target selected internally for the call path: tranche caps use `address(this)` and main-vault caps use `address(VAULT)` (`src/TrancheStrategy.sol:136-138`, `src/Hook.sol:180`, `src/Hook.sol:208`, `src/Hook.sol:298-302`).

Assessment: SAFE for CHECK 5 under the reviewed call paths. The public Hook callbacks allow arbitrary direct calls, but a direct caller can only consume or fail against its own `msg.sender` bucket. The untrusted address parameters do not let a caller impersonate the vault, the controller reserve bridge, or another tranche's rate bucket.

Important boundary: if a stale governance address rotates a tranche to a malicious Hook, that is already captured by `INV-003`; if local Yearn management changes inherited deposit gating or strategy roles outside Authorizer, that is already captured by `INV-006`.

### BSC-SAFE-004: Registered-Tranche Reachability

Evidence:

- `onlyTranche` gates controller accounting mutation by `tranches[msg.sender].registered` (`src/TrancheController.sol:86-88`).
- User-facing tranche deposit/withdraw/report paths reach the controller only through the strategy's internal overrides (`src/TrancheStrategy.sol:89-105`).
- Controller writes in `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` are all protected by `onlyTranche` (`src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`).
- Governance-only registration rejects zero and already-registered tranches (`src/TrancheController.sol:164-190`).

Assessment: SAFE for default/uninitialized state-changing reachability into controller accounting by arbitrary users. Permissionless factory deployment alone does not confer controller write authority.

### BSC-SAFE-005: Cooldown Lifecycle Reachability

Evidence:

- `startCooldown()` requires nonzero shares, enabled cooldown, and `_shares <= TokenizedStrategy.balanceOf(msg.sender)` (`src/LockedTrancheStrategy.sol:156-161`).
- The record is explicitly overwritten with `cooldownEnd`, `windowEnd`, and `shares` (`src/LockedTrancheStrategy.sol:163-169`).
- `availableWithdrawLimit()` returns zero before maturity, after expiry, or with no bucket; otherwise it mins Hook withdraw capacity with current conversion of cooled shares (`src/LockedTrancheStrategy.sol:130-145`).
- `_postWithdrawHook()` deletes or decrements the owner's cooldown bucket after shares burn (`src/LockedTrancheStrategy.sol:196-210`).
- `_preTransferHook()` blocks transfer of shares still reserved in the cooldown bucket, except mint/burn, disabled cooldown, or strategy shutdown (`src/LockedTrancheStrategy.sol:214-231`).

Assessment: SAFE for a missing burn/release path in normal cooldown withdrawal lifecycle. The stale-expired transfer lock is already inventoried as `INV-015`; no additional higher-severity lifecycle break was found.

### BSC-SAFE-006: Factory Deployment vs Canonical Registration

Evidence:

- `newTrancheStrategy()` and `newLockedTrancheStrategy()` are permissionless and mark only factory-local deployment registries (`src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-86`).
- Controller registration is a separate governance-gated action (`src/TrancheController.sol:164-185`).
- Controller mutation requires the registered caller itself, not merely factory provenance (`src/TrancheController.sol:86-88`).

Assessment: SAFE for factory-created lookalikes directly reaching controller accounting under default state. Factory registry status is informational unless governance registers the tranche in the controller.

## Coverage Notes By Scanner Check

- Role grant/revoke lifecycle: Reviewed `Authorizer`, `Authorized`, and role constants. Core governance/default-admin handoffs are single-holder and renounce-disabled. Management-administered keeper/emergency roles can be granted/revoked by role admins as intended. No new stale-role issue inside Authorizer.
- Stale roles / authority boundaries: Confirmed existing stale-governance and local-Yearn-management risks are already captured in `INV-003` and `INV-006`; not duplicated here.
- Emergency powers: Reviewed `EmergencyAdmin` arbitrary target dispatch (`src/periphery/EmergencyAdmin.sol:34-58`). Calls are role-gated and depend on external Yearn target roles. No non-admin target injection found; observability/breadth is already `INV-008`.
- Keeper/manager/owner boundaries: `Keeper.settleAndReport()` is `KEEPER_ROLE`-gated and calls only the immutable controller plus current registered tranche list (`src/periphery/Keeper.sol:19-28`). Management can adjust Hook/cooldown config by design.
- Capability exposure through factory/config hooks: Factory deployments are permissionless but non-canonical until controller registration. Hook config setters are management-gated. No direct user route to mutate security policy.
- Reachable state-changing functions under default/uninitialized states: Controller accounting writes are `onlyTranche`; settlement is keeper-gated; reserve funding is permissionless by design and requires a configured reserve vault. No additional uninitialized state write path found.
- Cooldown lifecycle reachability: Start/cancel/consume/transfer-gate paths reviewed. Existing expired-bucket transfer-lock issue is already inventoried. No new release/burn/migration lifecycle gap found.
- Locked share release/burn/migration lifecycle: `_postWithdrawHook()` consumes cooled shares after withdrawals; `_preTransferHook()` reserves cooled shares from transfer. Shutdown bypass is explicit and uses Yearn shutdown state.
- Bucket key collisions/lifecycle gaps: Hook buckets are keyed by `msg.sender`. Direct calls can only affect the caller's own bucket. No user-controlled key collision into `address(VAULT)` or another tranche was found.
- CHECK 5 untrusted-call-target / guard parameter injection: Reviewed address parameters in Hook, TrancheStrategy, TrancheController, TrancheFactory, EmergencyAdmin, and Yearn hook call sites. No non-admin path found where a caller-controlled address parameter authorizes, targets, or bypasses another protected capability. [MCP: TIMEOUT]

