Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority.

## Impact Premise
Off-chain systems that reconstruct tranche seniority from protocol logs alone can miss which incumbent tranches were shifted more junior when governance inserts a tranche mid-waterfall.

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
- Output: This row is structural. The insertion logic mutates existing ordering in storage but emits only a registration event for the newcomer.

## Primary Artifact Trace
The queued artifact body for `EV-1, CC-01` states the same observability gap: tranche insertion changes incumbent priority ordering, yet no event stream describes the shifted incumbents or the full post-insertion order.

## Code Trace
1. `_registerTrancheAt()` inserts the new tranche at `_index` by pushing the array tail and shifting every incumbent at or after `_index` one slot more junior at [src/TrancheController.sol:205](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:205) through [src/TrancheController.sol:211](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:211).
2. That mutation changes the stored waterfall order in `tranchesByPriority`, which the controller later uses for coverage reads and settlement distribution.
3. After those incumbent mutations, the function emits only `TrancheRegistered(_tranche, _index, ratePerSecondWad, _excessShareBps)` for the new tranche at [src/TrancheController.sol:213](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:213).
4. No event describes which existing tranche addresses moved, what their old indices were, or what the new complete priority ordering became.

## Assessment
The code trace supports the queued observability claim. Mid-list insertion rewires incumbent seniority in storage, but the event surface is insufficient for log-only reconstruction. With only structural evidence, the result remains `CONTESTED`.

**Preferred Tag**: [CODE-TRACE]
