# Security Audit Report — ytranche

**Date**: 2026-06-25
**Auditor**: Automated Security Analysis (Plamen V2)
**Scope**: /Users/dudesahn/Documents/GitHub/codex/review/ytranche

---

## Executive Summary

This security audit examined `ytranche`. The audit identified **13 findings**: 0 Critical, 1 High, 9 Medium, 3 Low, 0 Informational.

The most severe issues:

_No Critical findings._

Findings should be addressed in the **Priority Remediation Order** at the end of this report. Critical and High findings warrant immediate attention before any further deployment activity.

## Summary

| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 1 |
| Medium | 9 |
| Low | 3 |
| Informational | 0 |
| **Total** | **13** |

### Components Audited

| Component | Source | Status |
|-----------|--------|--------|
| `Deploy.s.sol` | `script/Deploy.s.sol` | In scope |
| `Hook.sol` | `src/Hook.sol` | In scope |
| `LockedTrancheStrategy.sol` | `src/LockedTrancheStrategy.sol` | In scope |
| `TrancheController.sol` | `src/TrancheController.sol` | In scope |
| `TrancheFactory.sol` | `src/TrancheFactory.sol` | In scope |
| `TrancheStrategy.sol` | `src/TrancheStrategy.sol` | In scope |
| `IHook.sol` | `src/interfaces/IHook.sol` | In scope |
| `IReserveVault.sol` | `src/interfaces/IReserveVault.sol` | In scope |
| `ITrancheController.sol` | `src/interfaces/ITrancheController.sol` | In scope |
| `ITrancheStrategy.sol` | `src/interfaces/ITrancheStrategy.sol` | In scope |
| `VaultV3WithdrawLimit.sol` | `src/libraries/VaultV3WithdrawLimit.sol` | In scope |
| `Authorized.sol` | `src/periphery/Authorized.sol` | In scope |
| `Authorizer.sol` | `src/periphery/Authorizer.sol` | In scope |
| `EmergencyAdmin.sol` | `src/periphery/EmergencyAdmin.sol` | In scope |
| `Keeper.sol` | `src/periphery/Keeper.sol` | In scope |
| `Roles.sol` | `src/periphery/Roles.sol` | In scope |
| `IAuthorizer.sol` | `src/periphery/interfaces/IAuthorizer.sol` | In scope |
| `Authorizer.t.sol` | `src/test/Authorizer.t.sol` | In scope |
| `Cooldown.t.sol` | `src/test/Cooldown.t.sol` | In scope |
| `EmergencyAdmin.t.sol` | `src/test/EmergencyAdmin.t.sol` | In scope |
| `Fork.t.sol` | `src/test/Fork.t.sol` | In scope |
| `Hook.t.sol` | `src/test/Hook.t.sol` | In scope |
| `Illustration.t.sol` | `src/test/Illustration.t.sol` | In scope |
| `Invariants.t.sol` | `src/test/Invariants.t.sol` | In scope |
| `Keeper.t.sol` | `src/test/Keeper.t.sol` | In scope |
| `Registry.t.sol` | `src/test/Registry.t.sol` | In scope |
| `Spark.t.sol` | `src/test/Spark.t.sol` | In scope |
| `Tranche.t.sol` | `src/test/Tranche.t.sol` | In scope |
| `TrancheFactory.t.sol` | `src/test/TrancheFactory.t.sol` | In scope |
| `MockERC20.sol` | `src/test/mocks/MockERC20.sol` | In scope |
| `MockFactory.sol` | `src/test/mocks/MockFactory.sol` | In scope |
| `MockReserveVault.sol` | `src/test/mocks/MockReserveVault.sol` | In scope |
| `MockStrategy.sol` | `src/test/mocks/MockStrategy.sol` | In scope |
| `Setup.sol` | `src/test/utils/Setup.sol` | In scope |

---

## High Findings

### [H-01] Verification [UNVERIFIED]

**Severity**: High

**Location**: `src/TrancheStrategy.sol:46-82`; `src/TrancheFactory.sol:50-76`; `src/periphery/Authorizer.sol:52-127`

**Description**:
Governance handoff in the shared authorizer does not migrate the authority used by already deployed tranche strategies to rotate their hook. Each tranche stores the governance address as an immutable constructor value, and `setHook()` authorizes only that fixed address. The factory passes its own immutable governance address into every new atomic or locked tranche, so existing deployments remain tied to the deployment-time key. Separately, `Authorizer` has a mutable two-step governance handoff that revokes the prior governance holder and installs a new live holder, but tranche hook rotation does not consult that live role.

```solidity
/// @notice Address allowed to rotate the Hook.
address public immutable GOVERNANCE;

constructor(address _asset, string memory _name, address _controller, address _hook, address _governance)
 BaseHealthCheck(_asset, _name)
{
 require(_controller != address(0) && _hook != address(0) && _governance != address(0), "ZERO");
 CONTROLLER = ITrancheController(_controller);
 GOVERNANCE = _governance;
 hook = IHook(_hook);
}

/// @notice Rotate to a new Hook contract. Governance only.
function setHook(address _newHook) external {
 require(msg.sender == GOVERNANCE, "!governance");
 require(_newHook != address(0), "ZERO hook");
 hook = IHook(_newHook);
}
```

```solidity
function newTrancheStrategy(address _asset, string calldata _name, address _controller, address _hook)
 external
 returns (address)
{
 ITrancheStrategy tranche =
 ITrancheStrategy(address(new TrancheStrategy(_asset, _name, _controller, _hook, GOVERNANCE)));
```

```solidity
function isAuthorized(bytes32 role, address account) public view returns (bool) {
 return hasRole(role, account) || hasRole(GOVERNANCE_ROLE, account);
}

function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
 require(account != address(0), "ZERO_ADDRESS");
 require(getRoleMemberCount(role) == 1, "bad core role count");

 address previous = getRoleMember(role, 0);
 require(previous != account, "already live role");

 super.grantRole(role, account);
 _revokeRole(pendingRole, account);
 _revokeRole(role, previous);
}
```

**Impact**:
After governance is handed off through `Authorizer`, the retired governance address can still call `setHook()` on deployed tranche strategies. Because the hook controls deposit caps, withdrawal caps, and post-flow accounting for tranche deposits and withdrawals, the retired key retains practical control over tranche ingress and egress policy even after it no longer holds the live governance role. This creates a persistent authority-boundary failure: operational governance appears to have moved, while a critical tranche policy control remains with the old address.

**PoC Result**:
Verification was not executed as a local test. The finding is structural and was confirmed by code trace: the vulnerable path is the immutable address comparison in tranche hook rotation combined with a separate mutable governance role in the authorizer.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Make tranche hook authority resolve through the same live governance source used by the rest of the authorization system. For example, store an `Authorizer` reference in each tranche and require `authorizer.isAuthorized(GOVERNANCE_ROLE, msg.sender)` or an equivalent dedicated hook-admin role before allowing `setHook()`. If immutable governance must remain, add an explicit, governed migration path that updates tranche hook authority during governance handoff and ensure the old address cannot retain hook rotation rights after the handoff completes.

---

## Medium Findings

### [M-01] Verification

**Severity**: Medium
**Location**: `src/TrancheStrategy.sol:97-106`; `src/TrancheController.sol:318-357`; `src/TrancheController.sol:482-563`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows a temporal accounting window where tranche share pricing can rely on controller live assets before externally earned Yearn profit has been settled into tranche accounting. The tranche strategy reports total assets through the controller live-assets view, while the controller measures the actual Yearn vault position separately and allocates positive excess only during settlement. A deposit made after external profit exists but before settlement can therefore mint against a NAV that excludes that profit. This section is report-blocked for insufficient evidence, so the claim should be treated conservatively as a structural stale-NAV risk rather than a demonstrated executable exploit.

**Impact**:
Incumbent tranche holders may be diluted if new deposits are priced before pre-existing profit is allocated, because the new shares can participate in later realized excess that was economically earned before the deposit. The postcondition is a redistribution of unsettled profit between older and newer tranche holders.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the harm depends on asynchronous external profit recognition and settlement ordering rather than a local single-transaction assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Update tranche asset accounting so deposit pricing cannot exclude already-earned controller vault profit. Practical options include forcing settlement before deposits, including unsettled vault excess in the tranche total-assets view, or blocking deposits while controller vault assets exceed settled tranche claims by an unallocated amount.

### [M-02] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:447-457`; `src/TrancheController.sol:497-518`; `src/TrancheStrategy.sol:97-106`; `src/Hook.sol:176-180`; `src/Hook.sol:298-302`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verification trace identifies a window after profitable settlement where assigned profit is held as pending excess but has not yet been realized into the tranche baseline by a tranche report. In that interval, the strategy total-assets path still reads controller live assets, and the live-assets view excludes pending excess. The same stale tranche NAV can feed hook deposit-limit calculations when the tranche is the target vault. This section is report-blocked for insufficient evidence, so the body limits the claim to the directly traced ordering issue between settlement, report, share pricing, and cap headroom.

**Impact**:
Deposits and deposit-cap checks can operate on a value that omits profit already assigned to a tranche but not yet realized by report. The postcondition is a temporary mismatch in share pricing and cap consumption until the tranche report path moves pending excess into baseline accounting.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the relevant behavior is a code-traceable state window rather than a standalone local harm assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Ensure assigned excess is reflected before any action uses tranche NAV or deposit-limit headroom. This can be done by having deposit and cap paths realize pending excess first, by including pending excess in the total-assets view, or by making settlement and tranche reports atomic for affected tranches.

### [M-03] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:413-437`; `src/Hook.sol:183-190`; `src/TrancheStrategy.sol:148-158`; `src/TrancheController.sol:482-563`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The code trace supports a stale-loss window before controller settlement applies the reverse-priority waterfall. A tranche withdrawal limit is derived from hook capacity and controller vault withdrawal capacity, not from current tranche coverage or pending waterfall loss. The withdrawal path accrues and debits the caller tranche baseline, redeems from the main vault, and transfers the assets received, while loss allocation to reserve and junior tranches happens only during settlement. This section is report-blocked for insufficient evidence, so it should be read as a conservative run-incentive and ordering concern, not as proof that a redeemer avoids all Yearn redemption loss.

**Impact**:
Junior holders may be able to exit before the controller imposes the intended first-loss haircut, leaving remaining holders exposed to a later waterfall allocation. The postcondition is a timing-dependent redistribution of loss among tranche holders who withdraw before versus after settlement.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the harm depends on an inter-transaction external loss-recognition window and subsequent settlement ordering.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Constrain withdrawals when the controller vault position indicates unsettled loss, or force settlement before tranche withdrawals and withdraw-limit reporting. Withdrawal limits should account for current tranche coverage and the pending waterfall effect, especially for lower-priority tranches.

### [M-04] Verification

**Severity**: Medium
**Location**: `src/periphery/Keeper.sol:19-28`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855`; `src/TrancheFactory.sol:97-101`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the shared keeper batch calls controller settlement and then reports every tranche in a single transaction. Each tranche report is gated by the strategy-local keeper or management authorization inherited from the Yearn strategy implementation. The factory installs an initial keeper at deployment, but strategy-local management can later rotate that keeper independently. This section is report-blocked for insufficient evidence, so the issue is framed as brittle automation coupling: one tranche with divergent local keeper configuration can revert its report call and roll back the shared batch path.

**Impact**:
The one-shot settle-and-report automation path can be denied service by a single tranche authorization mismatch, delaying coordinated settlement and reporting even if direct fallback operations remain possible. The postcondition is operational liveness degradation for the canonical batch route.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the behavior follows directly from the batch loop and inherited report authorization checks.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Keep batch automation authority synchronized with every tranche, or change the batch path to tolerate per-tranche report failures without reverting already valid work. Governance and deployment tooling should enforce that the shared keeper remains authorized wherever the shared batch route is expected to operate.

### [M-05] Verification

**Severity**: Medium
**Location**: `src/TrancheFactory.sol:26-28`; `src/TrancheFactory.sol:89-101`; `src/periphery/Authorizer.sol:52-72`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The trace shows a split between protocol role administration and factory-local deployment defaults. The factory stores its own management, fee recipient, and keeper values, and its address setter is gated by the factory-local management address. Newly deployed tranches are configured from those local factory slots. The separate authorizer manages protocol roles, but the verified factory path does not read authorizer roles or synchronize defaults after a role migration. This section is report-blocked for insufficient evidence, so the claim is limited to stale future deployment configuration after partial authority migration.

**Impact**:
Future tranches can be seeded with outdated manager or keeper values even after operational authority has been migrated elsewhere in the role system. The postcondition is an authority-boundary mismatch that can require manual remediation and may leave new deployments under stale operational defaults.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the issue is established by state ownership and authorization tracing rather than a runtime exploit assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Unify the source of truth for deployment authority and strategy defaults. Either make the factory consult the authorizer for current roles during deployment, or add a migration procedure that updates factory-local defaults atomically with role changes and prevents stale managers from retaining exclusive update power.

### [M-06] Verification

**Severity**: Medium
**Location**: `src/TrancheFactory.sol:97-101`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869`; `src/periphery/EmergencyAdmin.sol:34-58`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the factory installs a shared emergency admin at tranche deployment, but the accepted strategy-local management address can later replace the downstream Yearn emergency admin. The shared emergency admin contract authorizes its own callers through the protocol authorizer and then forwards emergency actions to a target strategy. If the target no longer recognizes the shared contract as its local emergency admin, those forwarded calls can fail at the strategy boundary. This section is report-blocked for insufficient evidence, so it is stated as an incident-response authority gap rather than a direct custody loss.

**Impact**:
A tranche can become disconnected from the shared emergency response path after local management rewires emergency authority. The postcondition is loss of expected shared pause or emergency-withdraw capability for that tranche during an incident, increasing response time and coordination risk.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the relevant behavior is an authorization-boundary trace across deployment, local management acceptance, and emergency forwarding.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Prevent strategy-local management from silently removing the shared emergency admin, or make shared emergency tooling detect and reject unsupported targets before relying on them. Emergency authority changes should be governed, emitted, and synchronized with the protocol-level authorizer assumptions.

### [M-07] Verification

**Severity**: Medium
**Location**: `src/Hook.sol:183-190`; `src/TrancheController.sol:333-336`; `src/TrancheController.sol:428-436`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The code trace identifies a mismatch between the withdraw-cap view exposed through the tranche path and the inherited standard withdraw overload's no-loss semantics. The hook cap can use controller capacity derived from the Yearn vault's redeem capacity converted to assets, which is not the same as a guarantee that a standard asset-denominated withdrawal will complete without loss. The inherited three-argument withdraw overload uses a zero max-loss default, while the ytranche controller withdrawal path may receive fewer assets than requested from the main Yearn vault and transfer only what was received. This section is report-blocked for insufficient evidence, so the issue is framed as an integration mismatch rather than a proven user-funds loss.

**Impact**:
Routers, frontends, or integrators can observe positive withdraw capacity and then call the standard withdraw path only to hit a loss-tolerance revert when the underlying exit can deliver less than the requested assets. The postcondition is failed withdrawals and misleading ERC4626 capacity signaling under loss conditions.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the mismatch follows from inherited Yearn loss handling and local withdraw-cap code paths.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Align reported withdraw capacity with the semantics of the callable withdraw overload. Either expose capacity only when the no-loss standard withdraw can succeed, route users toward redeem or loss-tolerant withdrawal flows, or override the relevant ERC4626 view and withdrawal behavior so `maxWithdraw()` does not overstate executable no-loss withdrawals.

### [M-08] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:280-288`; `src/TrancheController.sol:338-345`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the reserve sweep event emits the raw share amount transferred from the reserve ERC4626 vault, while nearby reserve accounting views are denominated in underlying assets. The event name and field do not indicate that the emitted amount is shares rather than assets. Reserve assets and backing assets convert reserve-vault shares to assets, so off-chain consumers may reasonably compare the sweep event to asset-denominated reserve views. This section is report-blocked for insufficient evidence, so the claim is limited to observability and accounting ambiguity, not direct custody impact.

**Impact**:
Reserve migrations, accounting dashboards, and solvency monitoring can misstate the value moved if event consumers treat the emitted amount as underlying assets when the reserve share price is not 1:1. The postcondition is off-chain reserve reporting error caused by ambiguous units.

**PoC Result**:
Verification was structural only. A local test could assert the emitted raw value, but no executable PoC was attempted because the harm is off-chain interpretation ambiguity.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Rename the event field or emit both reserve shares and corresponding asset value. Documentation and indexer schemas should clearly distinguish ERC4626 reserve shares from underlying assets wherever reserve movements are reported.

### [M-09] Verification

**Severity**: Medium
**Location**: `src/LockedTrancheStrategy.sol:156-176`; `src/LockedTrancheStrategy.sol:196-210`; `src/TrancheStrategy.sol:118-124`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The trace shows that locked cooldown state changes are observable when a cooldown starts or is canceled, but not when withdrawal burns consume cooldown shares. The withdrawal hook mutates or deletes the owner's cooldown bucket after the parent post-withdraw hook, yet emits no event for partial or full consumption. The inherited tranche hook does not emit a locked-cooldown consumption signal either. This section is report-blocked for insufficient evidence, so it is framed as an event-replay and monitoring gap rather than a direct withdrawal bypass.

**Impact**:
Event-only observers cannot reconstruct the historical lifecycle of locked cooldown shares after withdrawals. The postcondition is that indexers and monitoring systems may lose whether, when, and how many cooldown shares were consumed unless they also perform storage reads at the right times.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the issue is established by the event and hook paths rather than a local state-transition exploit.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Emit a cooldown-consumption event from the withdrawal hook whenever cooldown shares are reduced or deleted. Include the owner, shares consumed, remaining shares, and relevant timestamps so event replay can reconstruct the lifecycle without relying on storage polling.

---

## Low Findings

### [L-01] Profit-path auto-unfreeze omits the matching tranche-unfrozen event

**Severity**: Low

**Location**: `src/TrancheController.sol:255-263`; `src/TrancheController.sol:497-515`

**Description**:
The explicit management unfreeze path clears `frozen`, resets `lastAccrual`, and emits `TrancheFrozenSet(_tranche, false)`. The profit settlement path also clears `tranche.frozen`, but it does so inside the surplus distribution loop without emitting the same event. Because this entry is report-blocked for insufficient evidence, the issue should be read as an observability mismatch rather than a proven accounting exploit. The state transition is still real in the cited code: a tranche can move from frozen to unfrozen through profit settlement with no corresponding event for indexers, operators, or monitoring rules that rely on `TrancheFrozenSet`.

```solidity
function unfreeze(address _tranche) external isAuthorized(MANAGEMENT_ROLE) {
 Tranche storage tranche = tranches[_tranche];
 require(tranche.registered, "!tranche");

 tranche.frozen = false;
 tranche.lastAccrual = block.timestamp;

 emit TrancheFrozenSet(_tranche, false);
}
```

```solidity
if (tranche.frozen) {
 tranche.frozen = false;
}
```

**Impact**:
Off-chain systems can miss an unfrozen transition when it happens through settlement profit rather than the management function. That can leave dashboards, alerting, or operational reconciliation temporarily out of sync with contract state. No direct fund-loss path is established by the available evidence.

**Evidence Tag**: CODE-TRACE

**PoC Result**:
Verification was not executed for this report body entry; treat the impact as unproven beyond the cited code trace.

**Recommendation**:
Emit the same unfreeze event when settlement clears `tranche.frozen`, or route the state change through a shared internal helper that updates the flag and emits the event consistently. If settlement intentionally avoids the event, document that distinction so monitoring systems can poll state after profitable settlements.

### [L-02] Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller

**Severity**: Low

**Location**: `src/Hook.sol:196-208`; `src/Hook.sol:227-244`

**Description**:
`available_deposit_limit` only applies the `open` and `allowed` gate when the receiver is not the controller. The comments state that controller-routed deposits are always permitted because end users are gated at the tranche level, while reserve deposits receive an additional unlimited special case when `reserveDepositInProgress()` is true. The cited code therefore creates a policy distinction: a main-vault deposit with the controller as receiver does not use the same `open` or allowlist branch as ordinary receivers. This entry is report-blocked for insufficient evidence, so the body does not assert that an unauthorized external caller can exploit the branch; it records the conservative risk that main-vault admission policy depends on the caller reaching this controller-receiver route only through intended tranche/controller flows.

```solidity
function available_deposit_limit(address _receiver) external view returns (uint256) {
 // No limits for the reserve vault deposits.
 if (_receiver == address(CONTROLLER) && CONTROLLER.reserveDepositInProgress()) {
 return type(uint256).max;
 }

 // Main-vault gate. The controller itself (Tranche-routed deposits) is
 // always permitted -- end users are already gated at the Tranche level.
 if (_receiver != address(CONTROLLER) && !open && !allowed[_receiver]) {
 return 0;
 }

 return _vaultDepositLimit(address(VAULT));
}
```

**Impact**:
If an unintended path can deposit into the main vault with the controller as receiver, the global open/allowlist setting would not block that deposit. The demonstrated consequence is a potential admission-control blind spot rather than a proven loss of assets. The post-deposit hook still meters deposits by `msg.sender`, except for the explicit reserve in-progress case.

**Evidence Tag**: CODE-TRACE

**PoC Result**:
Verification was not executed for this report body entry; treat exploitability as unresolved and limited to the code-level policy difference above.

**Recommendation**:
Make the controller-receiver exception explicit and narrow. For example, require a controller-owned in-progress flag for all controller-receiver main-vault deposits, or add a caller/source check that proves the deposit originated from the tranche route expected by the design. Add tests covering closed vault, unallowed receiver, reserve deposit, and tranche-routed controller receiver behavior.

### [L-03] startCooldown(uint256) can truncate extreme share amounts into uint128 cooldown state

**Severity**: Low

**Location**: `src/LockedTrancheStrategy.sol:156-169`; `src/LockedTrancheStrategy.sol:209`

**Description**:
`startCooldown` accepts a `uint256` share amount, checks it against the caller balance, and then stores it in `UserCooldown.shares` as `uint128(_shares)`. In Solidity, an explicit downcast to `uint128` can discard high bits for values above the `uint128` range, so an extreme share amount can be recorded as a smaller cooldown amount than the caller supplied. The withdrawal hook later subtracts `uint128(_shares)` from the stored cooldown balance when the withdrawal burns less than the recorded amount. This entry is report-blocked for insufficient evidence because the available record does not prove that realistic share supply or decimal conditions can reach the truncation range, but the type mismatch is present in the cited code.

```solidity
uint256 bal = TokenizedStrategy.balanceOf(msg.sender);
require(_shares <= bal, "Insufficient balance for cooldown");

uint256 cooldownEnd = block.timestamp + cooldownDuration;
uint256 windowEnd = cooldownEnd + withdrawalWindow;

cooldowns[msg.sender] =
 UserCooldown({cooldownEnd: uint64(cooldownEnd), windowEnd: uint64(windowEnd), shares: uint128(_shares)});
```

```solidity
if (_shares >= cooldown.shares) {
 delete cooldowns[_owner];
} else {
 cooldown.shares -= uint128(_shares);
}
```

**Impact**:
Under extreme balances, the cooldown record could understate the number of shares the user attempted to lock, which may shorten or distort the locked-share lifecycle for that account. The practical impact is bounded by whether the strategy can ever mint or account for balances above `type(uint128).max`. No realistic exploit path is established by the available evidence.

**Evidence Tag**: CODE-TRACE

**PoC Result**:
Verification was not executed for this report body entry; treat the issue as a defensive type-safety concern rather than a proven reachable exploit.

**Recommendation**:
Reject cooldown amounts above `type(uint128).max` before storing them, or widen `UserCooldown.shares` to `uint256` so it matches the public function argument and token balance type. Keep event values and stored values aligned so off-chain consumers do not observe a cooldown amount that differs from contract state.

---

## Priority Remediation Order

1. **H-01** — Governance handoff does not migrate tranche hook authority *(Before launch)*
2. **H-14** — High *(Before launch)*
3. **H-15** — High *(Before launch)*
4. **H-16** — Medium *(Before launch)*
5. **M-01** — Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS *(Before launch)*
6. **M-02** — Pending excess is excluded from tranche NAV and caps between settle() and report() *(Before launch)*
7. **M-03** — Junior holders can exit against stale face-value claims before a loss is settled *(Before launch)*
8. **M-04** — A tranche manager can break the shared settleAndReport() automation path *(Before launch)*
9. **M-05** — Factory operator migration is split from Authorizer and can seed stale tranche config *(Before launch)*
10. **M-06** — Strategy-local management can sever shared emergency control over a tranche *(Before launch)*
11. **M-07** — maxWithdraw() can overstate standard-withdraw success under Yearn loss semantics *(Before launch)*
12. **M-08** — ReserveSwept emits reserve-vault shares as an ambiguous amount *(Before launch)*
13. **M-09** — Locked cooldown shares are consumed without replayable lifecycle events *(Before launch)*
14. **L-01** — Profit-path auto-unfreeze omits the matching tranche-unfrozen event *(Recommended)*
15. **L-02** — Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller *(Recommended)*
16. **L-03** — startCooldown(uint256) can truncate extreme share amounts into uint128 cooldown state *(Recommended)*


---

## Appendix A: Excluded Findings

| Severity | Title | Exclusion Reason |
|----------|-------|------------------|
| High | Keeper/report authority drift can prolong the post-settle pendingExcess stale-NAV/cap window | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-04 and M-02, and the unverified combined chain is deferred for human review. |
| High | Pre-settlement vault profit outside tranche NAV becomes post-settlement pendingExcess across adjacent stale windows | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-01 and M-02 without semantic loss. |
| Medium | Receiver-controller direct deposits can feed stale pre-settlement profit and post-settle pending-excess states | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; donation-funded source path is retained in L-02 and related stale-profit contexts are retained in M-01 and M-02. |
| Informational | Direct hook calls consume caller-owned buckets only | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as refuted/safe, confirming expected bucket-keying behavior rather than a vulnerability. |
| Informational | Hook bucket keying is safe for direct calls | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |
| Informational | Reserve draw flag resets atomically on revert | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |