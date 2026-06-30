# Chain Hypotheses

## Summary Table

| Chain ID | Finding A | Missing Precondition | Finding B | Postcondition Match | Chain Severity |
|---|---|---|---|---|---|
| CH-01 | H-01 / VS-001: stale pending-excess pricing and zero-supply capture | A profitable tranche must receive newly assigned value under a map that can be manipulated before realization, then remain mispriced until report | H-02 / VS-002: unsettled profit can be reassigned by tranche insertion or `excessShareBps` edits before settlement | `registerTrancheAt()` / `setTrancheExcessShareBps()` rewrite the state that `settle()` later materializes as `pendingExcess`, and tranche deposits still price from `liveAssets()` until `report()` realizes that value | High |
| CH-02 | H-07 / INV-005: junior exits can outrun waterfall coverage before settlement | Users need controller surfaces to overstate backing relative to what can actually be delivered during the unsettled window | H-05 / VS-004: reserve value is counted before redeemability and redeposit liveness are proven | `backingAssets()` and `trancheCoverage()` include reserve NAV that `_drawReserveToMain()` may fail to turn into main-vault liquidity, while `withdrawFromTranche()` only pays from deliverable vault assets | High |

## Detailed Chain Hypotheses

### Chain Hypothesis CH-01
### Blocked Finding (A)
- ID: H-01
- Canonical finding: VS-001
- Title: Settlement writes economically committed tranche value into `pendingExcess` before tranche share-pricing reads that value, so post-settle entrants can buy stale or zero-supply NAV.
- Original Verdict: CONFIRMED
- Missing Precondition: The tranche allocation map must be mutable before settlement so the attacker-controlled or newly inserted tranche becomes the recipient of the soon-to-be-realized value.
- Type: STATE

### Enabler Finding (B)
- ID: H-02
- Canonical finding: VS-002
- Title: Unsettled main-vault PnL is allocated by the tranche ordering and `excessShareBps` that exist at settlement time rather than when the PnL was earned.
- Original Verdict: CONFIRMED
- Postcondition Created: Governance can insert or retune a tranche immediately before `settle()`, causing already-earned profit to be written into a different tranche's `pendingExcess`.
- Type: STATE

### Chain Match
- Match Strength: STRONG
- Match Reasoning: `src/TrancheController.sol:188-213` and `244-252` let governance change tranche order and excess share without a settlement checkpoint. `settle()` at `447-518` then writes profit into `pendingExcess` using that new map. The tranche still prices deposits from `liveAssets()` / `totalAssets()` until `TrancheStrategy._harvestAndReport()` calls `realizeExcess()` (`src/TrancheStrategy.sol:97-106`), so the rewritten recipient tranche can be both the profit sink and the stale-priced entry point.

### Combined Attack Sequence
1. Governance or a compromised governance workflow inserts a new tranche or increases an empty tranche's `excessShareBps` shortly before settlement while prior profit remains unsettled.
2. `settle()` assigns that historic profit to the rewritten tranche as `pendingExcess`, but no tranche `report()` has yet realized it into baseline assets.
3. The attacker becomes the first or a cheap post-settlement depositor into that tranche while pricing still ignores the assigned `pendingExcess`.
4. A subsequent `report()` realizes the excess, handing the attacker value that economically belonged to the pre-change cohort.

### Severity Reassessment
- Original A: High
- Original B: Medium
- Chain Severity: High
- Rationale: H-02 graduates from a fairness/configuration issue into an immediately monetizable value-capture path once paired with H-01's stale pricing window. The combined impact is not lower than H-01 and materially increases exploit control.

### Chain Hypothesis CH-02
### Blocked Finding (A)
- ID: H-07
- Canonical finding: INV-005
- Title: Pre-settlement withdrawals are bounded by main-vault deliverability instead of waterfall coverage priority, letting fast exits outrun seniority during unsettled loss windows.
- Original Verdict: CONFIRMED
- Missing Precondition: Observers and operators need to believe reserve-backed solvency still exists even though the reserve cannot actually support current exits or settlement.
- Type: BALANCE / EXTERNAL

### Enabler Finding (B)
- ID: H-05
- Canonical finding: VS-004
- Title: Reserve support is counted as backing before reserve redeemability and main-vault redeposit liveness are proven at settlement time.
- Original Verdict: CONFIRMED
- Postcondition Created: The controller reports coverage that includes reserve NAV even when `_drawReserveToMain()` cannot synchronously turn it into main-vault assets.
- Type: EXTERNAL / BALANCE

### Chain Match
- Match Strength: STRONG
- Match Reasoning: `backingAssets()` / `trancheCoverage()` (`src/TrancheController.sol:328-356`) include `reserveAssets()` by nominal ERC4626 conversion, but `_drawReserveToMain()` (`523-585`) can redeem only what `maxRedeem` allows and can still fail on the required main-vault redeposit. Meanwhile `withdrawFromTranche()` (`413-436`) ignores reserve coverage and pays only from current main-vault liquidity. That is a direct branch+effect composition: optimistic reserve state makes the under-covered withdrawal branch plausible and then H-07 turns it into terminal loss allocation drift.

### Combined Attack Sequence
1. A reserve vault remains configured and continues to report positive nominal NAV, but its redemption or the follow-on main-vault deposit path is throttled, partial, paused, or otherwise non-executable.
2. `backingAssets()` and `trancheCoverage()` continue to show senior protection that includes this nominal reserve value.
3. Before a successful negative-PnL `settle()` can draw the reserve and debit junior tranches, faster junior holders redeem against the still-available main-vault liquidity through `withdrawFromTranche()`.
4. Seniors are left with the remaining impaired position after the executable liquidity has been drained ahead of the intended waterfall.

### Severity Reassessment
- Original A: High
- Original B: Medium
- Chain Severity: High
- Rationale: H-05 becomes a concrete loss amplifier instead of a coverage-view mismatch once paired with H-07. The composition increases confidence that the reserve accounting defect can convert directly into senior impairment, but the record still supports `High` rather than `Critical`.

## Findings Status Update

| Finding / Hypothesis | Original Severity | Chain Outcome | Updated Status |
|---|---|---|---|
| H-02 / VS-002 | Medium | Enabler for CH-01 | Upgrade to High-priority verification because it can drive direct stale-NAV capture through H-01 |
| H-05 / VS-004 | Medium | Enabler for CH-02 | Upgrade to High-priority verification because it can drive seniority-bypass exits through H-07 |
| H-01 / VS-001 | High | Target in CH-01 | Remains High; chain increases exploit controllability, not base severity tier |
| H-07 / INV-005 | High | Target in CH-02 | Remains High; chain increases confidence that the exit race occurs under overstated reserve backing |

## Verification Priority Order

1. CH-01: Reproduce tranche insertion / excess-share rewrite before `settle()`, then deposit before `report()` to measure captured `pendingExcess`.
2. CH-02: Simulate an illiquid or paused reserve where `backingAssets()` stays positive, then show junior redemptions draining deliverable main-vault liquidity before a successful loss settlement.

## Validation Note

- RAG validation skipped in this runtime: MCP providers were unavailable and no live web fallback was permitted. Chain severities above are therefore based on local postcondition/precondition matching and direct source review only.
