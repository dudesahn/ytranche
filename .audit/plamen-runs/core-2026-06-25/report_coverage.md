# Report Coverage Audit

## Raw Candidate Ledger
| Source File | Candidate ID / Label | Severity Signal | Status | Report ID / Refutation / Reason |
|-------------|----------------------|-----------------|--------|---------------------------------|
| verification_queue.md | H-01 | High | PROMOTED | H-01 |
| verification_queue.md | H-03 | High | PROMOTED | H-03 |
| verification_queue.md | H-04 | High | PROMOTED | H-04 |
| verification_queue.md | H-07 | High | PROMOTED | H-02 |
| verification_queue.md | H-12 | High | PROMOTED | H-05 |
| verification_queue.md | H-02 | Medium | PROMOTED | M-01 |
| verification_queue.md | H-05 | Medium | PROMOTED | M-02 |
| verification_queue.md | H-06 | Medium | PROMOTED | M-03 |
| verification_queue.md | H-11 | Medium | PROMOTED | M-05 |
| verification_queue.md | H-13 | Medium | PROMOTED | M-06 |
| verification_queue.md | H-14 | Medium | PROMOTED | M-07 |
| verification_queue.md | H-15 | Medium | PROMOTED | M-04 |
| verification_queue.md | INV-24 | Medium | MERGED | M-01; duplicate verification candidate of H-02 with the same mutable unsettled-profit allocation root cause and no distinct branch precondition or terminal mechanism |
| finding_mapping.md | INV-001 | High | MERGED | H-05; merged into the settlement-side reserve/tranche event-coverage finding |
| finding_mapping.md | INV-002 | High | MERGED | H-01; zero-supply capture is a boundary case of the stale-NAV defect |
| finding_mapping.md | INV-003 | High | MERGED | H-03; immutable tranche governance after handoff is the canonical stale-authority root cause |
| finding_mapping.md | INV-004 | High | MERGED | H-01; same stale pending-excess pricing defect |
| finding_mapping.md | INV-005 | High | PROMOTED | H-02 |
| finding_mapping.md | INV-006 | High | PROMOTED | H-04 |
| finding_mapping.md | INV-007 | Medium | PROMOTED | M-04 |
| finding_mapping.md | INV-008 | Medium | PROMOTED | M-06 |
| finding_mapping.md | INV-009 | Medium | MERGED | M-01; canonical inventory anchor for retroactive unsettled-profit reassignment |
| finding_mapping.md | INV-010 | Medium | PROMOTED | M-05 |
| finding_mapping.md | INV-011 | Medium | MERGED | H-05; same settlement telemetry gap as INV-001 |
| finding_mapping.md | INV-012 | Medium | MERGED | M-02; same reserve executable-deliverability defect |
| finding_mapping.md | INV-013 | Medium | MERGED | M-02; paused/shutdown branch retained inside the same reserve-deliverability finding |
| finding_mapping.md | INV-014 | Medium | PROMOTED | M-07 |
| finding_mapping.md | INV-015 | Low | PROMOTED | L-01 |
| finding_mapping.md | INV-016 | Low | APPENDIX_ONLY | H-16; true future-deployment observability issue, retained in Appendix A rather than the client body |
| finding_mapping.md | INV-017 | Low | APPENDIX_ONLY | H-17; nominal cooldown-readiness warning retained in Appendix A rather than the client body |
| finding_mapping.md | INV-018 | Low | PROMOTED | L-02 |
| finding_mapping.md | INV-19 | Medium | MERGED | H-01; promoted depth supplement adds no distinct stale-pricing mechanism |
| finding_mapping.md | INV-22 | Medium | MERGED | M-02; mechanical reserve-deliverability duplicate of INV-012 and INV-013 |
| finding_mapping.md | INV-23 | Medium | MERGED | M-03; inventory supplement for batch-helper rollback risk |
| finding_mapping.md | DT-1 | High | MERGED | H-01; token-flow proof retained through the canonical stale-pricing finding |
| finding_mapping.md | DT-2 | Medium | MERGED | M-02; token-flow proof retained through the canonical reserve-deliverability finding |
| finding_mapping.md | DT-3 | Low | MERGED | L-01; token-flow proof retained through the canonical cooldown-expiry mismatch finding |
| finding_mapping.md | DT-4 | Low | MERGED | L-02; token-flow proof retained through the canonical ingress-headroom finding |
| finding_mapping.md | DEPTH-STATE-1 | High | MERGED | H-01; state-trace confirmation only |
| finding_mapping.md | DEPTH-STATE-2 | Medium | MERGED | M-01; state-trace confirmation only |
| finding_mapping.md | DEPTH-STATE-3 | High | MERGED | H-03; state-trace confirmation only |
| finding_mapping.md | DEPTH-STATE-4 | Medium | MERGED | M-02; state-trace confirmation only |
| finding_mapping.md | DEPTH-STATE-5 | Low | MERGED | L-01; state-trace confirmation only |
| finding_mapping.md | DEPTH-EDGE-1 | High | MERGED | H-01; strongest boundary-condition proof for the stale-pricing defect |
| finding_mapping.md | DEPTH-EDGE-2 | Low | MERGED | L-01; edge-case confirmation only |
| finding_mapping.md | C-EDGE-1 | High | MERGED | M-01; compound amplifier retained as supporting evidence, not a standalone root cause |
| finding_mapping.md | EXT-001 | Medium | MERGED | M-03; external-interaction proof only |
| finding_mapping.md | EXT-002 | Medium | MERGED | M-02; external-interaction proof only |
| finding_mapping.md | VS-001 | High | MERGED | H-01; canonical sweep statement absorbed into the stale-pricing report finding |
| finding_mapping.md | VS-002 | Medium | MERGED | M-01; canonical sweep statement absorbed into the unsettled-profit reassignment finding |
| finding_mapping.md | VS-003 | High | MERGED | H-03; canonical sweep statement absorbed into the stale hook-governance finding |
| finding_mapping.md | VS-004 | Medium | MERGED | M-02; canonical sweep statement absorbed into the reserve-deliverability finding |
| finding_mapping.md | VS-005 | Medium | MERGED | M-03; canonical sweep statement absorbed into the helper rollback finding |
| finding_mapping.md | VS-006 | Low | MERGED | L-01; canonical sweep statement absorbed into the cooldown-expiry mismatch finding |
| finding_mapping.md | VS-007 | Low | MERGED | L-02; canonical sweep statement absorbed into the ingress-headroom finding |
| finding_mapping.md | SGI-1 | High | MERGED | H-01; semantic-gap duplicate of stale pending-excess pricing |
| finding_mapping.md | BSA-001 | Low | APPENDIX_ONLY | H-10; blind-spot lane found a defensive narrowing-cast issue, but bounded inputs do not elevate it into stronger client-body material |
| finding_mapping.md | Hook bucket keying candidate | Review-only | DROP_DESIGN_CONFIRMATION | Review concluded local caller-keying remains internally consistent; remaining concern is dependency drift rather than a live local exploit path |
| finding_mapping.md | Withdraw deliverability candidate | Medium context | MERGED | M-04; already covered by the controller liquidity-surface semantics finding |
| finding_mapping.md | Cooldown nominal value candidate | Low context | APPENDIX_ONLY | H-17; retained as Appendix A context rather than a separate client-body issue |
| finding_mapping.md | Authority boundary candidate | High context | MERGED | H-03; same stale-governance root cause already promoted |
| finding_mapping.md | Yearn withdraw-limit mirror candidate | Dependency risk | DEFERRED | No new live local finding in bounded inputs; residual semantic-drift risk remains dependency-driven and should be tracked outside the client-body count |
| finding_mapping.md | SAFE-001 | Safe review | DROP_DESIGN_CONFIRMATION | Controller write-site completeness check produced no bug |
| finding_mapping.md | SAFE-002 | Safe review | DROP_DESIGN_CONFIRMATION | Reserve sentinel predicates aligned locally |
| finding_mapping.md | SAFE-003 | Safe review | DROP_DESIGN_CONFIRMATION | Hook bucket metering remained caller-keyed in local paths |
| finding_mapping.md | SAFE-004 | Safe review | DROP_DESIGN_CONFIRMATION | Cooldown record write sites were complete |

## Uncovered Mode-Limited Recommendations
| Source | Recommended Lane | Why Not Run | Risk of Miss |
|--------|------------------|-------------|--------------|
| - | - | None identified from the bounded inputs for this phase; recommended lanes were either reflected in prior artifacts or left as non-body deferred dependency risk in the ledger above. | - |

## Promotion Failures Repaired
| Raw Source | Candidate | Action Taken |
|------------|----------|--------------|
| verification_queue.md / verify_core.md | INV-24 | Repaired missing mapping by merging the verified duplicate into M-01 and documenting the absorption in the Consolidation Map and Raw Candidate Ledger. |
