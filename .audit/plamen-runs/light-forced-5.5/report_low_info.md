# Low and Informational Findings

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
