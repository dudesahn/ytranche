# Security Audit Report — ytranche

**Date**: 2026-06-25
**Auditor**: Automated Security Analysis (Plamen V2)
**Scope**: /Users/dudesahn/Documents/GitHub/codex/review/ytranche

---

## Executive Summary

This security audit examined `ytranche`. The audit identified **14 findings**: 0 Critical, 5 High, 7 Medium, 2 Low, 0 Informational.

The most severe issues:

_No Critical findings._

Findings should be addressed in the **Priority Remediation Order** at the end of this report. Critical and High findings warrant immediate attention before any further deployment activity.

## Summary

| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 5 |
| Medium | 7 |
| Low | 2 |
| Informational | 0 |
| **Total** | **14** |

### Components Audited

| Component | Source | Status |
|-----------|--------|--------|
| `*.sol` | `src/**/*.sol` | In scope |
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

---

## High Findings

### [H-01] Impact Premise [CONTESTED]

**Severity**: High
**Location**: src/TrancheController.sol:188-203, src/TrancheController.sol:447-455, lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183 (+2 more)
**Description**:
The controller allows a tranche to join the waterfall with `baselineAssets = 0` and `pendingExcess = 0`, but it does not require the tranche to have any shares outstanding before it can accrue realized value. Later profit settlement can still allocate `pendingExcess` to that empty tranche, and `realizeExcess()` converts the queued amount into live `baselineAssets`. At that point the tranche can hold assets before any depositor exists. Yearn's zero-supply conversion path then mints first-deposit shares at a forced `1:1` price, rather than pricing against the already accumulated assets:

```solidity
tranches[_tranche] = Tranche({
 registered: true,
 targetRatePerSecondWad: ratePerSecondWad,
 excessShareBps: _excessShareBps,
 baselineAssets: 0,
 lastAccrual: block.timestamp,
 frozen: false,
 pendingExcess: 0
});

realized = tranche.pendingExcess;
if (realized == 0) return 0;
tranche.pendingExcess = 0;
tranche.baselineAssets += realized;

if (totalSupply_ == 0) return assets;
```

This establishes that pre-existing realized assets and first-deposit pricing are decoupled. The available record does not prove whether a live deployment can reach this state with economically meaningful amounts, so the issue is retained only as a conservative structural concern.

**Impact**:
If an empty tranche can receive realized assets before any shares exist, the first depositor may obtain a claim on those assets at a `1:1` mint price rather than paying the higher share price that a funded tranche would imply. That can transfer value from the shared settlement flow into the first depositor's position. Because the evidence here is structural and no executable exploit trace was produced, the practical exploitability remains insufficiently established.

**Evidence Tag**: [CODE-TRACE]
**Recommendation**:
Prevent empty tranches from accumulating distributable value before they have live supply, or make first-deposit pricing account for any pre-existing realized assets. Acceptable approaches include gating excess realization until `totalSupply() > 0`, redirecting value assigned to zero-supply tranches, or introducing a seed-liquidity initialization flow so the first depositor cannot capture assets that were recognized earlier.

### [H-02] Claim [CONTESTED]

**Severity**: High
**Location**: src/TrancheController.sol:363-380, src/TrancheController.sol:413-436, src/Hook.sol:183-189
**Description**:
The protocol exposes a seniority-aware coverage view, but the live withdrawal path does not enforce that ordering before redeeming shared main-vault liquidity. `trancheCoverage()` walks `tranchesByPriority`, consumes `remainingBacking`, and returns each tranche's claim and covered amount as if losses were being absorbed in waterfall order. By contrast, the hook only checks a tranche's rate bucket and aggregate vault deliverability, and `withdrawFromTranche()` caps the request to the caller's own baseline before redeeming from the shared main vault:

```solidity
function withdrawCap(address _tranche) external view returns (uint256) {
 return _min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw());
}

uint256 trancheClaim = _liveAssetsView(tranche) + tranche.pendingExcess;
uint256 trancheCovered = _min(trancheClaim, remainingBacking);

if (_amount > tranche.baselineAssets) {
 _amount = tranche.baselineAssets;
}
VAULT.redeem(sharesToRedeem, address(this), address(this));
```

That means pre-settlement redemptions are effectively first-come, first-served against shared liquidity, even though the protocol separately reports a senior-first coverage model. The reserve is also explicitly described as a settlement-time backstop rather than a redemption source, so there is no redemption-time mechanism that restores the promised waterfall ordering.

**Impact**:
Junior holders that redeem earlier can consume main-vault liquidity before a loss event is settled, reducing what remains immediately withdrawable for more senior tranches during the same window. In stressed conditions, the user-visible coverage semantics and the actual exit path can diverge, which can cause senior holders to receive less timely liquidity than the waterfall model suggests and can change who bears interim liquidity shortfalls.

**Evidence Tag**: [CODE-TRACE]
**Recommendation**:
Align the withdrawal gate with the seniority model that `trancheCoverage()` reports. The controller or hook should enforce tranche-priority constraints during redemption, or explicitly redesign the product semantics so documentation, accounting views, and exit behavior all reflect a first-come, first-served liquidity model rather than a settlement-only waterfall.

### [H-03] Impact Premise [CONTESTED]

**Severity**: High
**Location**: src/periphery/Authorizer.sol:91-127, src/TrancheStrategy.sol:60-80, src/TrancheFactory.sol:50-85
**Description**:
Central governance transfer and tranche hook control are implemented through different authority planes. `Authorizer.grantRole()` updates the live `GOVERNANCE_ROLE` holder through a two-step handoff, but each tranche separately stores a constructor-time `GOVERNANCE` address and requires that exact address for `setHook()`. The factory passes its own immutable governance address into each newly deployed tranche, and there is no later setter that synchronizes existing tranches with the central authorizer:

```solidity
super.grantRole(role, account);
_revokeRole(pendingRole, account);
_revokeRole(role, previous);

require(msg.sender == GOVERNANCE, "!governance");
hook = IHook(_newHook);

new TrancheStrategy(_asset, _name, _controller, _hook, GOVERNANCE)
```

This shows that governance rotation in the central role registry does not automatically rotate hook authority for already deployed tranches. The code therefore leaves a stale-control condition possible, but the available evidence does not establish how governance is operationally managed in production or whether this authority split is intentional and accepted.

**Impact**:
If protocol operators treat the central authorizer as the single source of governance truth, an older governance address may still retain the ability to rotate a live tranche's hook after a nominal handoff. That can preserve control over deposit and withdrawal policy at the tranche level even after central governance changes. Because the current record does not prove deployment-context misuse, this remains a report-blocked authority-boundary concern rather than a fully established exploit.

**Evidence Tag**: [CODE-TRACE]
**Recommendation**:
Unify hook-rotation authority with the same governance source used elsewhere in the protocol. A tranche should either consult the authorizer dynamically for hook changes or expose an explicit migration path that updates tranche-local governance when central governance rotates, so live hook control cannot remain pinned to a stale address.

### [H-04] Impact Premise [CONTESTED]

**Severity**: High
**Location**: src/TrancheStrategy.sol:109-113, src/LockedTrancheStrategy.sol:107-118, lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579
**Description**:
Yearn management rights on each tranche remain live even though those controls do not consult the protocol's central authorization layer. The inherited Yearn strategy exposes several `onlyManagement` mutators, including management rotation, keeper updates, emergency-admin changes, and fee-recipient changes. The locked tranche adds more tranche-specific `onlyManagement` knobs for cooldown and withdrawal-window parameters:

```solidity
function setPendingManagement(address _management) external onlyManagement { ... }
function setKeeper(address _keeper) external onlyManagement { ... }
function setEmergencyAdmin(address _emergencyAdmin) external onlyManagement { ... }
function setPerformanceFeeRecipient(address _performanceFeeRecipient) external onlyManagement { ... }

function setCooldownDuration(uint256 _newCooldownDuration) external onlyManagement { ... }
function setWithdrawalWindow(uint256 _newWithdrawalWindow) external onlyManagement { ... }
```

Those entry points can materially affect operator behavior and user exits, yet they are controlled by tranche-local Yearn management rather than by the central authorizer. The code therefore demonstrates an independent admin plane, but the available record does not prove that this separation violates the intended trust model for deployed systems.

**Impact**:
If central governance rotates while tranche-local management remains elsewhere, operationally important settings can continue to change outside the protocol's primary role registry. That can complicate incident response, delegation boundaries, and assumptions about who controls user exit timing or Yearn operational roles. Because no deployment-context misuse was proven, the concern is retained only as a blocked control-plane mismatch.

**Evidence Tag**: [CODE-TRACE]
**Recommendation**:
Decide whether tranche-local Yearn management is intended to remain independent. If not, route these `onlyManagement` powers through a central authority model or provide an enforced migration mechanism that moves tranche management alongside governance handoffs. If the separation is intentional, document it clearly and operationalize it as an explicit trust assumption.

### [H-05] Claim [CONTESTED]

**Severity**: High
**Location**: src/TrancheController.sol:523-529, src/TrancheController.sol:574-585 (+1 more)
**Description**:
Loss settlement can consume reserve assets without emitting any event that states how much reserve support was actually used. On the loss path, `settle()` computes `fromReserve` and invokes `_drawReserveToMain(fromReserve)` before any remaining loss is pushed down the tranche waterfall. `_drawReserveToMain()` then redeems reserve-vault shares, measures the assets received, and redeposits them into the main vault, but the controller's declared events cover only reserve funding, reserve sweeping, tranche loss/freeze updates, and the aggregate `Settled(int256 pnl)` outcome:

```solidity
uint256 fromReserve = _min(loss, reserveAssets());
if (fromReserve > 0) {
 uint256 drawn = _drawReserveToMain(fromReserve);
 loss -= _min(loss, drawn);
}

event ReserveFunded(address indexed funder, uint256 amount);
event ReserveSwept(address indexed receiver, uint256 amount);
event Settled(int256 pnl);

reserveVault.redeem(sharesToRedeem, address(this), address(this));
received = ASSET.balanceOf(address(this)) - balanceBefore;
VAULT.deposit(received, address(this));
```

As a result, an economically meaningful reserve backstop action occurs on-chain without first-party logs that say how much reserve was drawn, how much was actually received after redemption, or how much loss remained once the draw completed. Observers can infer some of this indirectly from storage and downstream transfers, but they cannot reconstruct the reserve contribution from controller events alone.

**Impact**:
Off-chain monitoring, accounting, and incident analysis lose direct visibility into how much of a loss was absorbed by reserve support versus by tranche impairment. That weakens the protocol's auditability during stressed settlements and makes it harder for integrators and users to distinguish between reserve depletion and tranche-level loss allocation from event streams alone.

**Evidence Tag**: [CODE-TRACE]
**Recommendation**:
Emit a dedicated event whenever reserve assets are automatically drawn during settlement. The event should record the requested reserve support, redeemed shares if relevant, assets actually received, and the residual loss after the draw so downstream observers can reconstruct loss absorption from logs without replaying internal accounting.

---

## Medium Findings

### [M-01] Unsettled profit can be reassigned by post-accrual tranche configuration changes [CONTESTED]

**Severity**: Medium
**Location**: `src/TrancheController.sol:188-213, src/TrancheController.sol:244-252, src/TrancheController.sol:482-518`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
The controller settles profit against whatever tranche ordering and excess-share map exists at the moment `settle()` executes, not the configuration that was in place while that profit accrued. `setTrancheTargetBps()` explicitly checkpoints accrued state before changing rates, but `setTrancheExcessShareBps()` does not do the same for excess-share changes, and tranche insertion also rewires seniority without forcing a settlement first. The result is a temporal mismatch: previously earned but unsettled profit can be distributed under a later governance-selected configuration rather than the one that economically produced it.

```solidity
function setTrancheExcessShareBps(address _tranche, uint16 _newBps) external isAuthorized(GOVERNANCE_ROLE) {
 Tranche storage tranche = tranches[_tranche];
 require(tranche.registered, "!tranche");
 require(uint256(_newBps) + _totalExcessShareBpsExcluding(_tranche) <= MAX_BPS, "excess > MAX_BPS");

 tranche.excessShareBps = _newBps;
 emit TrancheExcessShareSet(_tranche, _newBps);
}
```

Because `settle()` later computes the entire positive PnL in one shot and allocates it across the current `tranchesByPriority` list using the current `excessShareBps` values, the code supports the verifier's fairness concern even without an exploit harness.

**Impact**:
Profit attribution can be changed after the fact. Governance can insert a tranche or retune excess-share weights after profits have already accrued but before settlement, causing value that was economically generated under one waterfall to be assigned under another. This is primarily a distribution-integrity and governance-boundary issue rather than a direct theft primitive, but it can materially skew tranche economics and retrospective accounting.

**PoC Result**:
Verification skipped. The verifier classified this as a structural issue with no executable harm assertion and did not run a PoC.

**Recommendation**:
Checkpoint the system before any mutation that changes excess distribution semantics or priority ordering. At minimum, force a settlement before `registerTrancheAt()` and `setTrancheExcessShareBps()`, or persist per-epoch accounting so pre-change profit is distributed under the configuration that existed while it accrued.

### [M-02] Reserve solvency views assume redeemability that the reserve onboarding path does not enforce [CONTESTED]

**Severity**: Medium
**Location**: `src/TrancheController.sol:216-229, src/TrancheController.sol:338-341, src/TrancheController.sol:523-529 (+2 more)`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
The reserve-vault integration accepts any ERC4626 vault with the same underlying asset, but the controller's solvency views treat reserve shares as if they were synchronously redeemable at their nominal converted value. That assumption is stronger than what `setReserveVault()` actually validates. Later, on the loss path, the code can only realize the amount allowed by live `maxRedeem` and `previewWithdraw`, so the accounting surface and the executable reserve bridge can diverge whenever the reserve vault is illiquid, delayed, lossy, or otherwise operationally constrained.

```solidity
function setReserveVault(address _newReserveVault) external isAuthorized(GOVERNANCE_ROLE) {
 if (_newReserveVault != address(0)) {
 require(IERC4626(_newReserveVault).asset() == address(ASSET), "asset mismatch");
 }
 if (address(reserveVault) != address(0)) {
 require(reserveVault.balanceOf(address(this)) == 0, "reserve not empty");
 }
 reserveVault = IERC4626(_newReserveVault);
}
```

The verifier's trace is consistent with the code: `reserveAssets()` uses `convertToAssets(balanceOf(controller))`, but actual loss absorption is bounded by what the reserve vault will redeem in the moment.

**Impact**:
Coverage and tranche-solvency views can overstate the amount of first-loss backing that is actually realizable during settlement. That can make the system appear better collateralized than it is under stress, delay accurate loss recognition, and leave junior-to-senior waterfall outcomes dependent on reserve-vault behavior that governance never validated at onboarding.

**PoC Result**:
Verification skipped. The verifier treated this as a structural accounting issue and did not execute a PoC.

**Recommendation**:
Restrict reserve vaults to implementations that satisfy explicit liquidity and redemption assumptions, or reflect executable redeemability in accounting by valuing reserve support with a more conservative measure than nominal `convertToAssets(balanceOf(...))`. Governance-side checks and documentation should also state whether asynchronous or capacity-constrained ERC4626 reserves are in scope.

### [M-03] `settleAndReport()` makes system-wide settlement progress dependent on every tranche report succeeding [CONTESTED]

**Severity**: Medium
**Location**: `src/periphery/Keeper.sol:19-28, src/TrancheStrategy.sol:101-106, lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:93-97, lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:138-168`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
The keeper helper performs controller settlement and then immediately reports every tranche inside the same transaction, with no failure isolation between those steps. A later tranche `report()` flows through the inherited hook stack, realizes pending excess, and then runs the Yearn health check, which can revert if post-settlement assets fall outside configured limits. Under normal EVM atomicity, any such revert unwinds the earlier successful `settle()` call and every preceding report in the loop, so a single tranche failure can block recognition of losses or profits for the entire system through this operational path.

```solidity
function settleAndReport() external isAuthorized(KEEPER_ROLE) {
 CONTROLLER.settle();

 address[] memory tranches = CONTROLLER.getTranchesByPriority();
 uint256 trancheCount = tranches.length;
 for (uint256 i = 0; i < trancheCount; ++i) {
 ITrancheStrategy(tranches[i]).report();
 }
}
```

The verifier did not need a runtime harness to establish the rollback edge: the call graph and the health-check `require` are sufficient to show that this helper couples global settlement progress to all downstream report outcomes.

**Impact**:
One tranche with a failing or unexpectedly bounded report can delay settlement finality for every tranche reached through the helper. That can postpone loss recognition, defer pending-excess realization, and create operational fragility where keepers must either avoid the helper or repair the problematic tranche before system accounting can advance through the intended path.

**PoC Result**:
Verification skipped. The verifier classified the issue as structural and relied on code-trace evidence rather than an executed failing-report harness.

**Recommendation**:
Decouple settlement from per-tranche reporting. The simplest fix is to make settlement its own committed transaction and run tranche reports separately, or add explicit failure isolation so one tranche's report failure cannot revert already-completed global settlement progress.

### [M-04] Controller solvency views can be mistaken for executable withdrawal liquidity [CONTESTED]

**Severity**: Medium
**Location**: `src/TrancheController.sol:328-380, src/Hook.sol:183-190`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
The controller exposes nominal valuation and executable liquidity through different interfaces, but the higher-level solvency surfaces are built from nominal Yearn share valuation rather than live redeemability. `vaultAssets()` and the downstream `backingAssets()` and `trancheCoverage()` views use `convertToAssets(balanceOf(controller))`, while the withdrawal path and the hook's user-facing cap are constrained by `maxRedeem`, `previewWithdraw`, and realized proceeds. If integrators or operators read the solvency surfaces as though they represented cash-exitable liquidity, they will overestimate what can actually be delivered during a withdrawal.

```solidity
function vaultAssets() public view returns (uint256) {
 return VAULT.convertToAssets(VAULT.balanceOf(address(this)));
}

function vaultMaxWithdraw() external view returns (uint256) {
 return VAULT.convertToAssets(VAULT.maxRedeem(address(this)));
}
```

The verifier's conclusion is limited but supported: the code intentionally separates valuation and deliverability, yet the naming and downstream usage leave room for operational misinterpretation.

**Impact**:
Coverage dashboards, hooks, or downstream integrations can read a larger asset figure than the vault can currently redeem. In constrained-liquidity conditions, that mismatch can produce stale or optimistic withdrawal expectations, misstate practical tranche protection, and complicate incident handling when nominal coverage appears healthy but real exits are bounded.

**PoC Result**:
Verification skipped. No constrained-liquidity harness was executed; the finding rests on the static mismatch between valuation and executable-withdrawal code paths.

**Recommendation**:
Make the distinction explicit in both naming and interface design. If solvency views are intended as NAV only, document them as such and consider adding clearly named executable-liquidity views wherever downstream components need deliverable capacity. If user-facing logic depends on the numbers, prefer the stricter deliverability metric.

### [M-05] New tranche deployments ignore the configured performance-fee recipient [CONTESTED]

**Severity**: Medium
**Location**: `src/TrancheFactory.sol:26-28, src/TrancheFactory.sol:89-100`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
`TrancheFactory` advertises a configurable `performanceFeeRecipient`, but the deployment path for new tranches never uses it. New strategies are created by the factory, and the inherited Yearn initialization logic assigns `msg.sender` as management, keeper, and performance-fee recipient during initialization. `_configureStrategy()` later updates keeper, emergency admin, and pending management, but it does not call the strategy setter that would move the fee recipient to the configured treasury. That leaves freshly deployed tranches pointing performance fees at the factory contract until a separate management action corrects them.

```solidity
constructor(address _asset, string memory _name) {
 asset = ERC20(_asset);
 TokenizedStrategy = ITokenizedStrategy(address(this));
 _delegateCall(
 abi.encodeCall(
 ITokenizedStrategy.initialize,
 (_asset, _name, msg.sender, msg.sender, msg.sender)
 )
 );
}
```

This is a direct configuration drift issue: the factory stores one intended recipient, but new deployment semantics initialize another.

**Impact**:
New tranches can accrue performance fees to the factory rather than the intended treasury or fee sink. Even if the funds are not irrecoverably lost, fee routing is wrong at launch, operational reconciliation becomes manual, and deployments depend on a follow-up management step that the factory design appears to imply should already have happened.

**PoC Result**:
Verification skipped. The verifier treated this as a structural deployment-path issue and did not execute a fee-accrual harness.

**Recommendation**:
Immediately set the performance-fee recipient during post-deployment configuration, or pass the intended recipient through the deployment and initialization path so the strategy starts in the correct state. If launch-time correction is intentionally deferred, the factory should not expose a misleading `performanceFeeRecipient` configuration.

### [M-06] Emergency wrapper performs critical control actions without canonical protocol events [CONTESTED]

**Severity**: Medium
**Location**: `src/periphery/EmergencyAdmin.sol:34-58`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
The `EmergencyAdmin` wrapper is an active control plane for high-impact actions such as pausing vaults, shutting down vaults or strategies, forcing emergency withdrawals, and zeroing strategy debt. Those operations are invoked against caller-supplied targets, but the wrapper emits no first-party event describing which action was taken, against which address, or with what parameters. Any logs produced by the downstream Yearn contracts are target-specific side effects rather than a canonical protocol event stream, so off-chain monitoring cannot rely on the wrapper itself for a complete emergency-operations record.

```solidity
function emergencyWithdraw(address _strategy, uint256 _amount) external isAuthorized(EMERGENCY_ROLE) {
 IStrategy(_strategy).emergencyWithdraw(_amount);
}

function zeroMaxDebtForStrategy(address _vault, address _strategy) external isAuthorized(EMERGENCY_ROLE) {
 IVault(_vault).update_max_debt_for_strategy(_strategy, 0);
}
```

The verifier's concern is therefore about observability and auditability rather than authorization bypass: critical actions exist, but their protocol-level log surface is incomplete.

**Impact**:
Incident responders, governance monitors, and indexers may not be able to reconstruct emergency interventions from a single consistent event source. That weakens accountability during high-stress operations, increases reliance on heterogeneous downstream logs, and makes it harder to prove which privileged action occurred and when.

**PoC Result**:
Verification skipped. The verifier relied on code-trace evidence because the issue is an event-surface gap rather than an executable exploit.

**Recommendation**:
Emit wrapper-level events for every privileged action, including the caller, target addresses, and material parameters such as withdrawal amount or new debt cap. The wrapper should provide a canonical audit trail even when underlying targets already emit their own logs.

### [M-07] Mid-waterfall tranche insertion silently rewires incumbent seniority in storage [CONTESTED]

**Severity**: Medium
**Location**: `src/TrancheController.sol:181-213`
**Confidence**: LOW (1 verifier confirmed, Static Analysis: N, PoC: SKIPPED)
**Evidence Tag**: [CODE-TRACE]

**Description**:
Registering a tranche at a non-tail index does more than add a new entry: it shifts every incumbent at or after that index one slot more junior in the controller's stored priority array. The event surface does not describe those incumbent mutations. Instead, the contract emits only `TrancheRegistered` for the new tranche, leaving log-only consumers without enough information to reconstruct which existing tranches moved or what the full post-insertion ordering became. Because the waterfall order feeds coverage and settlement logic, this is a meaningful observability gap around a state change with economic consequences.

```solidity
uint256 len = tranchesByPriority.length;
tranchesByPriority.push(_tranche);
for (uint256 i = len; i > _index; --i) {
 tranchesByPriority[i] = tranchesByPriority[i - 1];
}
tranchesByPriority[_index] = _tranche;

emit TrancheRegistered(_tranche, _index, ratePerSecondWad, _excessShareBps);
```

The verifier's position is narrow and supported by the code: storage state changes affecting incumbent seniority are real, but the emitted event stream is incomplete.

**Impact**:
Off-chain systems that rely on logs to track tranche ordering can become inconsistent with on-chain state after a mid-list insertion. That can degrade monitoring, analytics, governance review, and any external tooling that needs an accurate historical reconstruction of waterfall seniority changes.

**PoC Result**:
Verification skipped. The verifier classified this as a structural event-surface issue and did not run a PoC.

**Recommendation**:
Emit explicit events for incumbent priority shifts or a complete post-update ordering digest whenever governance inserts a tranche at a non-tail index. If the protocol expects indexers to reconstruct waterfall history accurately, the event stream must describe all ordering mutations, not only the newcomer.

---

## Low Findings

### [L-01] Expired cooldown records stop being withdrawable but continue to lock transfers [VERIFICATION NOT EXECUTED]

**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:137-145, src/LockedTrancheStrategy.sol:213-231
**Description**:
Phase 5 verification did not produce a PoC for this finding. Treat as UNVERIFIED. The cooldown accounting returns zero withdrawable assets once the withdrawal window has passed, but the transfer hook still treats the recorded shares as locked until the user clears the record manually. In `availableWithdrawLimit`, the strategy exits early after `windowEnd`, which means an expired record no longer grants withdrawal capacity:

```solidity
UserCooldown memory cooldown = cooldowns[_owner];
if (cooldown.shares == 0) return 0;
if (block.timestamp < cooldown.cooldownEnd) return 0;
if (block.timestamp > cooldown.windowEnd) return 0;
```

The transfer path does not apply the same expiry check. `_preTransferHook` only checks whether a cooldown record still holds shares, then subtracts those shares from the transferable balance and reverts when the user tries to move more than the remainder. As written, a cooldown that has already aged out can still freeze the same shares for transfers until `cancelCooldown()` or a later qualifying withdrawal deletes the record.

**Impact**:
This appears to be an operational lockup rather than a direct asset-loss issue. A holder who misses the withdrawal window can lose both immediate redeemability and transferability for the cooled shares, which can strand position management until the record is manually canceled. Because the affected user can clear the state themselves and the issue does not obviously let another actor seize funds, the practical harm is reduced, but it can still create unexpected liveness friction during stressed exits.

**Evidence Tag**: CODE-TRACE
**Recommendation**:
Make expiry handling consistent across withdrawal and transfer paths. The simplest fix is to treat records past `windowEnd` as inactive everywhere by deleting or ignoring them before transfer checks run. If the current UX is intentional, surface that behavior explicitly and consider auto-canceling expired cooldowns so stale records do not continue to restrict transfers after the withdraw window has closed.

### [L-02] Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure [VERIFICATION NOT EXECUTED]

**Severity**: Low
**Location**: src/Hook.sol:176-180, src/Hook.sol:298-302
**Description**:
Phase 5 verification did not produce a PoC for this finding. Treat as UNVERIFIED. The tranche deposit cap is explicitly bounded by the main vault's current deposit headroom, not just by tranche-local state. `depositCap()` returns the minimum of the tranche bucket and `_vaultDepositLimit(address(VAULT))`, while `_vaultDepositLimit()` itself depends on the main vault's shared rolling limit and aggregate assets:

```solidity
function depositCap(address _tranche) external view returns (uint256) {
 return _min(_vaultDepositLimit(_tranche), _vaultDepositLimit(address(VAULT)));
}

function _vaultDepositLimit(address _target) internal view returns (uint256) {
 return _min(
 _rateLimitAvailable(depositRateLimit[_target]),
 _depositLimitAvailable(depositLimits[_target], IVault(_target).totalAssets())
 );
}
```

Because that second term is shared, direct deposits into the main Yearn vault can reduce the remaining headroom that tranche users observe even when those deposits do not correspond to additional controller-managed tranche exposure. The code therefore appears to couple tranche ingress availability to unrelated main-vault activity, which can crowd out tranche deposits through a shared accounting gate rather than through tranche-specific risk growth.

**Impact**:
The apparent consequence is capacity interference, not immediate fund theft. If direct vault deposits consume the same vault-level limit that tranche deposits reference, tranche deposits can be delayed or denied earlier than operators or users expect, even though tranche-local limits may still have room. That can create denial-of-service style friction around ingress and allocation planning, especially if the system assumes tranche capacity tracks controller exposure more closely than the shared vault bucket actually does.

**Evidence Tag**: CODE-TRACE
**Recommendation**:
Separate direct-vault ingress accounting from tranche-routed ingress if those flows are meant to represent different risk surfaces. In practice, that can mean using distinct rate-limit buckets or excluding approved direct-deposit paths from the tranche-facing capacity calculation. If the shared cap is intentional, document clearly that tranche deposit availability can be reduced by unrelated main-vault deposits so integrators do not rely on tranche-local headroom alone.

---

## Priority Remediation Order

1. **H-01** — Empty tranches can accumulate realized assets and hand them to the first depositor *(Before launch)*
2. **H-02** — Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage *(Before launch)*
3. **H-03** — Governance handoff leaves live tranche hook rotation under the old governor *(Before launch)*
4. **H-04** — Tranche-local Yearn management stays outside central Authorizer control *(Before launch)*
5. **H-05** — Automatic reserve consumption during loss settlement is not emitted *(Before launch)*
6. **H-10** — Low *(Before launch)*
7. **H-16** — Low *(Before launch)*
8. **H-17** — Low *(Before launch)*
9. **M-01** — Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit *(Before launch)*
10. **M-02** — Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce *(Before launch)*
11. **M-03** — Keeper settleAndReport can roll back settlement on one tranche report failure *(Before launch)*
12. **M-04** — Controller solvency views expose main-vault NAV as if it were current executable liquidity *(Before launch)*
13. **M-05** — Factory performance fee recipient configuration is dead and new tranches default fees to the factory *(Before launch)*
14. **M-06** — Emergency wrapper executes critical actions without canonical protocol logs *(Before launch)*
15. **M-07** — Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority *(Before launch)*
16. **L-01** — Expired cooldown records stop being withdrawable but continue to lock transfers *(Recommended)*
17. **L-02** — Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure *(Recommended)*


---

## Appendix A: Excluded Findings

| Severity | Title | Exclusion Reason |
|----------|-------|------------------|
| Low | Cooldown records store share and time fields through narrowing casts without upper-bound enforcement | APPENDIX_ONLY: low-severity bounds-enforcement hardening item from the blind-spot lane; bounded inputs do not show a separate verifier-backed loss path beyond defensive parameter validation. |
| Low | Factory changes to future deployment defaults are silent in logs | APPENDIX_ONLY: true observability issue for future deployments, but it is traceability-only and lower priority than the client-body findings already covering live accounting, authority, and reserve semantics. |
| Low | Cooldown readiness surfaces nominal asset value that still depends on hook and Yearn deliverability | APPENDIX_ONLY: true UX/integration warning, but it is weaker client-body material than H-15 and H-08 and does not add a distinct live exploit mechanism. |