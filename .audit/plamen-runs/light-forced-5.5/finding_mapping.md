# Finding To Hypothesis Mapping

`confidence_scores.md` was missing. Mapping therefore uses inventory verdicts, depth chain-summary verdicts, and anti-absorption checks.

| Finding ID | Hypothesis ID | Status | Mapping rationale |
|---|---|---|---|
| INV-001 | H-1 | CONFIRMED | Immutable tranche governance controls hook rotation after Authorizer handoff. |
| MG-1 | H-1 | CONFIRMED | Source duplicate for INV-001. |
| CC-09 | H-1 | CONFIRMED | Source duplicate for INV-001. |
| DEPTH-STATE-2 / INV-001 | H-1 | CONFIRMED | Depth confirmation of the same immutable-governance root cause. |
| INV-002 | H-2 | CONFIRMED | Keeper/report batch DoS through Yearn-local keeper drift. |
| AC-2 | H-2 | CONFIRMED | Source duplicate for INV-002. |
| CC-05 | H-2 | CONFIRMED | Source duplicate for INV-002. |
| INV-003 | H-3 | CONFIRMED | Factory-local deployment defaults remain stale after shared-role migration. |
| MG-2 | H-3 | CONFIRMED | Source duplicate for INV-003. |
| CC-10 | H-3 | CONFIRMED | Source duplicate for INV-003. |
| INV-010 | H-4 | CONFIRMED | Strategy-local management can rotate emergency admin away from shared responder. |
| AC-1 | H-4 | CONFIRMED | Source duplicate for INV-010. |
| CC-04 | H-4 | CONFIRMED | Source duplicate for INV-010. |
| DEPTH-EXTERNAL-4 | H-1, H-2, H-4 | GROUPING | Broad authority-drift summary split by exploit path and required fix. |
| INV-008 | H-5 | CONFIRMED | External Yearn profit exists before tranche settlement updates NAV. |
| FL-1 | H-5 | CONFIRMED | Source duplicate for INV-008. |
| CC-06 | H-5 | CONFIRMED | Source duplicate for INV-008. |
| INV-007 | H-6 | CONFIRMED | `pendingExcess` excluded from NAV and caps in the settle/report gap. |
| AZ-1 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| AZ-2 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| EX-2 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| FL-2 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| TE-2 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| TF-1 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| CC-07 | H-6 | CONFIRMED | Source duplicate for INV-007. |
| DEPTH-STATE-1 / INV-007 | H-6 | CONFIRMED | Depth confirmation of settle/report NAV and cap lag. |
| DEPTH-EXTERNAL-1 | H-6 | CONFIRMED | Duplicate/refinement of INV-007. |
| INV-004 | H-7 | CONFIRMED | Pre-settlement loss and stale tranche withdrawal claims. |
| TE-1 | H-7 | CONFIRMED | Source duplicate for INV-004. |
| CC-11 | H-7 | CONFIRMED | Source duplicate for INV-004. |
| DEPTH-EXTERNAL-3 | H-7 | PARTIAL / CONTESTED | Same path, but impact should be constrained by redeemer loss/revert semantics during verification. |
| INV-006 | H-8 | CONFIRMED | ERC4626 `maxWithdraw` overstatement from loss-default mismatch. |
| EX-1 | H-8 | CONFIRMED | Source duplicate for INV-006. |
| CC-08 | H-8 | CONFIRMED | Source duplicate for INV-006. |
| DEPTH-EXTERNAL-2 | H-8 | CONFIRMED | Duplicate/refinement of INV-006. |
| INV-009 | H-9 | CONFIRMED | Reserve event emits shares where nearby reserve views use assets. |
| RE-1 | H-9 | CONFIRMED | Source duplicate for INV-009. |
| CC-01 | H-9 | CONFIRMED | Source duplicate for INV-009. |
| DEPTH-STATE-4 / INV-009 | H-9 | CONFIRMED | Depth confirmation of reserve unit ambiguity. |
| INV-005 | H-10 | CONFIRMED | Cooldown bucket consumption lacks event. |
| RE-2 | H-10 | CONFIRMED | Source duplicate for INV-005. |
| CC-02 | H-10 | CONFIRMED | Source duplicate for INV-005. |
| DEPTH-STATE-3 / INV-005 | H-10 | CONFIRMED | Depth confirmation of cooldown event replay gap. |
| INV-012 | H-11 | CONFIRMED | Profit-path unfreeze omits `TrancheFrozenSet(false)`. |
| RE-3 | H-11 | CONFIRMED | Source duplicate for INV-012. |
| CC-03 | H-11 | CONFIRMED | Source duplicate for INV-012. |
| INV-011 | H-12 | CONFIRMED | Direct main-vault receiver-controller bypass. |
| TF-2 | H-12 | CONFIRMED | Source duplicate for INV-011. |
| CC-12 | H-12 | CONFIRMED | Source duplicate for INV-011. |
| DEPTH-EDGE-1 | H-13 | CONFIRMED | Standalone low-severity cooldown truncation edge case. |
| Hook bucket direct-call check | N/A | REFUTED / SAFE | Direct hook calls consume caller-owned buckets only. |
| TF-SAFE-001 | N/A | SAFE / COVERED | Same safe bucket-keying conclusion. |
| TF-SAFE-002 | N/A | SAFE / COVERED | Reserve draw flag resets atomically on revert. |
