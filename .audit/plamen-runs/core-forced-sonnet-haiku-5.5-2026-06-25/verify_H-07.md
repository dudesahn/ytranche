# Verification H-07

Finding ID: H-07
Title: Pending excess is excluded from tranche aggregate deposit caps until report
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
- Output: Structural integration trace. A local executable assertion would require a full tranche strategy/vault harness around report timing; the cited locations and IHR-1/CC-14 provide the necessary accounting trace.

### Trace
- `Hook.depositCap(address _tranche)` returns the minimum of the tranche's own deposit limit and the main-vault ingress limit (`src/Hook.sol:176-180`).
- `_vaultDepositLimit(address _target)` computes remaining aggregate headroom from `depositLimits[_target] - IVault(_target).totalAssets()` (`src/Hook.sol:298-302`).
- The controller exposes `pendingExcess(_tranche)` as settlement excess awaiting realization and explicitly states it is not part of live NAV (`src/TrancheController.sol:322-325`).
- `totalClaims()` treats a tranche's full claim as live assets plus `pendingExcess` (`src/TrancheController.sol:349-357`), so pending excess is economically owed even before report realizes it.
- IHR-1 gives a concrete scenario: with a tranche cap of 1,000, live assets of 900, and pending excess of 80 after settlement, `depositCap()` still sees 900 and allows 100 of apparent headroom. After report realizes the 80 pending excess, the tranche reaches 1,080, exceeding the configured cap by 80.

### Assessment
The code trace confirms the finding. The cap calculation uses `IVault(_tranche).totalAssets()` as the live value and misses pending excess until report, so settlement/report ordering can temporarily allow deposits that make the tranche exceed its intended aggregate cap once pending excess is realized.

**Preferred Tag**: [CODE-TRACE]
