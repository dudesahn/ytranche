# Verification H-06

Finding ID: H-06
Title: Partial excess-share configurations recycle unallocated profit into recipients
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
- Output: Structural accounting trace with concrete arithmetic from EDA-2/VS-003. No standalone local test was written because the shard scope permits code-trace verification for structural rows and restricts output writes to verifier artifacts.

### Trace
- Governance can configure a tranche's `excessShareBps` as long as the aggregate excluding that tranche plus the new value is `<= MAX_BPS`; the sum is not required to equal `MAX_BPS` (`src/TrancheController.sol:245-252`).
- In positive settlement, the controller computes `excess = uint256(pnl)` and adds only `(excess * tranche.excessShareBps) / MAX_BPS` to each tranche's `pendingExcess` (`src/TrancheController.sol:482-518`).
- The source comment states that any remainder stays in the main vault and surfaces again on the next settlement as profit (`src/TrancheController.sol:517-518`).
- `totalClaims()` includes `_liveAssetsView(tranche) + tranche.pendingExcess`, but it does not include an unallocated surplus liability for the remainder left in the main vault (`src/TrancheController.sol:352-357`).
- Concrete trace from EDA-2: with positive PnL of 100 and aggregate excess share of 5,000 bps, settlement 1 allocates 50 and leaves 50. Since the 50 remainder is not in claims, settlement 2 sees it as fresh positive PnL and allocates 25, then 12.5, and so on, converging toward full allocation to configured recipients.

### Assessment
The accounting trace confirms the finding. Partial excess-share configurations do not preserve an intended unallocated surplus; repeated keeper settlements recycle the untracked remainder into future positive PnL and gradually allocate it to the configured excess recipients.

**Preferred Tag**: [CODE-TRACE]
