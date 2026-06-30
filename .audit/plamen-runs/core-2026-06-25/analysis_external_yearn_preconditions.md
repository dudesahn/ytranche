# Breadth Agent B8 - external_yearn_preconditions

## Finding [EX-1]: Reserve-backed loss settlement fails closed once the Yearn main vault is paused or shut down

**Verdict**: CONFIRMED
**Step Execution**: ✓1,2,3,5 | ✗4(no custom harness needed) | ✗6,7(N/A)
**Rules Applied**: [R4:✓, R5:✓, R6:✓, R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✗(no flash-loan-accessible state), R16:✗(no oracle dependency)]
**Preferred Tag** (verifier-friendly): [CODE-TRACE]
**Severity**: Medium
**Location**: src/TrancheController.sol:525
**Description**: The controller assumes that, during loss settlement, reserve assets can always be redeemed and re-deposited into the Yearn main vault. On the loss path, `settle()` calls `_drawReserveToMain()`, which redeems reserve shares and immediately calls `VAULT.deposit(received, address(this))` (`src/TrancheController.sol:525-529`, `574-585`). If the main vault has been emergency-paused or management-shut down, that deposit path is unavailable. Yearn shutdown explicitly zeroes the vault deposit limit and removes the deposit hook (`lib/yearn-vaults-v3/contracts/VaultV3.vy:1808-1825`), so reserve-backed settlement reverts exactly when the system is already in stress.
**Impact**: Any negative-PnL period with nonzero reserve becomes un-settleable after `EmergencyAdmin.pauseVault()` or `shutdownVault()`. That leaves tranche freeze/unfreeze state, pending excess, and loss socialization stale. More importantly, the intended waterfall degrades into direct Yearn redeem-loss pass-through on individual exits, because reserve support can no longer be applied through `settle()`.
**Evidence**:

```solidity
uint256 fromReserve = _min(loss, reserveAssets());
if (fromReserve > 0) {
    uint256 drawn = _drawReserveToMain(fromReserve);
    loss -= _min(loss, drawn);
}
```

```solidity
reserveVault.redeem(sharesToRedeem, address(this), address(this));
received = ASSET.balanceOf(address(this)) - balanceBefore;
if (received > 0) {
    reserveDepositInProgress = true;
    VAULT.deposit(received, address(this));
    reserveDepositInProgress = false;
}
```

```vyper
def shutdown_vault():
    self.shutdown = True
    if self.deposit_hook != empty(address):
        self.deposit_hook = empty(address)
    self.deposit_limit = 0
```

**Semantic Invariant** (OPTIONAL): Reserve-first loss absorption should remain executable across emergency lifecycle transitions of the upstream Yearn vault.
**Branch Preconditions** (OPTIONAL): Main vault paused or shut down; reserve funded; `settle()` observes `pnl < 0`.
**Terminal Mechanism** (OPTIONAL): `_drawReserveToMain()` hard-requires a fresh Yearn `deposit()` during settlement.

### Postcondition Analysis (if CONFIRMED or PARTIAL)
**Postconditions Created**: Loss accounting can no longer progress through the designed reserve-first waterfall while the vault remains halted.
**Postcondition Types**: [STATE, EXTERNAL, TIMING]
**Who Benefits**: No direct attacker capture; this is primarily an operational integrity failure that harms tranche holders during emergency handling.

## Finding [EX-2]: Reserve safety depends on an undocumented redeemability precondition that the controller does not enforce

**Verdict**: CONFIRMED
**Step Execution**: ✓1,2,3,5 | ✗4(no custom harness needed) | ✗6,7(N/A)
**Rules Applied**: [R4:✓, R5:✓, R6:✓, R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✗(no flash-loan-accessible state), R16:✗(no oracle dependency)]
**Preferred Tag** (verifier-friendly): [CODE-TRACE]
**Severity**: Medium
**Location**: src/TrancheController.sol:219
**Description**: `setReserveVault()` validates only same-asset compatibility and that the prior reserve was swept (`src/TrancheController.sol:219-227`). The rest of the system, however, treats the reserve as synchronously redeemable at the assets reported by `convertToAssets(balanceOf)`. `reserveAssets()` values the reserve optimistically from `convertToAssets` (`339-342`), and the loss path computes `fromReserve = min(loss, reserveAssets())` before attempting a live redeem through `previewWithdraw`/`maxRedeem`/`redeem` (`525-529`, `575-579`). If the reserve vault is paused, rate-limited, partially liquid, or otherwise not standard ERC4626-on-demand, settlement either reverts or draws materially less than the accounting expected.
**Impact**: The protocol can look fully backed in `backingAssets()`/`trancheCoverage()` while the reserve is not actually liquid enough to absorb losses. In the mild case, losses spill into junior/senior tranches earlier than the controller's own valuation suggests. In the hard-fail case, `settle()` reverts and all loss recognition stalls. This is a genuine integration hazard because the code does not enforce the synchronous-redeem assumption stated only in comments and the `IReserveVault` interface docstring.
**Evidence**:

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

```solidity
function reserveAssets() public view returns (uint256) {
    if (address(reserveVault) == address(0)) return 0;
    return reserveVault.convertToAssets(reserveVault.balanceOf(address(this)));
}
```

```solidity
uint256 sharesToRedeem = _min(reserveVault.maxRedeem(address(this)), reserveVault.previewWithdraw(_amount));
reserveVault.redeem(sharesToRedeem, address(this), address(this));
```

**Semantic Invariant** (OPTIONAL): Reported reserve backing should be realizable on the same terms used during settlement.
**Branch Preconditions** (OPTIONAL): Governance installs any same-asset ERC4626 reserve that can report value but cannot redeem it synchronously and fully.
**Terminal Mechanism** (OPTIONAL): The controller trusts `convertToAssets` for valuation but enforces no equivalent liveness constraint on `redeem`.

### Postcondition Analysis (if CONFIRMED or PARTIAL)
**Postconditions Created**: Backing metrics can overstate usable reserve support, and settlement behavior becomes dependent on reserve runtime liquidity rather than controller state.
**Postcondition Types**: [STATE, EXTERNAL, BALANCE]
**Who Benefits**: No direct attacker capture required; the failure mode is borne by tranche holders and operators relying on reserve coverage.

## Finding [EX-3]: Open Yearn direct deposits can exhaust the shared tranche ingress limit without changing controller exposure

**Verdict**: CONFIRMED
**Step Execution**: ✓1,2,3,5 | ✗4(no custom harness needed) | ✗6,7(N/A)
**Rules Applied**: [R4:✓, R5:✓, R6:✓, R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✗(no flash-loan-accessible state), R16:✗(no oracle dependency)]
**Preferred Tag** (verifier-friendly): [CODE-TRACE]
**Severity**: Low
**Location**: src/Hook.sol:176
**Description**: Tranche deposit capacity is bounded by `_vaultDepositLimit(address(VAULT))` (`src/Hook.sol:176-180`), and `_vaultDepositLimit` measures aggregate headroom using `IVault(_target).totalAssets()` (`298-302`). That means the shared main-vault deposit ceiling is keyed to total Yearn vault assets, not to the controller-owned position. The test setup explicitly opens the main vault for direct deposits (`src/test/utils/Setup.sol:150-153`), and direct self-receiver deposits do not change controller NAV (`src/test/Tranche.t.sol:112-123`). As a result, third-party Yearn deposits can fill the main-vault asset ceiling and drive tranche `depositCap()` to zero even though no additional controller risk was taken.
**Impact**: If operators rely on `depositLimit[address(VAULT)]` as the tranche system's ingress control while leaving the main vault open or allow-listed, unrelated Yearn users can deny new tranche deposits. This is a fail-closed integration hazard: capacity disappears because of external vault usage, not because of tranche-level state. The effect is operational rather than loss-causing, but it directly couples local availability to Yearn lifecycle/configuration.
**Evidence**:

```solidity
function depositCap(address _tranche) external view returns (uint256) {
    return _min(_vaultDepositLimit(_tranche), _vaultDepositLimit(address(VAULT)));
}
```

```solidity
function _vaultDepositLimit(address _target) internal view returns (uint256) {
    return _min(
        _rateLimitAvailable(depositRateLimit[_target]),
        _depositLimitAvailable(depositLimits[_target], IVault(_target).totalAssets())
    );
}
```

```solidity
// Open the main vault for direct deposits
vm.prank(management);
hook.setOpen(true);
```

```solidity
uint256 shares = mainVault.deposit(10e18, alice);
assertEq(controller.vaultAssets(), 0, "controller NAV untouched by self-receiver deposit");
```

**Semantic Invariant** (OPTIONAL): Shared tranche ingress controls should track controller exposure, not unrelated third-party Yearn vault balances.
**Branch Preconditions** (OPTIONAL): Main vault open or allow-listed for direct deposits; a finite `depositLimit[address(VAULT)]` is configured.
**Terminal Mechanism** (OPTIONAL): `_depositLimitAvailable` reads full Yearn `totalAssets()` rather than controller-owned assets or controller-issued shares.

### Postcondition Analysis (if CONFIRMED or PARTIAL)
**Postconditions Created**: External Yearn deposit activity can zero tranche ingress headroom while leaving controller accounting unchanged.
**Postcondition Types**: [STATE, EXTERNAL]
**Who Benefits**: Any third-party Yearn depositor can trigger the capacity loss if the main vault remains open and the aggregate vault limit is finite.

## Notes

- The vendored withdraw-limit mirror in [src/libraries/VaultV3WithdrawLimit.sol] currently matches the pinned `VaultV3.vy` `_max_withdraw` loss and queue logic line-for-line in the local dependency (`lib/yearn-vaults-v3/contracts/VaultV3.vy:560-650`). I did not find a local mismatch in the current revision.
- Yearn withdraw hook ordering is also aligned with the local assumptions: `available_withdraw_limit` is checked before the redeem path executes, and `post_withdraw` is called after transfer in the vendored vault (`VaultV3.vy:587-595`, `928-929`). The main hazards in this scope come from lifecycle and liquidity-state changes, not from an immediate hook-order desync.
