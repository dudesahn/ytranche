# Verification H-04

Finding ID: H-04
Title: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit
Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

### PoC Attempt
- PoC Required: NO
- PoC Class: structural
- Attempted: NO
- PoC Not Attempted Because: STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION
- Test File: N/A
- Command: N/A

### Execution Result
- Compiled: NO (attempts: 0)
- Result: NOT_EXECUTED
- Output: Structural Yearn-hook/accounting trace. A local executable harm assertion would need a faithful Yearn V3 vault hook environment and external direct-deposit call path; the verifier used the cited hook and controller code plus TF-1/CC-15.

### Trace
- `available_deposit_limit(address _receiver)` blocks closed/unallowed deposits only when `_receiver != address(CONTROLLER)`; any deposit with receiver equal to the controller bypasses that gate (`src/Hook.sol:196-208`).
- The reserve-specific exemption in `post_deposit()` requires `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and `reserveDepositInProgress()`. A third-party main-vault deposit to the controller does not meet that exemption, so it consumes the main-vault deposit bucket but is still allowed by the receiver check (`src/Hook.sol:227-244`).
- Controller NAV is balance-based: `vaultAssets()` reads `VAULT.convertToAssets(VAULT.balanceOf(address(this)))` (`src/TrancheController.sol:328-330`). There is no separate principal ledger that excludes unsolicited main-vault shares.
- During `settle()`, positive `vaultAssets() - totalClaim` is treated as profit, can clear frozen flags, and is allocated to `pendingExcess` by `excessShareBps` (`src/TrancheController.sol:482-518`).
- TF-1 and CC-15 both describe the same flow: a third party can donate through `VAULT.deposit(assets, controller)`, bypass direct-deposit gating for controller receiver, and cause donated shares to enter settlement accounting as profit.

### Assessment
The code trace confirms the structural issue. This is not direct theft because the actor contributes value, but it can consume the shared main-vault deposit bucket, inject untracked profit, and trigger settlement side effects without a tranche-routed deposit.

**Preferred Tag**: [CODE-TRACE]
