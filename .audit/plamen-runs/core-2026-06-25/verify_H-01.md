Title: Empty tranches can accumulate realized assets and hand them to the first depositor
Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

### Impact Premise
The claimed harm is that a zero-supply tranche can receive realized value before any holder exists, letting the first depositor withdraw both their own deposit and the pre-assigned tranche assets.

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
- Output: No standalone local harm harness exists inside this shard without creating non-phase artifacts. Verification is by source trace across tranche registration, settlement, realization, and Yearn's zero-supply conversion path.

### Verification Trace
`TrancheController._registerTrancheAt()` initializes every newly registered tranche with `baselineAssets = 0` and `pendingExcess = 0`, but does not require deposits or nonzero supply before the tranche joins the waterfall (`src/TrancheController.sol:188-203`).

During profit settlement, `settle()` iterates every registered tranche and credits `pendingExcess += share` whenever `excessShareBps` is nonzero; there is no branch that skips tranches with `totalSupply == 0` (`src/TrancheController.sol:497-515`).

When the tranche later reports, `realizeExcess()` moves that pending amount into `baselineAssets` (`src/TrancheController.sol:447-455`). `liveAssets()` then returns `_liveAssetsView(tranche)` for that now-positive baseline even though no shares exist yet (`src/TrancheController.sol:316-319`).

The inherited Yearn conversion logic returns `assets` whenever `totalSupply == 0`, explicitly forcing first-deposit PPS to `1:1` regardless of pre-existing assets (`FlatTokenizedStrategy._convertToShares`, `lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183`).

Concrete trace: assume an empty tranche with `excessShareBps = 6000` and a profitable settlement with `excess = 100`. `settle()` records `pendingExcess = 60`; `report()` realizes that 60 into `baselineAssets`; the first depositor then deposits 1 asset while `totalSupply == 0` and receives 1 share. After deposit, that single share represents 61 assets, so the depositor can redeem their 1 share for the 1 asset they supplied plus the 60 pre-existing realized assets.

### Conclusion
The code path supports the queued mechanism and the claimed free-capture harm. Because this verifier shard did not build an executable PoC artifact, the evidence remains `[CODE-TRACE]`, so the finding stays CONTESTED rather than mechanically confirmed.

**Preferred Tag**: [CODE-TRACE]
