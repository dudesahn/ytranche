# Finding Mapping

Every confirmed, partial, live, or informational finding observed in the assigned chain inputs is mapped to one hypothesis. Statuses are grouping statuses only; verification remains a later phase.

| Finding / Chain ID | Hypothesis | Grouping Status | Reason |
|---|---:|---|---|
| INV-001 | H-01 | Primary | Junior withdraw-before-settle waterfall bypass. |
| EDA-1 | H-01 | Duplicate source | Same economic-design root as INV-001. |
| CC-09 | H-01 | Duplicate source | Same chain condition as INV-001. |
| A-02 | H-01 | Duplicate source | Same debit-before-settle path. |
| VS-001 | H-01 | Duplicate source | Validation sweep issue for same path. |
| INV-002 | H-02 | Primary | Pending excess excluded from share pricing until report. |
| STR-1 | H-02 | Duplicate source | Same settle/report pricing window. |
| SAF-1 | H-02 | Duplicate source | Same share-allocation flaw. |
| ZS-1 | H-02 | Duplicate source | Zero-supply variant of stale pending excess capture. |
| CC-06 | H-02 | Duplicate source | Same chain condition. |
| VS-002 | H-02 | Duplicate source | Validation sweep issue for same path. |
| BSC-002 | H-02 | Duplicate source | Keeper boundary creates same settlement/report gap. |
| INV-003 | H-03 | Primary | Reserve rotation zero-balance precondition can be re-griefed. |
| MIG-1 | H-03 | Duplicate source | Same migration dust grief. |
| STR-3 | H-03 | Duplicate source | Same semi-trusted/governance interleaving risk. |
| CC-08 | H-03 | Duplicate source | Same reserve rotation precondition. |
| A-04 | H-03 | Duplicate source | Same reserve-share transfer precondition; draw accounting safe locally. |
| INV-004 | H-04 | Primary | Third-party controller-receiver main-vault deposit changes controller backing. |
| TF-1 | H-04 | Duplicate source | Same token-flow path. |
| CC-15 | H-04 | Duplicate source | Same chain condition. |
| DEPTH-EXTERNAL-1 | H-04 | Duplicate source | Same external direct-deposit gate issue. |
| BSB-001 | H-04 | Duplicate source | Same guard bypass. |
| BSC-003 | H-04 | Duplicate source | Same authority/reachability path. |
| A-03 | H-04 | Duplicate source | Same Yearn share donation path. |
| INV-005 | H-05 | Primary | Manual unfreeze lacks recovery check. |
| STR-2 | H-05 | Duplicate source | Same role-controlled unfreeze path. |
| CC-07 | H-05 | Duplicate source | Same chain condition. |
| INV-006 | H-06 | Primary | Unallocated positive PnL remainder recycles through later settlements. |
| EDA-2 | H-06 | Duplicate source | Same economic-design root. |
| CC-10 | H-06 | Duplicate source | Same chain condition. |
| VS-003 | H-06 | Duplicate source | Validation sweep issue for same path. |
| INV-007 | H-07 | Primary | Pending excess excluded from aggregate deposit-cap accounting. |
| IHR-1 | H-07 | Duplicate source | Same integration hazard. |
| CC-14 | H-07 | Duplicate source | Same chain condition. |
| SPEC-1 | H-07 | Duplicate source | Same spec-compliance cap undercount. |
| A-08 | H-07 | Duplicate source | Deposit cap/rate-limit safe split includes same cap gap. |
| BSC-001 | H-08 | Primary | Immutable tranche hook authority survives Authorizer governance handoff. |
| BSB-002 | H-08 | Duplicate source | Same hook authority drift. |
| INV-008 | H-09 | Primary | Mutable global rate-limit window reinterprets active buckets. |
| TPS-2 | H-09 | Duplicate source | Same temporal staleness. |
| CC-13 | H-09 | Duplicate source | Same chain condition. |
| INV-009 | H-10 | Primary | Cooldown consumption silently mutates record. |
| EV-3 | H-10 | Duplicate source | Same cooldown lifecycle event gap. |
| CC-03 | H-10 | Duplicate source | Same chain condition. |
| INV-010 | H-11 | Primary | Existing cooldowns keep absolute old policy endpoints. |
| TPS-1 | H-11 | Duplicate source | Same temporal staleness. |
| CC-12 | H-11 | Duplicate source | Same chain condition. |
| INV-011 | H-12 | Primary | Factory future deployment config changes are silent. |
| EV-5 | H-12 | Duplicate source | Same event gap. |
| EVT-1 | H-12 | Duplicate source | Same factory event gap. |
| CC-05 | H-12 | Duplicate source | Same chain condition. |
| INV-012 | H-13 | Primary | Hook bucket consumption/reset lacks events. |
| EV-4 | H-13 | Duplicate source | Same hook event gap. |
| CC-04 | H-13 | Duplicate source | Same chain condition. |
| INV-013 | H-14 | Primary | Profit settlement silently clears frozen/allocation detail. |
| EV-1 | H-14 | Duplicate source | Same event gap. |
| EVT-2 | H-14 | Duplicate source | Same settlement event gap. |
| CC-01 | H-14 | Duplicate source | Same chain condition. |
| INV-014 | H-15 | Primary | Reserve draw has no event and `Settled` emits pre-draw PnL. |
| EV-2 | H-15 | Duplicate source | Same reserve event gap. |
| CC-02 | H-15 | Duplicate source | Same chain condition. |
| SC-1 | H-16 | Primary | Yearn withdraw-limit mirror can overstate zero-loss withdraw path. |
| INV-18 | H-17 | Primary | EmergencyAdmin forwards have no local action event. |
| EVT-3 | H-17 | Duplicate source | Same emergency event gap. |
| INV-021 / VS-005 | H-10, H-13 | Split | Promoted finding covers both cooldown and hook bucket event-completeness; mapped to both concrete root causes rather than one catch-all. |
| INV-015 | H-18 | Primary | Reserve and Yearn behavior remain external deployment assumptions. |
| EPA-1 | H-18 | Duplicate source | Same reserve external-precondition class. |
| EPA-2 | H-18 | Duplicate source | Same Yearn external-precondition class. |
| CC-11 | H-18 | Duplicate source | Same compatibility/dependency class. |
| A-01 | H-18 | Safe/assumption | Asset exact-credit path safe locally, residual token compatibility assumption. |
| A-09 | H-18 | Safe/assumption | Withdraw-limit mirror dependency assumption. |

## Coverage Checks

- Orphans: none. `BSC-001`, `SC-1`, and `INV-18` were promoted into standalone/non-absorbed hypotheses.
- Catch-all groups: none. Event issues are split by mutation and fix surface.
- Max findings per hypothesis: primary constituent sets are capped at five IDs per hypothesis in `hypotheses.md`.
- Findings requiring verification priority: H-01, H-02, H-04, H-07, H-08, H-16.

