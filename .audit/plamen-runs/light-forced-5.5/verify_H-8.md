# H-8 Verification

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
- Output: Structural ERC4626/Yearn integration mismatch. The relevant behavior depends on Yearn loss semantics and the inherited standard withdraw overload, and the code trace establishes the mismatch.

### Verification Notes
The claimed harm is that `maxWithdraw()` can overstate what the standard `withdraw(assets, receiver, owner)` overload can successfully withdraw when the Yearn vault can only exit with loss.

The tranche withdraw cap uses `Hook.withdrawCap()`, which returns the minimum of tranche rate-limit availability and `CONTROLLER.vaultMaxWithdraw()` (`src/Hook.sol:183-190`). `vaultMaxWithdraw()` computes that controller capacity as `VAULT.convertToAssets(VAULT.maxRedeem(address(this)))` (`src/TrancheController.sol:333-336`). That is a redeem-capacity view, not a no-loss standard-withdraw guarantee.

The inherited Yearn strategy `withdraw(uint256 assets, address receiver, address owner)` overload delegates to `withdraw(assets, receiver, owner, 0)` (`lib/tokenized-strategy/src/TokenizedStrategy.sol:580-586`). The internal `_withdraw()` path calls `freeFunds(...)`, detects any shortfall as `loss`, and with `maxLoss = 0` requires `loss <= 0`, reverting with `"too much loss"` if assets cannot be fully delivered (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1128-1185`). In ytranche, `withdrawFromTranche()` may redeem fewer assets than requested from the main Yearn vault and transfer only what it received (`src/TrancheController.sol:428-436`), which is exactly the condition the inherited wrapper treats as loss.

The primary artifact `EX-1` matches this: a router or frontend can observe a positive `maxWithdraw()` from the cap path, then call the standard three-argument `withdraw()` and hit a loss-tolerance revert.

**Preferred Tag**: [CODE-TRACE]
