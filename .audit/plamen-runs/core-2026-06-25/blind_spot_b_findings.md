# Blind Spot Scanner B Findings

Scope: Phase 4b depth scanner for guards, visibility, inheritance, and override safety. Production source reviewed under `src/`, excluding `lib/`, `out/`, `cache/`, and `src/test/` except for inherited Yearn hook semantics needed to evaluate local overrides.

Methodology note: Network/MCP/RAG unavailable. Any methodology step requiring MCP/RAG is recorded as `[MCP: TIMEOUT]`; direct source analysis was used instead.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SAFE-B-01 | src/TrancheController.sol:86, src/TrancheController.sol:391, src/TrancheController.sol:413, src/TrancheController.sol:447 | Accounting write entrypoints are restricted to registered tranche callers. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-02 | src/Hook.sol:196, src/Hook.sol:227, src/Hook.sol:249, src/Hook.sol:298 | Hook callbacks key buckets by `msg.sender`; public calls can only consume caller-local buckets. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-03 | src/TrancheStrategy.sol:89, src/TrancheStrategy.sol:101, lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19 | Local strategy overrides preserve Yearn hook ordering and rely on inherited nonReentrant ERC4626/report entries. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-04 | src/periphery/Keeper.sol:19, src/periphery/Keeper.sol:20, src/periphery/Keeper.sol:24 | Keeper helper enforces settle-before-report ordering for its batch path. | SAFE | Informational | ACCESS | TIMING |
| SAFE-B-05 | src/TrancheController.sol:220, src/TrancheController.sol:271, src/TrancheController.sol:574, src/Hook.sol:196 | Reserve bridge bypass is narrow and identity/sentinel gated; broader reserve limitations are already inventoried. | SAFE | Informational | EXTERNAL | STATE |
| SAFE-B-06 | src/periphery/Authorizer.sol:75, src/TrancheStrategy.sol:77, src/periphery/EmergencyAdmin.sol:34 | Multi-plane authority drift exists, but the distinct root causes are already covered in inventory. | SAFE | Informational | ACCESS | ACCESS |

## SAFE Coverage Reviews

### SAFE-B-01: Controller Accounting Write Surfaces Are Registered-Tranche Gated

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/TrancheController.sol:86, src/TrancheController.sol:391, src/TrancheController.sol:413, src/TrancheController.sol:447  
**Evidence**:
- `onlyTranche` requires `tranches[msg.sender].registered` at `src/TrancheController.sol:86-88`.
- `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` all use `onlyTranche` at `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, and `src/TrancheController.sol:447`.
- Governance-only registration rejects zero and already-registered tranche addresses at `src/TrancheController.sol:188-191`.

**Coverage Notes**:
- Checked public/external write surfaces that mutate tranche accounting: deposit, withdraw, realize, settle, register, reserve, target/excess setters, and unfreeze.
- No direct user path can call controller accounting writes unless governance has first registered the caller as a tranche.
- No nonReentrant modifier exists on controller methods, but the externally user-facing inherited tranche ERC4626 methods are guarded in TokenizedStrategy. Controller writes reachable by registered tranches remain call-path constrained.

### SAFE-B-02: Public Hook Callbacks Do Not Let Arbitrary Callers Consume Other Buckets

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/Hook.sol:196, src/Hook.sol:227, src/Hook.sol:249, src/Hook.sol:298  
**Evidence**:
- `post_deposit` and `post_withdraw` are external and intentionally unauthenticated, but both consume `depositRateLimit[msg.sender]` or `withdrawRateLimit[msg.sender]` at `src/Hook.sol:243` and `src/Hook.sol:258`.
- The comments state the bucket is keyed by caller at `src/Hook.sol:222-226` and `src/Hook.sol:246-248`.
- The strategy path calls hook callbacks from the tranche contract at `src/TrancheStrategy.sol:111-123`, so `msg.sender` is the tranche for tranche flows.
- The main vault path calls the same hook surface with `msg.sender == address(VAULT)`, matching the bucket used in `available_deposit_limit` and `available_withdraw_limit` at `src/Hook.sol:196-219`.

**Coverage Notes**:
- Checked bucket keying, delegated/external target injection, and functions whose guard depends on user-supplied target.
- An arbitrary external caller can grief only its own bucket. It cannot spoof `msg.sender` to fill `address(VAULT)` or a registered tranche bucket.
- `depositCap(address _tranche)` is a public view function that accepts a target and calls `IVault(_target).totalAssets()` through `_vaultDepositLimit` at `src/Hook.sol:298-302`; this can revert for arbitrary non-vault view callers but does not mutate state and is called by tranches with `address(this)`.

### SAFE-B-03: Strategy Overrides Preserve Inherited Hook Semantics

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/TrancheStrategy.sol:89, src/TrancheStrategy.sol:101, lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19  
**Evidence**:
- `BaseHooks.deposit` delegates to TokenizedStrategy deposit, then calls `_postDepositHook` at `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19-27`.
- TokenizedStrategy deposit, withdraw, redeem, and report entries are `nonReentrant` at `lib/tokenized-strategy-periphery/lib/tokenized-strategy/src/TokenizedStrategy.sol:487`, `:565`, `:615`, and `:1081`.
- `TrancheStrategy._deployFunds` and `_freeFunds` route assets only through the controller at `src/TrancheStrategy.sol:89-95`.
- `TrancheStrategy._harvestAndReport` realizes pending excess before returning total assets at `src/TrancheStrategy.sol:101-106`.
- `LockedTrancheStrategy._postWithdrawHook` calls `super._postWithdrawHook` before decrementing the cooldown bucket at `src/LockedTrancheStrategy.sol:196-210`.

**Coverage Notes**:
- Checked inheritance override drift, hook override safety, and nonReentrant coverage gaps.
- Post-hook rate consumption occurs after TokenizedStrategy state changes, but a post-hook revert reverts the whole wrapped call, preserving cap enforcement.
- The unlocked strategy ignores the owner argument in `availableWithdrawLimit`; that is safe because TokenizedStrategy separately mins with owner balance before withdraw/redeem execution.

### SAFE-B-04: Keeper Batch Path Preserves Settle-Then-Report Ordering

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/periphery/Keeper.sol:19, src/periphery/Keeper.sol:20, src/periphery/Keeper.sol:24  
**Evidence**:
- `settleAndReport` is gated by `isAuthorized(KEEPER_ROLE)` at `src/periphery/Keeper.sol:19`.
- It calls `CONTROLLER.settle()` before reading tranche order and calling each tranche `report()` at `src/periphery/Keeper.sol:20-26`.
- Controller `settle()` itself is keeper-authorized at `src/TrancheController.sol:482`.

**Coverage Notes**:
- Checked settle/report ordering guards and keeper separation.
- The helper path enforces the intended order. The protocol still permits a keeper to call `settle()` directly without reports, but that split-state economic risk is already inventoried as `INV-004` and related pending-excess findings, not a missing guard in the helper.

### SAFE-B-05: Reserve Bridge Guard Is Narrowly Scoped

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/TrancheController.sol:220, src/TrancheController.sol:271, src/TrancheController.sol:574, src/Hook.sol:196  
**Evidence**:
- Governance can set only a same-asset reserve vault and cannot rotate away from a non-empty old reserve vault at `src/TrancheController.sol:220-227`.
- `fundReserve` is permissionless but transfers caller assets into the configured reserve vault and credits controller-held shares at `src/TrancheController.sol:271-277`.
- `_drawReserveToMain` sets `reserveDepositInProgress` only around the internal main-vault deposit at `src/TrancheController.sol:581-584`.
- Hook deposit bypass requires receiver/controller sentinel in `available_deposit_limit` at `src/Hook.sol:196-200` and additionally `msg.sender == address(VAULT)`, `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and the sentinel in `post_deposit` at `src/Hook.sol:235-240`.

**Coverage Notes**:
- Checked Yearn/reserve integration guards and reserve deposit bypass.
- The bypass is not exposed to arbitrary direct deposits because public callers cannot set the controller sentinel.
- Separate reserve risks around synchronous redeemability and main-vault deposit liveness are already covered by `INV-012` and `INV-013`; this scanner found no additional authority bypass in the sentinel itself.

### SAFE-B-06: Authority Boundary Findings Already Cover Identified Drift

**Verdict**: SAFE  
**Severity**: Informational  
**Location**: src/periphery/Authorizer.sol:75, src/TrancheStrategy.sol:77, src/periphery/EmergencyAdmin.sol:34  
**Evidence**:
- `Authorizer.isAuthorized` grants governance a superuser bypass for role-gated contracts at `src/periphery/Authorizer.sol:75-78`.
- `TrancheStrategy.setHook` is controlled by an immutable tranche-local `GOVERNANCE`, not the shared Authorizer, at `src/TrancheStrategy.sol:46-47` and `src/TrancheStrategy.sol:77-83`.
- Emergency wrapper methods are role-gated but target-injected at `src/periphery/EmergencyAdmin.sol:34-59`.
- Factory deployment is permissionless and records only factory provenance, while controller registration is the canonical gate at `src/TrancheFactory.sol:50-87` and `src/TrancheController.sol:164-185`.

**Coverage Notes**:
- Checked owner/manager/keeper/emergency separation, initialization/reinitialization, target injection, and public write surfaces.
- The governance handoff/hook rotation drift is already a live inventory item (`INV-003`).
- Tranche-local Yearn management outside central Authorizer control is already a live inventory item (`INV-006`).
- Emergency arbitrary-target operational/logging concerns are already represented by `INV-008`; no additional direct auth bypass was found.

## Scanner Check Coverage

| Check | Coverage Result |
|---|---|
| Missing/incorrect modifiers | Controller accounting writes use `onlyTranche`; privileged config uses `isAuthorized`; locked cooldown setters use Yearn `onlyManagement`; no new missing modifier found. |
| Auth bypasses | No unauthenticated state-changing path crosses into another role's bucket/accounting state. Existing authority drifts are already inventoried. |
| Public/external write surfaces | Reviewed controller, hook, factory, keeper, emergency admin, authorizer, tranche, and locked tranche public/external writes. |
| Initialization/reinitialization | Strategies initialize Yearn TokenizedStrategy in BaseStrategy constructor; factory deploys fresh instances. No local reinitializer surface found. |
| Owner/manager/keeper separation | Confirmed multiple authority planes; existing root causes covered by `INV-003` and `INV-006`. |
| Inheritance override drift | Reviewed `TrancheStrategy` and `LockedTrancheStrategy` overrides against BaseHooks and TokenizedStrategy call order. No new override mismatch found. |
| Hook override safety | Post-deposit and post-withdraw metering reverts atomically if cap exceeded; transfer cooldown hook only constrains non-mint/non-burn transfers. |
| Bucket keying | Bucket keying by `msg.sender` prevents arbitrary external callers from consuming another bucket; public arbitrary calls only affect caller-local buckets. |
| Delegated/external target injection | EmergencyAdmin accepts arbitrary targets but is role-gated; Hook view target input is non-mutating; controller registered-tranche gate is governance controlled. |
| Unchecked callbacks | Hook callbacks intentionally trust caller identity as bucket key; no callback argument lets caller charge a different bucket. |
| User-supplied target guard dependency | Public view `depositCap` can be called with arbitrary target but only affects the caller's own view/revert; no state guard depends on a user-supplied target. |
| nonReentrant coverage gaps | User-facing ERC4626/report paths are guarded in TokenizedStrategy; local controller methods are not directly user-facing except through registered tranches or roles. |
| Settle/report ordering guards | Keeper helper enforces settle then tranche reports; direct settle-only path is an economic lifecycle issue already inventoried. |
| Yearn/Reserve integration guards | Same-asset reserve check and sentinel bypass reviewed; known redeemability/liveness assumptions already inventoried. |
| Authority boundary mistakes | Existing stale governance and local Yearn management drift are not duplicated; no additional distinct guard bug found. |

