# Chain Agent 2 Synthesis

## Inputs and Resumption

Expected outputs were present as zero-byte stubs, so no prior completed chain-agent work was reused. Read-only inputs consumed: `hypotheses.md`, `finding_mapping.md`, `enabler_results.md`, and `findings_inventory.md`. Optional `chain_candidate_pairs.md` and `variable_finding_map.md` were missing, so analysis used the fallback bounded algorithm with finding-detail/source matching.

Relevant source checks were limited to the candidate compositions:
- `src/periphery/Keeper.sol:19-28` calls controller `settle()` then each tranche `report()`.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406` gates `report()` with `onlyKeepers`.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855` lets strategy-local management update `keeper`.
- `src/TrancheController.sol:447-457` realizes `pendingExcess` only when a tranche reports.
- `src/TrancheController.sol:482-563` computes PnL, records profit as `pendingExcess`, and clears frozen status without an unfreeze event.
- `src/TrancheStrategy.sol:97-106` reports tranche assets through controller live assets and realizes excess only inside `_harvestAndReport()`.
- `src/Hook.sol:196-208` allows main-vault deposits with receiver equal to the controller.
- `src/TrancheController.sol:328-357` treats controller vault shares as NAV and includes `pendingExcess` in total claims but not tranche live NAV.

## Enabler and Grouping Carry-Forward

Agent 1 grouped the audit into thirteen hypotheses. No new enabler finding was required; all dangerous states mapped to existing inventory items. The highest-signal cross-state interactions from Agent 1 were:
- S-2 enables S-6 persistence: keeper drift can block batch reporting and prolong the pending-excess gap.
- S-12 feeds S-5/S-6: receiver-controller deposits can create/increase controller vault shares that later become stale profit.
- S-5 followed by S-6: pre-settlement profit becomes post-settlement `pendingExcess` until report.
- S-7 and S-8 share Yearn loss conditions but may not compose because one can constrain execution of the other.
- Authority and observability clusters share themes but mostly lack ordered postcondition/precondition matches.

## Chain Results

### CH-1: Keeper drift enables pending-excess persistence

This is the strongest composition. INV-002 supplies an access/timing enabler for INV-007: a tranche manager can rotate local Yearn keeper authority so the expected batch helper cannot complete every tranche report. Since `settleAndReport()` is the canonical atomic maintenance path and `report()` is locally keeper-gated, an operator fallback to standalone `settle()` plus incomplete reports leaves profit assigned as `pendingExcess` while tranche `totalAssets()` and hook cap metering still read stale live assets. Chain severity is High under the Medium + Medium matrix.

### CH-2: Pre-settlement profit rolls into post-settle stale accounting

INV-008 and INV-007 are adjacent lifecycle windows over the same profit. Before settlement, controller vault assets can exceed tranche claims while tranche share pricing remains stale. After settlement, the positive PnL is written into each tranche's `pendingExcess`; it still does not enter tranche baseline or reportable assets until `report()` calls `realizeExcess()`. This forms a two-stage stale-pricing and cap-metering sequence. Chain severity is High under the Medium + Medium matrix, subject to value quantification in verification.

### CH-3: Direct main-vault deposits feed the stale-profit states

INV-011 is a moderate enabler for INV-008/INV-007. The Hook permits direct deposits to the main vault when `_receiver == CONTROLLER`, even when the direct deposit gate would block other receivers. Those shares are later valued through `vaultAssets()` and can become the apparent profit input for stale pre-settlement and pending-excess windows. The chain remains Medium because the enabler is donation-funded and profitability depends on tranche distribution and follow-on timing.

## Rejections

The Yearn loss pair INV-004 + INV-006 was rejected as a chain. They share the same loss environment, but `maxWithdraw()` overstatement/zero-loss withdraw reverts do not create the stale-loss precondition; they can instead limit whether a stale withdrawal succeeds.

The authority cluster INV-001 + INV-002 + INV-010 was explored and mostly rejected for composition. These findings share migration/role-drift semantics, but they write separate authority domains and do not create a stronger ordered exploit except where INV-002 specifically feeds INV-007.

The observability cluster INV-009 + INV-012 was rejected. Reserve unit ambiguity and silent auto-unfreeze both impair event-only monitoring, but neither creates the other's state transition or harmful on-chain calculation.

The cooldown pair INV-005 + DEPTH-EDGE-1 was rejected. Extreme share truncation and missing cooldown-consumption events touch the same storage field, but the ordered sequence does not raise impact beyond standalone event replay or edge-case bounds.

## RAG Validation

MCP/unified-vuln-db calls were unavailable in this runtime and network/WebSearch was explicitly unavailable. Per policy, no retry was attempted. Historical precedent did not influence severity.

## Verification Queue

1. CH-1: reproduce a local keeper-rotation scenario, then show whether all practical maintenance fallbacks can leave settlement applied while report is incomplete.
2. CH-2: model deposits before settlement and after settlement-before-report to quantify combined dilution and cap over-admission.
3. CH-3: quantify whether receiver-controller direct deposits can be profitable after considering the attacker's funded donation and tranche share distribution.

## Phase Output Summary

Chains identified: 3. Chain severity upgrades: 2, CH-1 and CH-2 from Medium/Medium compositions to High. Deferred pairs remaining: 2, both future-deployment lifecycle variants involving INV-003. No downstream verification or report artifact was modified.
