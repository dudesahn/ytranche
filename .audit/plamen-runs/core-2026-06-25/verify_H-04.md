Title: Tranche-local Yearn management stays outside central Authorizer control
Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

### Impact Premise
The claimed harm is that a tranche's Yearn `management` can continue changing tranche-critical behavior even when protocol governance rotates through the central `Authorizer`, leaving a second admin plane outside central control.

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
- Output: This row depends on privilege topology rather than a single executable harm assertion. Verification is by source trace of tranche-local `onlyManagement` mutators that never consult `Authorizer`.

### Verification Trace
Yearn's strategy mutators for `setPendingManagement()`, `acceptManagement()`, `setKeeper()`, `setEmergencyAdmin()`, `setPerformanceFee()`, and `setPerformanceFeeRecipient()` are all gated by `onlyManagement` (`lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579`).

On the tranche side, `LockedTrancheStrategy` adds more `onlyManagement` authority over `setCooldownDuration()` and `setWithdrawalWindow()` (`src/LockedTrancheStrategy.sol:107-118`). These parameters directly affect user exit timing and availability.

Meanwhile, `TrancheStrategy` itself has no `Authorizer` override for these Yearn controls; it only exposes tranche functionality on top of the inherited Yearn strategy surface (`src/TrancheStrategy.sol:109-113` and surrounding inherited behavior).

Concrete trace: a tranche manager can accept Yearn management once, then later call `setKeeper`, `setEmergencyAdmin`, `setPerformanceFeeRecipient`, `setCooldownDuration`, or `setWithdrawalWindow` without touching `Authorizer` at all. If protocol governance rotates in `Authorizer`, the new governor still has no direct path through these `onlyManagement` checks unless it also controls the tranche's current Yearn management address.

### Conclusion
The cited contracts do leave tranche-critical Yearn management outside the protocol's central role registry, so authority can drift and remain live after central governance changes. Because verification here is structural source analysis rather than an executed PoC, the finding remains CONTESTED with `[CODE-TRACE]` evidence.

**Preferred Tag**: [CODE-TRACE]
