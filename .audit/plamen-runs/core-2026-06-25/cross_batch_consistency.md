# Cross-Batch Consistency Check

## Verify Coverage Ledger
| Finding ID | Verify Artifact | Cross-Batch Status | Notes |
|------------|-----------------|--------------------|-------|
| H-01 | verify_H-01.md | NO_RELATED_BATCH | No other finding in `crossbatch_manifest.json` states the same root cause or opposite verdict. |
| H-02 | verify_H-02.md | CHECKED | Compared against `verify_INV-24.md`; same root cause, same severity, same `[CODE-TRACE]` evidence, no verdict contradiction. Duplicate-root-cause consolidation recommended. |
| H-03 | verify_H-03.md | NO_RELATED_BATCH | No related manifest finding covering stale tranche-hook governance handoff. |
| H-04 | verify_H-04.md | NO_RELATED_BATCH | No related manifest finding covering tranche-local Yearn management authority drift. |
| H-05 | verify_H-05.md | NO_RELATED_BATCH | No related manifest finding covering reserve ERC4626 synchronous redeemability assumptions. |
| H-06 | verify_H-06.md | NO_RELATED_BATCH | No related manifest finding covering `settleAndReport` rollback behavior. |
| H-07 | verify_H-07.md | NO_RELATED_BATCH | No related manifest finding covering pre-settlement redemption seniority bypass. |
| H-11 | verify_H-11.md | NO_RELATED_BATCH | No related manifest finding covering dead performance-fee-recipient configuration. |
| H-12 | verify_H-12.md | NO_RELATED_BATCH | No related manifest finding covering missing automatic reserve-draw emissions. |
| H-13 | verify_H-13.md | NO_RELATED_BATCH | No related manifest finding covering emergency-wrapper logging gaps. |
| H-14 | verify_H-14.md | NO_RELATED_BATCH | No related manifest finding covering silent incumbent-priority rewiring as a distinct observability issue. |
| H-15 | verify_H-15.md | NO_RELATED_BATCH | No related manifest finding covering solvency-view versus executable-liquidity mismatch. |
| INV-24 | verify_INV-24.md | CHECKED | Compared against `verify_H-02.md`; duplicate of the same unsettled-profit redirection mechanism, with no verdict or severity inconsistency. |

## Contradiction Analysis
| Finding | Verifier A | Verdict A | Evidence A | Verifier B | Verdict B | Evidence B | Contradiction? | Resolution |
|---------|-----------|-----------|------------|-----------|-----------|------------|----------------|------------|
| H-02 / INV-24 | verify_H-02.md | CONTESTED | [CODE-TRACE] | verify_INV-24.md | CONTESTED | [CODE-TRACE] | DUPLICATE_ROOT_CAUSE | Same controller root cause at the same `TrancheController.sol` settlement/allocation path. Consolidate into one report entry; keep `H-02` as the canonical finding and fold `INV-24` into it. |

## Summary
- Findings checked: 13
- Contradictions found: 0
- Resolutions applied: 1
- No contradictions: YES

No cross-batch contradictions detected.
