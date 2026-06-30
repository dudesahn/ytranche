# H-9 Verification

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
- Output: Structural event/accounting ambiguity. A local test could assert the emitted raw value, but the harm is off-chain interpretation ambiguity between reserve shares and underlying assets.

### Verification Notes
The claimed harm is that `ReserveSwept.amount` is ambiguous because it emits reserve ERC4626 shares while nearby reserve accounting is in underlying assets.

The event is declared as `ReserveSwept(address indexed receiver, uint256 amount)` (`src/TrancheController.sol:51`). `withdrawReserve(uint256 _shares, address _receiver)` explicitly transfers reserve-vault shares with `IERC20(address(reserveVault)).safeTransfer(_receiver, _shares)` and then emits `ReserveSwept(_receiver, _shares)` (`src/TrancheController.sol:280-288`). The event field name does not distinguish shares from assets.

Elsewhere, the controller's reserve view is asset-denominated: `reserveAssets()` returns `reserveVault.convertToAssets(reserveVault.balanceOf(address(this)))` (`src/TrancheController.sol:338-342`), and `backingAssets()` adds that asset-valued reserve to main-vault NAV (`src/TrancheController.sol:344-345`). If the reserve ERC4626 share price differs from 1:1, an event consumer treating `ReserveSwept.amount` as underlying assets will mis-state the reserve movement.

The primary artifact `RE-1` matches this code trace. This is observational rather than a direct custody bug, but reserve migrations and solvency monitoring depend on correct units.

**Preferred Tag**: [CODE-TRACE]
