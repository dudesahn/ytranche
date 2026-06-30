# Verification H-03

Finding ID: H-03
Title: Dust reserve-share transfers can repeatedly block reserve-vault migration
Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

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
- Output: Structural migration-ordering claim. A meaningful local harm assertion would need an ERC4626 reserve share holder, mempool or non-atomic governance sequencing, and repeated interleaving between `withdrawReserve()` and `setReserveVault()`. The verifier therefore used a bounded source trace over the cited locations and primary artifacts.

### Trace
- `setReserveVault()` validates the new reserve asset, then if an old reserve vault exists requires `reserveVault.balanceOf(address(this)) == 0` before updating `reserveVault` (`src/TrancheController.sol:220-227`).
- `withdrawReserve()` is a separate governance function that transfers reserve-vault shares out of the controller with `IERC20(address(reserveVault)).safeTransfer(_receiver, _shares)` (`src/TrancheController.sol:280-288`).
- The primary artifacts STR-3 and MIG-1 identify the same precondition gap: after governance sweeps the old shares but before the pointer update, any holder of the old ERC4626 share token can transfer dust shares back to the controller, making the zero-balance guard fail.
- The harm is operational delay of reserve migration/offboarding. It is real when governance executes sweep and pointer update as separate public transactions and an attacker can source old reserve shares, but it is avoided if governance batches the sweep and pointer update atomically.

### Assessment
The mechanism is present in the cited code, but the impact depends on non-atomic governance execution and attacker access to old reserve shares. Because this shard did not execute an interleaving harness and the primary inventory already marked the issue partial, the verified result is contested/preconditioned rather than mechanically confirmed.

**Preferred Tag**: [CODE-TRACE]
