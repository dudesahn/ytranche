# Medium Findings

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
