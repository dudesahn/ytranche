# Semantic Dedup Decisions

## Summary
- Live pairs evaluated: 21
- Merges: 2
- Groups: 1
- Kept separate: 18
- Deferred pairs: not counted (full traceability packet not consulted in this bounded pass)

## Decisions

### MERGE: INV-009 absorbs INV-21
- Signal: location overlap (L188-213 vs L181-213) + title overlap 0.78
- Root cause match: both findings describe governance changing tranche ordering and excess-share configuration before the next settlement, which lets already-earned but unsettled profit be reassigned under the new map.
- Same fix: both are addressed by checkpointing or settling accrued profit before tranche insertion / excessShareBps changes, or otherwise snapshotting the prior allocation map before those mutations take effect.
- Survivor updates: expand INV-009 location coverage from `src/TrancheController.sol:497-518` to `src/TrancheController.sol:482-518` to retain the broader settlement-site reference carried by INV-21.

### MERGE: INV-004 absorbs INV-20
- Signal: title overlap 0.67
- Root cause match: both findings describe the settle() to report() window where pendingExcess is already economically assigned but excluded from ERC4626 pricing inputs, allowing new deposits to buy into pre-earned profit at a stale NAV.
- Same fix: both are addressed by making settlement and realization atomic for tranche pricing purposes, or by including pendingExcess in the mint / deposit-cap accounting until report() realizes it.
- Survivor updates: add `src/TrancheController.sol:322-356` to INV-004 so the survivor retains the broader tranche-coverage and backing-view sites referenced by INV-20.

### GROUP: INV-012 represents INV-22
- Pattern: both findings center on reserve-backed solvency being valued with nominal ERC4626 accounting rather than executable settlement deliverability.
- Why not merge fully: INV-22 is a broader synthesis that spans both reserve-vault redeemability assumptions and main-vault settlement-path executability, while INV-012 remains the tighter canonical root-cause finding; INV-22 should inherit downstream handling instead of replacing the narrower survivor.

### KEEP SEPARATE: INV-001 vs INV-013
- Reason: same loss-path location, but INV-001 is an observability gap about missing reserve-draw telemetry while INV-013 is an integration failure where reserve-backed settlement reverts if the Yearn vault no longer accepts deposits.

### KEEP SEPARATE: INV-004 vs INV-011
- Reason: both sit around settle(), but INV-004 is a stale-NAV dilution issue and INV-011 is a missing tranche-granular event surface; the fixes and vulnerability classes differ.

### KEEP SEPARATE: INV-015 vs INV-017
- Reason: both touch cooldown accounting, but INV-015 is a stale-state transfer lock after expiry and INV-017 is only a nominal-value / deliverability surface mismatch.

### KEEP SEPARATE: INV-005 vs INV-20
- Reason: INV-005 is a redemption-order / waterfall bypass issue, while INV-20 is a deposit-pricing stale-NAV issue; overlapping controller accounting context does not make them duplicates.

### KEEP SEPARATE: INV-014 vs INV-21
- Reason: INV-014 is a log-only reconstruction blind spot for shifted tranche priority, while INV-21 is an economic profit-redirection issue caused by mutable allocation parameters.

### KEEP SEPARATE: INV-009 vs INV-014
- Reason: INV-009 concerns retroactive economic reassignment of profit; INV-014 concerns missing event coverage for changed ordering. Same mutation, different harm and fix.

### KEEP SEPARATE: INV-002 vs INV-009
- Reason: INV-002 is a zero-supply first-depositor capture bug, not a retroactive allocation-map mutation issue.

### KEEP SEPARATE: INV-002 vs INV-012
- Reason: INV-002 concerns empty-tranche ERC4626 minting semantics; INV-012 concerns reserve-vault executability assumptions.

### KEEP SEPARATE: INV-002 vs INV-014
- Reason: INV-002 is direct value capture in an empty tranche; INV-014 is observability-only around waterfall reordering.

### KEEP SEPARATE: INV-002 vs INV-21
- Reason: INV-002 is a zero-state ownership bug, while INV-21 is a synthetic restatement of mutable unsettled-profit allocation.

### KEEP SEPARATE: INV-005 vs INV-007
- Reason: INV-005 is a real exit-priority bypass during unsettled losses; INV-007 is a solvency / telemetry surface mismatch about nominal Yearn NAV versus executable liquidity.

### KEEP SEPARATE: INV-007 vs INV-20
- Reason: INV-007 is an informational liquidity-view mismatch, while INV-20 is a concrete stale-pricing deposit capture bug.

### KEEP SEPARATE: INV-009 vs INV-012
- Reason: mutable excess-share / tranche-ordering profit redirection is distinct from reserve-vault deliverability assumptions.

### KEEP SEPARATE: INV-009 vs INV-22
- Reason: INV-009 is about allocation-map mutability before settlement; INV-22 is about reserve-backed deliverability valuation.

### KEEP SEPARATE: INV-012 vs INV-014
- Reason: INV-012 is a reserve executability accounting issue; INV-014 is a missing-event ordering reconstruction issue.

### KEEP SEPARATE: INV-012 vs INV-21
- Reason: reserve deliverability and retroactive profit redirection are unrelated root causes with different remediations.

### KEEP SEPARATE: INV-014 vs INV-22
- Reason: INV-014 concerns waterfall-priority observability, while INV-22 concerns executable reserve support during settlement.

### KEEP SEPARATE: INV-21 vs INV-22
- Reason: even though INV-21 is absorbed elsewhere, its original semantics still differ from INV-22; one is mutable profit allocation, the other reserve deliverability.

## Dedup Status Table
| Finding ID | Status | Notes |
|------------|--------|-------|
| INV-001 | PASS | unchanged |
| INV-002 | PASS | unchanged |
| INV-003 | PASS | unchanged |
| INV-004 | PASS | survivor; location expanded to include `src/TrancheController.sol:322-356` |
| INV-005 | PASS | unchanged |
| INV-006 | PASS | unchanged |
| INV-007 | PASS | unchanged |
| INV-008 | PASS | unchanged |
| INV-009 | PASS | survivor; location expanded to include `src/TrancheController.sol:482-518` |
| INV-010 | PASS | unchanged |
| INV-011 | PASS | unchanged |
| INV-012 | GROUP representative | INV-22 inherits verification / reporting from INV-012 |
| INV-013 | PASS | unchanged |
| INV-014 | PASS | unchanged |
| INV-015 | PASS | unchanged |
| INV-016 | PASS | unchanged |
| INV-017 | PASS | unchanged |
| INV-018 | PASS | unchanged |
| INV-19 | PASS | unchanged |
| INV-20 | MERGED into INV-004 | same stale-NAV pendingExcess deposit-capture bug |
| INV-21 | MERGED into INV-009 | same mutable unsettled-profit allocation bug |
| INV-22 | GROUP member | inherits verification from INV-012 |
| INV-23 | PASS | unchanged |
