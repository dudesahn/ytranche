# Critical and High Findings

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
