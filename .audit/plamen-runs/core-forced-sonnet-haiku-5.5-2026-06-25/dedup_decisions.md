# Semantic Dedup Decisions

## Summary
- Live pairs evaluated: 14
- Merges: 4
- Groups: 0
- Kept separate: 10
- Deferred pairs: 0 (from full traceability, not evaluated here)

## Decisions

### KEEP SEPARATE: INV-17 vs INV-18
- Reason: source-ID containment is lineage only; settlement event omissions and EmergencyAdmin forwarded-action observability have different locations, root causes, and concrete fixes.

### KEEP SEPARATE: INV-16 vs INV-18
- Reason: source-ID containment is lineage only; factory future-deployment setter events and EmergencyAdmin forwarding events are distinct privileged surfaces.

### MERGE: INV-006 absorbs INV-20
- Signal: location overlap (L245-252 vs L245-245) + title overlap 0.75.
- Root cause match: both describe aggregate excess-share configurations below 100% leaving surplus outside claims so later settlements reclassify it as fresh profit.
- Same fix: both require accounting or configuration changes so unallocated surplus is either tracked as a liability/surplus or cannot be repeatedly reallocated.
- Survivor updates: source IDs include VS-003; existing location range already covers the absorbed location.

### MERGE: INV-013 absorbs INV-17
- Signal: location overlap (L497-515 vs L497-497).
- Root cause match: both identify the profitable settle() branch mutating tranche state without complete per-tranche events.
- Same fix: emit complete settlement-side tranche events for automatic unfreeze and pending-excess allocation.
- Survivor updates: source IDs include EVT-2 and the description/impact include the absorbed pending-excess event gap.

### MERGE: INV-011 absorbs INV-16
- Signal: location overlap (L89-95 vs L89-89).
- Root cause match: both describe TrancheFactory.setAddresses() rotating future deployment authorities/configuration without an event.
- Same fix: emit an event from setAddresses() covering the updated future deployment parameters.
- Survivor updates: source IDs include EVT-1; existing location range already covers the absorbed location.

### KEEP SEPARATE: INV-013 vs INV-19
- Reason: event observability for automatic unfreeze is a different vulnerability class from High-severity settled-profit capture through deposit pricing.

### KEEP SEPARATE: INV-17 vs INV-19
- Reason: event completeness in the profit branch and economic share-pricing capture have different root causes and fixes despite sharing the same settlement line.

### KEEP SEPARATE: INV-013 vs INV-014
- Reason: automatic unfreeze event omission and reserve draw event/accounting omission occur in different settlement branches and need different emitted data.

### KEEP SEPARATE: INV-003 vs INV-015
- Reason: reserve-vault migration griefing through transferable old shares is a concrete Medium preconditioned DoS, while INV-015 is Informational external compatibility risk.

### KEEP SEPARATE: INV-001 vs INV-002
- Reason: unsettled-loss withdrawal before waterfall and settled-profit capture before report are different economic root causes with different fixes.

### KEEP SEPARATE: INV-005 vs INV-006
- Reason: manual unfreeze without recovery checks concerns management thaw authority and target accrual, while partial excess-share recycling concerns surplus accounting.

### KEEP SEPARATE: INV-005 vs INV-20
- Reason: same as INV-005 vs INV-006; INV-20 is absorbed into INV-006 and does not make manual unfreeze a duplicate.

### KEEP SEPARATE: INV-004 vs INV-012
- Reason: direct controller receiver bypass/token-flow donation is distinct from missing hook bucket consumption events.

### MERGE: INV-002 absorbs INV-19
- Signal: title overlap 0.60.
- Root cause match: both describe deposits minting against NAV that excludes pendingExcess after profitable settlement and before report().
- Same fix: couple settle/report or include pendingExcess in pricing/cap logic during the unsettled reporting gap.
- Survivor updates: location adds src/TrancheController.sol:497-515 and source IDs include VS-002.

## Dedup Status Table
| Finding ID | Status | Notes |
|------------|--------|-------|
| INV-001 | PASS | unchanged |
| INV-002 | SURVIVOR | absorbs INV-19 |
| INV-003 | PASS | unchanged |
| INV-004 | PASS | unchanged |
| INV-005 | PASS | unchanged |
| INV-006 | SURVIVOR | absorbs INV-20 |
| INV-007 | PASS | unchanged |
| INV-008 | PASS | unchanged |
| INV-009 | PASS | unchanged |
| INV-010 | PASS | unchanged |
| INV-011 | SURVIVOR | absorbs INV-16 |
| INV-012 | PASS | unchanged |
| INV-013 | SURVIVOR | absorbs INV-17 |
| INV-014 | PASS | unchanged |
| INV-015 | PASS | unchanged |
| INV-16 | MERGED into INV-011 | same root cause and fix |
| INV-17 | MERGED into INV-013 | same root cause and fix |
| INV-18 | PASS | unchanged |
| INV-19 | MERGED into INV-002 | same root cause and fix |
| INV-20 | MERGED into INV-006 | same root cause and fix |
| INV-21 | PASS | unchanged |
