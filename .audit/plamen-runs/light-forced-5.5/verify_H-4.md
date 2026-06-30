# H-4 Verification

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
- Output: Structural authority-boundary issue. The harm is loss of shared emergency response authority after strategy-local management rewires the downstream Yearn emergency admin.

### Verification Notes
The claimed harm is that strategy-local management can sever shared emergency control over one tranche after deployment.

The factory only installs the shared emergency admin during `_configureStrategy()` by calling `_strategy.setEmergencyAdmin(EMERGENCY_ADMIN)` alongside initial keeper and pending-management setup (`src/TrancheFactory.sol:97-101`). Once the nominated pending manager accepts management, `acceptManagement()` installs that address as strategy-local management (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843`).

That local management can later call `setEmergencyAdmin(address)` because the setter is `external onlyManagement` and directly writes `_strategyStorage().emergencyAdmin` (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869`). The shared `EmergencyAdmin` contract assumes its calls will be accepted by downstream targets: `pauseVault()`, `emergencyWithdraw()`, and related functions forward to the target after only checking shared `Authorizer` roles (`src/periphery/EmergencyAdmin.sol:34-58`). If a tranche no longer recognizes this shared contract as its Yearn-local emergency admin, those forwarded emergency actions fail at the strategy boundary.

The primary artifact `AC-1` matches this sequence. The issue does not directly move funds, but it creates a real incident-response gap for any tranche whose local manager rotates emergency authority away from the shared admin.

**Preferred Tag**: [CODE-TRACE]
