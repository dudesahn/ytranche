# Semantic Dedup Decisions

## Summary
- Live pairs evaluated: 2
- Merges: 0
- Groups: 0
- Kept separate: 2
- Deferred pairs: 0 (from full traceability, not evaluated here)

## Decisions

### KEEP SEPARATE: INV-004 vs INV-007
- Reason: The location-overlap signal is only adjacent tranche-controller accounting code. INV-004 covers pre-settlement loss allocation and stale face-value withdrawals before the reverse-priority waterfall is applied, while INV-007 covers profitable settle() assigning pendingExcess that remains outside tranche NAV and deposit caps until report(). The root causes, affected timing windows, and fixes are different enough that merging would drop distinct loss-path and profit-path vulnerabilities.

### KEEP SEPARATE: INV-006 vs INV-011
- Reason: The location-overlap signal is only adjacent hook code. INV-006 is an ERC4626/Yearn integration issue where maxWithdraw() can advertise redeem-oriented capacity that a zero-loss withdraw() path cannot satisfy, while INV-011 is a direct-deposit access-control bypass when receiver is the controller. The severity, vulnerability class, affected flow, and fix type differ.

## Dedup Status Table
| Finding ID | Status | Notes |
|------------|--------|-------|
| INV-001 | PASS | unchanged |
| INV-002 | PASS | unchanged |
| INV-003 | PASS | unchanged |
| INV-004 | PASS | kept separate from INV-007 |
| INV-005 | PASS | unchanged |
| INV-006 | PASS | kept separate from INV-011 |
| INV-007 | PASS | kept separate from INV-004 |
| INV-008 | PASS | unchanged |
| INV-009 | PASS | unchanged |
| INV-010 | PASS | unchanged |
| INV-011 | PASS | kept separate from INV-006 |
| INV-012 | PASS | unchanged |
