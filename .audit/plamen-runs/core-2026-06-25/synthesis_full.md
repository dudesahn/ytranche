# Synthesis Full

This artifact merges the existing Agent 1 grouping and enabler work with the direct chain-composition review performed in this phase.

## Upstream Inputs Reused

- `hypotheses.md`: 17 grouped hypotheses plus 4 suggested compound paths.
- `finding_mapping.md`: canonicalized VS / INV / depth finding mapping into those 17 hypotheses.
- `enabler_results.md`: dangerous-state inventory `DS-1` through `DS-9` and four cross-state interaction candidates.
- `findings_inventory.md`: full finding details used to recover canonical titles, severities, and original verdicts.

## Chain-Matching Method

Because `chain_candidate_pairs.md` and `variable_finding_map.md` were missing, chain matching fell back to the bounded semantic-composition pass. The review prioritized pairs sharing:

- explicit tranche-order or `excessShareBps` state,
- shared reserve-versus-deliverability accounting,
- hook authority or keeper-helper interactions already called out by Agent 1.

Each candidate was checked against the actual source ordering in:

- `src/TrancheController.sol:188-252, 328-356, 413-585`
- `src/TrancheStrategy.sol:69-106`
- `src/Hook.sol:176-190, 298-302`
- `src/periphery/Keeper.sol:19-28`

## Confirmed Compositions

### CH-01: H-02 enables H-01

`H-02` and `H-01` compose through a shared-state lifecycle mismatch:

1. Governance can insert a tranche or alter `excessShareBps` without a mandatory settlement checkpoint.
2. `settle()` then writes already-earned profit into `pendingExcess` using that mutated map.
3. Deposits still mint from tranche `liveAssets()` until `report()` realizes that `pendingExcess`.
4. The rewritten recipient tranche can therefore capture stale-priced profit, especially in the empty-tranche / first-depositor edge case.

Result: a strong chain that turns H-02's retroactive allocation control into a directly monetizable stale-NAV capture path. Severity remains `High`, and H-02 becomes a high-priority verification target.

### CH-02: H-05 enables H-07

`H-05` and `H-07` compose through a branch-precondition plus terminal-effect pattern:

1. `backingAssets()` and `trancheCoverage()` count reserve value by nominal ERC4626 conversion.
2. `_drawReserveToMain()` may only redeem a partial amount and still requires a succeeding main-vault deposit.
3. Before a successful negative-PnL settlement updates tranche balances, `withdrawFromTranche()` allows redemptions based on current main-vault deliverability alone.
4. Junior or faster redeemers can therefore drain executable liquidity while the controller still appears reserve-backed on paper.

Result: a strong chain that turns H-05 from optimistic accounting into a concrete seniority-bypass amplifier. Severity remains `High`, and H-05 becomes a high-priority verification target.

## Rejected Overlaps

- `H-06 -> H-07`: operational amplifier only; no distinct missing precondition beyond ordinary settlement lag.
- `H-06 -> H-01`: helper rollback reverts before creating the stale `pendingExcess` state.
- `H-03 -> H-09`: stale hook authority can create different policy failures, but not the specific whole-vault `totalAssets()` headroom drift in H-09.
- `H-03 -> H-07`: stale hook authority does not create the controller-side withdrawal-order flaw.
- `H-15 -> H-05`: meaning drift exists, but it is descriptive duplication rather than a higher-impact second stage.

## Severity and Verification Outcome

- Severity upgrades in chain context: 2 (`H-02`, `H-05` move from medium standalone issues to high-priority chain enablers).
- Highest verification priority: `CH-01`, then `CH-02`.
- RAG / precedent validation: skipped because MCP providers were unavailable in this runtime and no live web fallback was permitted.
