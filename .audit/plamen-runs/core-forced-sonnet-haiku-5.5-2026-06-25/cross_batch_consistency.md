# Cross-Batch Consistency Check

## Verify Coverage Ledger
| Finding ID | Verify Artifact | Cross-Batch Status | Notes |
|------------|-----------------|--------------------|-------|
| H-01 | verify_H-01.md | CHECKED | Manifest and verify artifact both mark CONFIRMED / High / [CODE-TRACE]. Compared against related dedup candidate INV-001 vs INV-002; same settlement/report area but different root cause and attack path from H-02. |
| H-02 | verify_H-02.md | CHECKED | Manifest and verify artifact both mark CONFIRMED / High / [CODE-TRACE]. Related to H-07 by pending-excess timing, but H-02 is share-pricing value capture while H-07 is deposit-cap headroom; no verdict or severity contradiction. Dedup candidate INV-002 vs INV-19 has only one verified H finding in this batch. |
| H-03 | verify_H-03.md | CHECKED | Manifest and verify artifact both mark CONTESTED / Medium / [CODE-TRACE]. Dedup candidate INV-003 vs INV-015 references same reserve-vault migration area, but only H-03 is in the verified H set and no opposing verifier verdict exists. |
| H-04 | verify_H-04.md | CHECKED | Manifest and verify artifact both mark CONFIRMED / Medium / [CODE-TRACE]. Dedup candidate INV-004 vs INV-012 is same hook area but different root cause: controller-receiver deposit bypass versus bucket event/accounting observability. |
| H-05 | verify_H-05.md | CHECKED | Manifest and verify artifact both mark CONFIRMED / Medium / [CODE-TRACE]. Compared against dedup candidate INV-005 vs INV-006/INV-20; nearby controller setter/manual-unfreeze locations but distinct authority-boundary root cause from H-06. |
| H-06 | verify_H-06.md | CHECKED | Manifest and verify artifact both mark CONFIRMED / Medium / [CODE-TRACE]. Dedup candidate INV-006 vs INV-20 appears to describe the same partial-excess-share recycling root cause, but only H-06 is present as a verified H finding; recommend no cross-batch contradiction flag. |
| H-07 | verify_H-07.md | NO_RELATED_BATCH | Manifest and verify artifact both mark CONFIRMED / Medium / [CODE-TRACE]. No manifest-listed duplicate or opposing verifier target for this exact deposit-cap pending-excess claim. |

## Contradiction Analysis
| Finding | Verifier A | Verdict A | Evidence A | Verifier B | Verdict B | Evidence B | Contradiction? | Resolution |
|---------|-----------|-----------|------------|-----------|-----------|------------|----------------|------------|
| H-01 / H-02 | verify_H-01.md | CONFIRMED | [CODE-TRACE] | verify_H-02.md | CONFIRMED | [CODE-TRACE] | No | Different root causes: pre-settlement junior withdrawal loss shifting versus pending-profit share-pricing capture. No consolidation. |
| H-02 / H-07 | verify_H-02.md | CONFIRMED | [CODE-TRACE] | verify_H-07.md | CONFIRMED | [CODE-TRACE] | No | Shared pending-excess/report ordering, but different harmed invariants: share-price ownership transfer versus aggregate deposit-cap overrun. Keep separate. |
| H-05 / H-06 | verify_H-05.md | CONFIRMED | [CODE-TRACE] | verify_H-06.md | CONFIRMED | [CODE-TRACE] | No | Nearby controller configuration paths but different fixes and threat models: manual unfreeze recovery checks versus excess-share sum/remainder accounting. Keep separate. |
| H-06 / INV-20 candidate | verify_H-06.md | CONFIRMED | [CODE-TRACE] | dedup_candidate_pairs.md | Candidate duplicate only | N/A | No verdict contradiction | DUPLICATE_ROOT_CAUSE candidate exists outside the verified H artifact set for partial-excess-share recycling. If INV-20 is retained elsewhere in the report index, consolidate into H-06. |
| H-03 / INV-015 candidate | verify_H-03.md | CONTESTED | [CODE-TRACE] | dedup_candidate_pairs.md | Candidate duplicate only | N/A | No verdict contradiction | No verified opposing verdict in this phase. H-03 remains contested/preconditioned. |

## Summary
- Findings checked: 7
- Contradictions found: 0
- Resolutions applied: 0
- No contradictions: YES
- No cross-batch contradictions detected.
